import AVFoundation
import Foundation

enum GameSound: CaseIterable {
    case markX
    case markO
    case win
    case lose
    case draw
    case tap
}

@MainActor
protocol SoundPlaying {
    func play(_ sound: GameSound)
}

/// Used by tests and previews so gameplay never touches the audio system.
@MainActor
struct SilentSoundPlayer: SoundPlaying {
    func play(_ sound: GameSound) {}
}

/// Small synthesizer for the game's interface sounds.
///
/// Effects are rendered into PCM buffers the first time they are needed and
/// queued on a single player node, so winning runs naturally follow the
/// sound of the final mark.
@MainActor
final class SoundPlayer: SoundPlaying {
    static let shared = SoundPlayer()

    private enum Waveform {
        case sine
        case triangle
    }

    private struct Tone {
        let startFrequency: Double
        let endFrequency: Double
        let waveform: Waveform
        let start: TimeInterval
        let duration: TimeInterval
        let gain: Double
    }

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()

    private var wired = false
    private var sampleRate = 44_100.0
    private var format: AVAudioFormat?
    private var buffers: [GameSound: AVAudioPCMBuffer] = [:]

    private init() {}

    func play(_ sound: GameSound) {
        guard configureIfNeeded(), let buffer = buffer(for: sound) else { return }

        if !engine.isRunning {
            try? engine.start()
        }

        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    private func configureIfNeeded() -> Bool {
        if !wired {
            #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try? session.setActive(true)
            #endif

            let outputRate = engine.mainMixerNode.outputFormat(forBus: 0).sampleRate
            sampleRate = outputRate > 0 ? outputRate : 44_100

            guard let audioFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else {
                return false
            }

            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: audioFormat)
            engine.prepare()
            format = audioFormat
            wired = true
        }

        if !engine.isRunning {
            do {
                try engine.start()
            } catch {
                return false
            }
        }
        return true
    }

    private func buffer(for sound: GameSound) -> AVAudioPCMBuffer? {
        if let cached = buffers[sound] {
            return cached
        }
        guard let buffer = Self.makeBuffer(for: sound, format: format, sampleRate: sampleRate) else {
            return nil
        }
        buffers[sound] = buffer
        return buffer
    }

    private static func makeBuffer(
        for sound: GameSound,
        format: AVAudioFormat?,
        sampleRate: Double
    ) -> AVAudioPCMBuffer? {
        guard let format else { return nil }
        let tones = tones(for: sound)
        guard let last = tones.map({ $0.start + $0.duration }).max(), last > 0 else { return nil }

        let totalFrames = Int((last * sampleRate).rounded(.up)) + 8
        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: format,
            frameCapacity: AVAudioFrameCount(totalFrames)
        ) else {
            return nil
        }
        buffer.frameLength = AVAudioFrameCount(totalFrames)
        guard let channel = buffer.floatChannelData?[0] else { return nil }

        var samples = [Float](repeating: 0, count: totalFrames)
        let twoPi = 2 * Double.pi
        let attackTime = 0.012

        for tone in tones {
            let startFrame = Int(tone.start * sampleRate)
            let frameCount = Int(tone.duration * sampleRate)
            var phase = 0.0

            for frame in 0..<frameCount {
                let localTime = Double(frame) / sampleRate
                let progress = min(1, localTime / tone.duration)
                let ratio = tone.endFrequency / max(tone.startFrequency, 0.001)
                let frequency = tone.startFrequency * pow(ratio, progress)
                phase += twoPi * frequency / sampleRate

                let wave: Double
                switch tone.waveform {
                case .sine:
                    wave = sin(phase)
                case .triangle:
                    wave = (2 / Double.pi) * asin(sin(phase))
                }

                let envelope: Double
                if localTime < attackTime {
                    envelope = localTime / attackTime
                } else {
                    let decayProgress = (localTime - attackTime) / max(0.0001, tone.duration - attackTime)
                    envelope = pow(0.0001 / tone.gain, decayProgress)
                }

                let sampleIndex = startFrame + frame
                if sampleIndex < totalFrames {
                    samples[sampleIndex] += Float(wave * tone.gain * envelope)
                }
            }
        }

        for index in 0..<totalFrames {
            channel[index] = min(1, max(-1, samples[index]))
        }
        return buffer
    }

    private static func tones(for sound: GameSound) -> [Tone] {
        switch sound {
        case .markX:
            return [
                Tone(startFrequency: 392, endFrequency: 523.25, waveform: .triangle, start: 0, duration: 0.11, gain: 0.038)
            ]
        case .markO:
            return [
                Tone(startFrequency: 523.25, endFrequency: 392, waveform: .sine, start: 0, duration: 0.13, gain: 0.038)
            ]
        case .win:
            var tones: [Tone] = [523.25, 659.25, 783.99, 1046.5].enumerated().map { index, frequency in
                Tone(
                    startFrequency: frequency,
                    endFrequency: frequency,
                    waveform: .triangle,
                    start: Double(index) * 0.085,
                    duration: 0.3,
                    gain: 0.038
                )
            }
            tones.append(
                Tone(startFrequency: 1046.5, endFrequency: 1046.5, waveform: .sine, start: 0.36, duration: 0.55, gain: 0.022)
            )
            return tones
        case .lose:
            return [
                Tone(startFrequency: 392, endFrequency: 392, waveform: .sine, start: 0, duration: 0.22, gain: 0.032),
                Tone(startFrequency: 329.63, endFrequency: 329.63, waveform: .sine, start: 0.13, duration: 0.28, gain: 0.03)
            ]
        case .draw:
            return [
                Tone(startFrequency: 440, endFrequency: 440, waveform: .sine, start: 0, duration: 0.2, gain: 0.03),
                Tone(startFrequency: 392, endFrequency: 392, waveform: .sine, start: 0.12, duration: 0.26, gain: 0.028)
            ]
        case .tap:
            return [
                Tone(startFrequency: 620, endFrequency: 700, waveform: .sine, start: 0, duration: 0.06, gain: 0.02)
            ]
        }
    }
}
