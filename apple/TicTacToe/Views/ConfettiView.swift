import SwiftUI

struct BoardCenterKey: PreferenceKey {
    static var defaultValue: CGPoint = .zero

    static func reduce(value: inout CGPoint, nextValue: () -> CGPoint) {
        let next = nextValue()
        if next != .zero {
            value = next
        }
    }
}

/// A lightweight particle burst drawn on a full-screen canvas.
struct ConfettiView: View {
    let trigger: Int
    let origin: CGPoint

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var particles: [Particle] = []
    @State private var startDate: Date?
    @State private var isActive = false
    @State private var cleanupTask: Task<Void, Never>?

    private enum ShapeKind {
        case strip
        case dot
    }

    private enum ColorKind: CaseIterable {
        case x
        case o
        case gold
        case neutral
    }

    private struct Particle {
        let velocityX: Double
        let velocityY: Double
        let size: CGFloat
        let colorKind: ColorKind
        let rotation: Double
        let rotationSpeed: Double
        let shape: ShapeKind
        let lifetime: Double
        let wobble: Double
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isActive)) { timeline in
            Canvas { context, _ in
                guard isActive, let startDate else { return }
                let elapsed = timeline.date.timeIntervalSince(startDate)
                draw(elapsed: elapsed, in: &context)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) { _, _ in launch() }
    }

    @MainActor
    private func launch() {
        guard !reduceMotion else { return }

        cleanupTask?.cancel()
        startDate = Date()
        particles = makeParticles()
        isActive = true

        cleanupTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_100_000_000)
            guard !Task.isCancelled else { return }
            isActive = false
            particles = []
        }
    }

    private func makeParticles() -> [Particle] {
        var made: [Particle] = []

        for _ in 0..<78 {
            let angle = -Double.pi / 2 + (Double.random(in: 0..<1) - 0.5) * 2.15
            let speed = 380 + Double.random(in: 0..<1) * 600
            let horizontalKick = (Double.random(in: 0..<1) - 0.5) * 120
            let colors = ColorKind.allCases

            made.append(
                Particle(
                    velocityX: cos(angle) * speed + horizontalKick,
                    velocityY: sin(angle) * speed,
                    size: 5 + CGFloat(Double.random(in: 0..<1)) * 7,
                    colorKind: colors[Int.random(in: 0..<colors.count)],
                    rotation: Double.random(in: 0..<(2 * Double.pi)),
                    rotationSpeed: Double.random(in: -10.2...10.2),
                    shape: Double.random(in: 0..<1) < 0.28 ? .dot : .strip,
                    lifetime: 1.7 + Double.random(in: 0..<1) * 1.1,
                    wobble: Double.random(in: 0..<(2 * Double.pi))
                )
            )
        }

        return made
    }

    private func draw(elapsed: TimeInterval, in context: inout GraphicsContext) {
        for particle in particles {
            let time = elapsed
            guard time >= 0, time <= particle.lifetime else { continue }

            let fade = min(1, (particle.lifetime - time) / 0.35)
            let dragIntegration = (1 - exp(-0.8 * time)) / 0.8
            let x = origin.x
                + particle.velocityX * dragIntegration
                + sin(time * 9 + particle.wobble) * 0.8
            let y = origin.y
                + particle.velocityY * time
                + 0.5 * 1_250 * time * time

            var local = context
            local.opacity = fade
            local.translateBy(x: x, y: y)
            local.rotate(by: .radians(particle.rotation + particle.rotationSpeed * time))

            let color = color(for: particle.colorKind)
            switch particle.shape {
            case .strip:
                let height = particle.size * 0.55
                let rect = CGRect(
                    x: -particle.size / 2,
                    y: -height / 2,
                    width: particle.size,
                    height: height
                )
                local.fill(Path(roundedRect: rect, cornerRadius: 1.2), with: .color(color))
            case .dot:
                let diameter = particle.size * 0.84
                let rect = CGRect(
                    x: -diameter / 2,
                    y: -diameter / 2,
                    width: diameter,
                    height: diameter
                )
                local.fill(Path(ellipseIn: rect), with: .color(color))
            }
        }
    }

    private func color(for kind: ColorKind) -> Color {
        switch kind {
        case .x:
            return palette.x
        case .o:
            return palette.o
        case .gold:
            return palette.gold
        case .neutral:
            return palette.isDark ? Color(hex: 0xFFF6E8) : Color(hex: 0x171A22)
        }
    }
}
