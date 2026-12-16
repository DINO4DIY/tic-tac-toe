import XCTest
#if os(macOS)
@testable import TicTacToeMac
#else
@testable import TicTacToe
#endif

final class GameEngineTests: XCTestCase {
    private func board(_ marks: [String?]) -> [Player?] {
        marks.map { mark in
            mark.flatMap(Player.init(rawValue:))
        }
    }

    private func emptyBoard() -> [Player?] {
        Array(repeating: nil, count: 9)
    }

    func testThereAreEightWinningLines() {
        XCTAssertEqual(GameEngine.winLines.count, 8)
        for line in GameEngine.winLines {
            XCTAssertEqual(line.count, 3)
            XCTAssertEqual(Set(line).count, 3)
        }
    }

    func testWinnerIsFoundForEveryRowColumnAndDiagonal() {
        for line in GameEngine.winLines {
            var position = emptyBoard()
            position[line[0]] = .x
            position[line[1]] = .x
            position[line[2]] = .x

            let result = GameEngine.winner(in: position)
            XCTAssertNotNil(result)
            XCTAssertEqual(result?.player, .x)
            XCTAssertEqual(result?.line, line)
        }
    }

    func testMixedMarksDoNotWin() {
        let position = board(["X", "X", "O", "O", "O", "X", "X", "O", "X"])
        XCTAssertNil(GameEngine.winner(in: position))
    }

    func testWouldWinDetectsThreatsAndRejectsOccupiedSquares() {
        let position = board(["X", "X", nil, "O", "O", nil, nil, nil, nil])

        XCTAssertTrue(GameEngine.wouldWin(position, movingAt: 2, player: .x))
        XCTAssertTrue(GameEngine.wouldWin(position, movingAt: 5, player: .o))
        XCTAssertFalse(GameEngine.wouldWin(position, movingAt: 2, player: .o))
        XCTAssertFalse(GameEngine.wouldWin(position, movingAt: 5, player: .x))
        XCTAssertFalse(GameEngine.wouldWin(position, movingAt: 0, player: .x))
        XCTAssertFalse(GameEngine.wouldWin(position, movingAt: 4, player: .x))
    }

    func testOtherAvailableMovesAndFullBoard() {
        XCTAssertEqual(Player.x.other, .o)
        XCTAssertEqual(Player.o.other, .x)

        let position = board(["X", nil, "O", nil, "X", nil, "O", nil, "X"])
        XCTAssertEqual(GameEngine.availableMoves(position), [1, 3, 5, 7])
        XCTAssertFalse(GameEngine.isBoardFull(position))
        XCTAssertTrue(GameEngine.isBoardFull(Array(repeating: Player.x, count: 9)))
    }

    func testComputerTakesAnImmediateWinAtEverySkillLevel() {
        // O wins at 2; X is also one move from winning at 5.
        let position = board(["O", "O", nil, "X", "X", nil, nil, nil, nil])

        for difficulty in Difficulty.allCases {
            XCTAssertEqual(
                GameEngine.chooseMove(board: position, aiPlayer: .o, difficulty: difficulty, random: { 0.5 }),
                2
            )
        }
    }

    func testSharpAlwaysBlocksAnImmediateThreat() {
        let position = board(["X", "X", nil, "O", nil, nil, nil, nil, nil])

        XCTAssertEqual(
            GameEngine.chooseMove(board: position, aiPlayer: .o, difficulty: .sharp, random: { 0.99 }),
            2
        )
        XCTAssertEqual(GameEngine.optimalMoves(position, aiPlayer: .o), [2])
    }

    func testCasualCanMissAnImmediateThreat() {
        let position = board(["X", "X", nil, "O", nil, nil, nil, nil, nil])

        XCTAssertNotEqual(
            GameEngine.chooseMove(board: position, aiPlayer: .o, difficulty: .casual, random: { 0.99 }),
            2
        )
    }

    func testChooseMoveReturnsMinusOneWhenNothingIsPlayable() {
        XCTAssertEqual(
            GameEngine.chooseMove(
                board: Array(repeating: Player.x, count: 9),
                aiPlayer: .o,
                difficulty: .unbeatable
            ),
            -1
        )
        XCTAssertEqual(
            GameEngine.chooseMove(
                board: board(["X", "X", "X", "O", "O", nil, nil, nil, nil]),
                aiPlayer: .o,
                difficulty: .unbeatable
            ),
            -1
        )
    }

    func testChooseMoveLeavesTheCallersBoardUnchanged() {
        let position = board(["X", nil, "O", nil, "X", nil, "O", nil, nil])

        for difficulty in Difficulty.allCases {
            for seed in 1...20 {
                _ = GameEngine.chooseMove(
                    board: position,
                    aiPlayer: .o,
                    difficulty: difficulty,
                    random: { Double(seed) / 21.0 }
                )
                XCTAssertEqual(position, board(["X", nil, "O", nil, "X", nil, "O", nil, nil]))
            }
        }
    }

    func testUnbeatableNeverLosesWhateverTheHumanOrTieBreakDoes() {
        func survives(_ position: inout [Player?], turn: Player) -> Bool {
            if let result = GameEngine.winner(in: position) {
                return result.player != .x
            }
            if GameEngine.isBoardFull(position) { return true }

            if turn == .o {
                let moves = GameEngine.optimalMoves(position, aiPlayer: .o)
                guard !moves.isEmpty else { return false }
                for move in moves {
                    position[move] = .o
                    let survived = survives(&position, turn: .x)
                    position[move] = nil
                    if !survived { return false }
                }
                return true
            }

            for move in GameEngine.availableMoves(position) {
                position[move] = .x
                let survived = survives(&position, turn: .o)
                position[move] = nil
                if !survived { return false }
            }
            return true
        }

        var board = emptyBoard()
        XCTAssertTrue(survives(&board, turn: .x))
    }

    func testEverySkillLevelOnlyReturnsLegalMovesInSimulatedGames() {
        for difficulty in Difficulty.allCases {
            var state: UInt64 = 2_026
            func nextRandom() -> Double {
                state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                return Double(state >> 11) / Double(1 << 53)
            }

            for _ in 0..<120 {
                var position = emptyBoard()
                var turn = Player.x

                while GameEngine.winner(in: position) == nil, !GameEngine.isBoardFull(position) {
                    let move: Int
                    if turn == .o {
                        move = GameEngine.chooseMove(
                            board: position,
                            aiPlayer: .o,
                            difficulty: difficulty,
                            random: nextRandom
                        )
                    } else {
                        let moves = GameEngine.availableMoves(position)
                        move = moves[min(moves.count - 1, Int(nextRandom() * Double(moves.count)))]
                    }

                    guard (0..<9).contains(move) else {
                        XCTFail("Computer returned an invalid move: \(move)")
                        return
                    }
                    guard position[move] == nil else {
                        XCTFail("Computer chose an occupied square: \(move)")
                        return
                    }
                    position[move] = turn
                    turn = turn.other
                }

                if difficulty == .unbeatable, let result = GameEngine.winner(in: position) {
                    XCTAssertNotEqual(result.player, .x, "Unbeatable should never lose a simulated game")
                }
            }
        }
    }
}
