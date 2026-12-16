import XCTest
#if os(macOS)
@testable import TicTacToeMac
#else
@testable import TicTacToe
#endif

final class GameModelTests: XCTestCase {
    private func makeDefaults() -> (defaults: UserDefaults, suite: String) {
        let suite = "TicTacToeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return (defaults, suite)
    }

    @MainActor
    private func makeModel(
        defaults: UserDefaults,
        aiDelay: ClosedRange<Double> = 0...0
    ) -> GameModel {
        GameModel(
            defaults: defaults,
            aiDelay: aiDelay,
            random: { 0.5 },
            sounds: SilentSoundPlayer()
        )
    }

    @MainActor
    func testDefaultStateAndCopy() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let model = makeModel(defaults: defaults)

        XCTAssertEqual(model.mode, .computer)
        XCTAssertEqual(model.difficulty, .sharp)
        XCTAssertEqual(model.appearance, .system)
        XCTAssertTrue(model.soundEnabled)
        XCTAssertEqual(model.scores, Scores())
        XCTAssertEqual(model.statusKicker, "Round 01")
        XCTAssertEqual(model.statusTitle, "Your turn")
        XCTAssertEqual(model.hint, "Click a square to play.")
        XCTAssertEqual(model.name(for: .x), "You")
        XCTAssertEqual(model.name(for: .o), "Computer")
        XCTAssertTrue(model.canHumanPlay)
        XCTAssertFalse(model.isComputerThinking)
        XCTAssertFalse(model.isRoundOver)
        XCTAssertEqual(model.confettiToken, 0)

        model.selectMode(.friends)

        XCTAssertEqual(model.mode, .friends)
        XCTAssertEqual(model.statusTitle, "X's turn")
        XCTAssertEqual(model.name(for: .x), "Player 1")
        XCTAssertEqual(model.name(for: .o), "Player 2")
        XCTAssertEqual(model.toast?.text, "New match · two players")
        XCTAssertEqual(model.scores, Scores())
    }

    @MainActor
    func testFriendsWinScoresAndNextRound() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let model = makeModel(defaults: defaults)
        model.selectMode(.friends)

        for index in [0, 3, 1, 4] {
            model.playCell(index)
        }
        XCTAssertFalse(model.isRoundOver)
        XCTAssertEqual(model.statusTitle, "X's turn")

        model.playCell(2)

        XCTAssertEqual(model.winner, .x)
        XCTAssertEqual(model.winLine, [0, 1, 2])
        XCTAssertEqual(model.statusKicker, "Round 01 · X wins")
        XCTAssertEqual(model.statusTitle, "Player 1 wins!")
        XCTAssertEqual(model.hint, "Three in a row. Nicely done.")
        XCTAssertEqual(model.tone, .x)
        XCTAssertEqual(model.scores, Scores(x: 1, o: 0, draws: 0))
        XCTAssertEqual(model.confettiToken, 1)
        XCTAssertTrue(model.isRoundOver)
        XCTAssertFalse(model.canHumanPlay)
        XCTAssertEqual(model.toast?.text, "New match · two players")

        model.playCell(8)
        XCTAssertNil(model.board[8], "No move can be made after the round has ended")

        model.newRound()

        XCTAssertEqual(model.round, 2)
        XCTAssertEqual(model.starter, .o)
        XCTAssertEqual(model.current, .o)
        XCTAssertEqual(model.board, Array(repeating: nil, count: 9))
        XCTAssertNil(model.winner)
        XCTAssertNil(model.winLine)
        XCTAssertFalse(model.isDraw)
        XCTAssertFalse(model.isRoundOver)
        XCTAssertEqual(model.statusTitle, "O's turn")
        XCTAssertEqual(model.hint, "Click a square to play.")
        XCTAssertEqual(model.scores, Scores(x: 1, o: 0, draws: 0))

        model.newRound()
        XCTAssertEqual(model.round, 3)
        XCTAssertEqual(model.starter, .x)
        XCTAssertEqual(model.current, .x)
    }

    @MainActor
    func testDrawAndResetScores() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let model = makeModel(defaults: defaults)
        model.selectMode(.friends)

        // X wins round 1.
        for index in [0, 3, 1, 4, 2] {
            model.playCell(index)
        }

        // Round 2 starts with O, round 3 with X, which is the draw below.
        model.newRound()
        model.newRound()
        XCTAssertEqual(model.round, 3)
        XCTAssertEqual(model.current, .x)

        for index in [0, 1, 2, 4, 3, 5, 7, 6, 8] {
            model.playCell(index)
        }

        XCTAssertTrue(model.isDraw)
        XCTAssertNil(model.winner)
        XCTAssertEqual(model.statusTitle, "It's a draw")
        XCTAssertEqual(model.statusKicker, "Round 03 · Draw")
        XCTAssertEqual(model.hint, "No three in a row this time.")
        XCTAssertEqual(model.tone, .draw)
        XCTAssertEqual(model.scores, Scores(x: 1, o: 0, draws: 1))
        XCTAssertEqual(model.confettiToken, 1, "A draw should not launch confetti")
        XCTAssertTrue(model.isRoundOver)
        XCTAssertTrue(model.canResetScores)

        model.resetScores()

        XCTAssertEqual(model.scores, Scores())
        XCTAssertEqual(model.toast?.text, "Scores reset")
        XCTAssertFalse(model.canResetScores)
        XCTAssertTrue(model.isDraw, "Resetting scores should not alter the current round")
    }

    @MainActor
    func testChangingModeOrSkillStartsAFreshMatch() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let model = makeModel(defaults: defaults)
        model.selectMode(.friends)

        for index in [0, 3, 1, 4, 2] {
            model.playCell(index)
        }
        XCTAssertEqual(model.scores.x, 1)

        model.selectDifficulty(.unbeatable)

        XCTAssertEqual(model.difficulty, .unbeatable)
        XCTAssertEqual(model.scores, Scores())
        XCTAssertEqual(model.round, 1)
        XCTAssertEqual(model.starter, .x)
        XCTAssertEqual(model.current, .x)
        XCTAssertNil(model.winner)
        XCTAssertTrue(model.board.allSatisfy { $0 == nil })
        XCTAssertEqual(model.toast?.text, "Skill set to Unbeatable · new match")

        model.selectMode(.computer)

        XCTAssertEqual(model.mode, .computer)
        XCTAssertEqual(model.statusTitle, "Your turn")
        XCTAssertEqual(model.name(for: .x), "You")
        XCTAssertEqual(model.name(for: .o), "Computer")
        XCTAssertEqual(model.toast?.text, "New match · versus the computer")
    }

    @MainActor
    func testPreferencesAndScoresPersist() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let model = makeModel(defaults: defaults)
        model.selectMode(.friends)
        model.selectDifficulty(.casual)
        for index in [0, 3, 1, 4, 2] {
            model.playCell(index)
        }
        model.setAppearance(.dark)
        model.toggleSound()

        let reloaded = makeModel(defaults: defaults)

        XCTAssertEqual(reloaded.mode, .friends)
        XCTAssertEqual(reloaded.difficulty, .casual)
        XCTAssertEqual(reloaded.appearance, .dark)
        XCTAssertFalse(reloaded.soundEnabled)
        XCTAssertEqual(reloaded.scores, Scores(x: 1, o: 0, draws: 0))
        XCTAssertEqual(reloaded.round, 1, "Round progress is session-only")
        XCTAssertTrue(reloaded.board.allSatisfy { $0 == nil })
        XCTAssertEqual(reloaded.statusTitle, "X's turn")
    }

    @MainActor
    func testComputerRepliesAndLocksTheBoardWhileThinking() async throws {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let model = makeModel(defaults: defaults, aiDelay: 0.02...0.02)
        model.playCell(4)

        XCTAssertEqual(model.board[4], .x)
        XCTAssertEqual(model.current, .o)
        XCTAssertTrue(model.isComputerThinking)
        XCTAssertFalse(model.canHumanPlay)
        XCTAssertEqual(model.statusTitle, "Computer is thinking")

        // A second tap must not land while the computer is choosing.
        model.playCell(0)
        XCTAssertNil(model.board[0])

        try await Task.sleep(nanoseconds: 90_000_000)

        XCTAssertEqual(model.board.compactMap { $0 }.count, 2)
        XCTAssertEqual(model.board.filter { $0 == .o }.count, 1)
        XCTAssertEqual(model.current, .x)
        XCTAssertFalse(model.isComputerThinking)
        XCTAssertTrue(model.canHumanPlay)
        XCTAssertEqual(model.statusTitle, "Your turn")
        XCTAssertFalse(model.isRoundOver)
    }

    @MainActor
    func testComputerOpensEvenNumberedRounds() async throws {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let model = makeModel(defaults: defaults, aiDelay: 0.02...0.02)
        model.newRound()

        XCTAssertEqual(model.round, 2)
        XCTAssertEqual(model.starter, .o)
        XCTAssertEqual(model.current, .o)
        XCTAssertTrue(model.isComputerThinking)
        XCTAssertEqual(model.statusTitle, "Computer is thinking")
        XCTAssertTrue(model.board.allSatisfy { $0 == nil })

        try await Task.sleep(nanoseconds: 90_000_000)

        XCTAssertEqual(model.board.filter { $0 == .o }.count, 1)
        XCTAssertEqual(model.board.filter { $0 == .x }.count, 0)
        XCTAssertEqual(model.current, .x)
        XCTAssertEqual(model.statusTitle, "Your turn")
        XCTAssertEqual(model.round, 2)
    }

    @MainActor
    func testNewRoundCancelsAPendingComputerMove() async throws {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let model = makeModel(defaults: defaults, aiDelay: 0.12...0.12)
        model.playCell(4)
        XCTAssertTrue(model.isComputerThinking)

        model.newRound()
        XCTAssertEqual(model.round, 2)
        XCTAssertEqual(model.current, .o)
        XCTAssertTrue(model.board.allSatisfy { $0 == nil })

        // The new round schedules its own opening move. Wait long enough for
        // both the cancelled task and the live one to settle.
        try await Task.sleep(nanoseconds: 250_000_000)

        XCTAssertEqual(model.board.compactMap { $0 }.count, 1, "The cancelled move must not land in the new round")
        XCTAssertEqual(model.board.filter { $0 == .o }.count, 1)
    }
}
