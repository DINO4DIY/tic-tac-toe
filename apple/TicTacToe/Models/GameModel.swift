import Combine
import Foundation
import SwiftUI

#if os(iOS)
import UIKit
#endif

enum GameMode: String, CaseIterable, Identifiable {
    case friends
    case computer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .friends:
            return "Friends"
        case .computer:
            return "Computer"
        }
    }

    var symbol: String {
        switch self {
        case .friends:
            return "person.2"
        case .computer:
            return "desktopcomputer"
        }
    }

    var note: String {
        switch self {
        case .friends:
            return "Two players, one device. The opening move alternates each round."
        case .computer:
            return "You're X, the computer is O. The opening move alternates each round."
        }
    }
}

enum Appearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system:
            return nil
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }
}

struct Scores: Equatable {
    var x = 0
    var o = 0
    var draws = 0

    var total: Int { x + o + draws }
}

struct ToastMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String

    init(_ text: String) {
        self.text = text
    }
}

enum StatusTone: Equatable {
    case x
    case o
    case draw
}

/// Observable game state shared by the whole app.
///
/// All mutations happen on the main actor. Scores and preferences are written
/// to `UserDefaults` as they change. The current board and round number are
/// intentionally session-only, just like the web version.
@MainActor
final class GameModel: ObservableObject {
    private enum Keys {
        static let mode = "ttt.mode"
        static let difficulty = "ttt.difficulty"
        static let appearance = "ttt.appearance"
        static let soundEnabled = "ttt.soundEnabled"
        static let scoreX = "ttt.scoreX"
        static let scoreO = "ttt.scoreO"
        static let scoreDraws = "ttt.scoreDraws"
    }

    // Preferences
    @Published private(set) var mode: GameMode
    @Published private(set) var difficulty: Difficulty
    @Published private(set) var appearance: Appearance
    @Published private(set) var soundEnabled: Bool

    // Round state
    @Published private(set) var board: [Player?] = Array(repeating: nil, count: 9)
    @Published private(set) var starter: Player = .x
    @Published private(set) var current: Player = .x
    @Published private(set) var round = 1
    @Published private(set) var winner: Player?
    @Published private(set) var isDraw = false
    @Published private(set) var winLine: [Int]?
    @Published private(set) var scores: Scores

    // Transient UI state
    @Published private(set) var toast: ToastMessage?
    @Published private(set) var confettiToken = 0

    private let defaults: UserDefaults
    private let aiDelay: ClosedRange<Double>
    private let random: () -> Double
    private let sounds: SoundPlaying
    private var aiTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?

    init(
        defaults: UserDefaults = .standard,
        aiDelay: ClosedRange<Double> = 0.43...0.67,
        random: @escaping () -> Double = { Double.random(in: 0..<1) },
        sounds: SoundPlaying? = nil
    ) {
        let storedMode = GameMode(rawValue: defaults.string(forKey: Keys.mode) ?? "") ?? .computer
        let storedDifficulty = Difficulty(rawValue: defaults.string(forKey: Keys.difficulty) ?? "") ?? .sharp
        let storedAppearance = Appearance(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system

        self.defaults = defaults
        self.mode = storedMode
        self.difficulty = storedDifficulty
        self.appearance = storedAppearance
        self.soundEnabled = defaults.object(forKey: Keys.soundEnabled) == nil
            ? true
            : defaults.bool(forKey: Keys.soundEnabled)
        self.scores = Scores(
            x: Self.clampedScore(defaults.integer(forKey: Keys.scoreX)),
            o: Self.clampedScore(defaults.integer(forKey: Keys.scoreO)),
            draws: Self.clampedScore(defaults.integer(forKey: Keys.scoreDraws))
        )
        self.aiDelay = aiDelay
        self.random = random
        self.sounds = sounds ?? SoundPlayer.shared

        scheduleComputerTurnIfNeeded()
    }

    // MARK: - Derived state

    var isRoundOver: Bool {
        winner != nil || isDraw
    }

    var canHumanPlay: Bool {
        !isRoundOver && (mode == .friends || current == .x)
    }

    var isComputerThinking: Bool {
        mode == .computer && current == .o && !isRoundOver
    }

    var tone: StatusTone {
        if let winner {
            return winner == .x ? .x : .o
        }
        if isDraw { return .draw }
        return current == .x ? .x : .o
    }

    var statusKicker: String {
        let roundLabel = String(format: "Round %02d", round)

        if isDraw {
            return "\(roundLabel) · Draw"
        }
        if let winner {
            if mode == .computer {
                return "\(roundLabel) · \(winner == .x ? "You win" : "Computer wins")"
            }
            return "\(roundLabel) · \(winner.rawValue) wins"
        }
        return roundLabel
    }

    var statusTitle: String {
        if isDraw {
            return "It's a draw"
        }
        if let winner {
            if mode == .friends {
                return "\(name(for: winner)) wins!"
            }
            return winner == .x ? "You win!" : "Computer wins"
        }
        if mode == .computer {
            return current == .x ? "Your turn" : "Computer is thinking"
        }
        return "\(current.rawValue)'s turn"
    }

    var hint: String {
        if isDraw {
            return "No three in a row this time."
        }
        if let winner {
            if mode == .computer, winner == .o {
                return "The computer takes this one."
            }
            return "Three in a row. Nicely done."
        }
        if mode == .computer, current == .o {
            return "Over to the computer."
        }
        return "Click a square to play."
    }

    var canResetScores: Bool {
        scores.total > 0
    }

    func name(for player: Player) -> String {
        switch mode {
        case .friends:
            return player == .x ? "Player 1" : "Player 2"
        case .computer:
            return player == .x ? "You" : "Computer"
        }
    }

    func winningCells() -> Set<Int> {
        Set(winLine ?? [])
    }

    func isWinningCell(_ index: Int) -> Bool {
        winLine?.contains(index) ?? false
    }

    // MARK: - Actions

    func selectMode(_ newMode: GameMode) {
        guard newMode != mode else { return }
        mode = newMode
        resetMatch()
        showToast(newMode == .computer ? "New match · versus the computer" : "New match · two players")
    }

    func selectDifficulty(_ newDifficulty: Difficulty) {
        guard newDifficulty != difficulty else { return }
        difficulty = newDifficulty
        resetMatch()
        showToast("Skill set to \(newDifficulty.title) · new match")
    }

    func newRound() {
        starter = starter.other
        round += 1
        play(.tap)
        beginRound()
    }

    func playCell(_ index: Int) {
        guard canHumanPlay,
              board.indices.contains(index),
              board[index] == nil else { return }
        place(at: index, player: current)
    }

    func resetScores() {
        guard scores.total > 0 else { return }
        scores = Scores()
        saveScores()
        showToast("Scores reset")
    }

    func toggleSound() {
        soundEnabled.toggle()
        savePreferences()
        if soundEnabled {
            sounds.play(.tap)
        }
    }

    func setAppearance(_ newAppearance: Appearance) {
        guard newAppearance != appearance else { return }
        appearance = newAppearance
        savePreferences()
    }

    // MARK: - Round flow

    private func resetMatch() {
        scores = Scores()
        starter = .x
        round = 1
        savePreferences()
        saveScores()
        beginRound()
    }

    private func beginRound() {
        aiTask?.cancel()
        aiTask = nil

        board = Array(repeating: nil, count: 9)
        current = starter
        winner = nil
        isDraw = false
        winLine = nil

        scheduleComputerTurnIfNeeded()
    }

    private func place(at index: Int, player: Player) {
        guard !isRoundOver, board.indices.contains(index), board[index] == nil else { return }

        board[index] = player

        if mode == .friends || player == .x {
            Haptics.move()
        }
        play(player == .x ? .markX : .markO)

        if let result = GameEngine.winner(in: board) {
            winner = result.player
            winLine = result.line
            switch result.player {
            case .x:
                scores.x += 1
            case .o:
                scores.o += 1
            }
            saveScores()
            finishRound(winner: result.player)
        } else if GameEngine.isBoardFull(board) {
            isDraw = true
            scores.draws += 1
            saveScores()
            finishRound(winner: nil)
        } else {
            current = player.other
            scheduleComputerTurnIfNeeded()
        }
    }

    private func finishRound(winner: Player?) {
        guard let winner else {
            play(.draw)
            Haptics.soft()
            return
        }

        let humanWon = mode == .friends || winner == .x
        if humanWon {
            play(.win)
            Haptics.success()
            confettiToken += 1
        } else {
            play(.lose)
            Haptics.warning()
        }
    }

    // MARK: - Computer opponent

    private func scheduleComputerTurnIfNeeded() {
        aiTask?.cancel()
        aiTask = nil
        guard isComputerThinking else { return }

        let delay = aiDelay.lowerBound + random() * (aiDelay.upperBound - aiDelay.lowerBound)
        aiTask = Task { [weak self] in
            if delay > 0 {
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
            guard !Task.isCancelled, let self else { return }
            self.performComputerTurn()
        }
    }

    private func performComputerTurn() {
        guard isComputerThinking else { return }
        let move = GameEngine.chooseMove(
            board: board,
            aiPlayer: .o,
            difficulty: difficulty,
            random: random
        )
        guard move >= 0, board.indices.contains(move), board[move] == nil else { return }
        place(at: move, player: .o)
    }

    // MARK: - Feedback

    private func play(_ sound: GameSound) {
        guard soundEnabled else { return }
        sounds.play(sound)
    }

    private func showToast(_ text: String) {
        let message = ToastMessage(text)
        toast = message
        toastTask?.cancel()
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            guard !Task.isCancelled, let self else { return }
            if self.toast?.id == message.id {
                self.toast = nil
            }
        }
    }

    // MARK: - Persistence

    private func savePreferences() {
        defaults.set(mode.rawValue, forKey: Keys.mode)
        defaults.set(difficulty.rawValue, forKey: Keys.difficulty)
        defaults.set(appearance.rawValue, forKey: Keys.appearance)
        defaults.set(soundEnabled, forKey: Keys.soundEnabled)
    }

    private func saveScores() {
        defaults.set(scores.x, forKey: Keys.scoreX)
        defaults.set(scores.o, forKey: Keys.scoreO)
        defaults.set(scores.draws, forKey: Keys.scoreDraws)
    }

    private static func clampedScore(_ value: Int) -> Int {
        min(999, max(0, value))
    }
}

// MARK: - Haptics

enum Haptics {
    static func move() {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }

    static func soft() {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        #endif
    }

    static func success() {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }

    static func warning() {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #endif
    }
}
