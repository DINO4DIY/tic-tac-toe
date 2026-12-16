import Foundation

enum Player: String, CaseIterable, Identifiable {
    case x = "X"
    case o = "O"

    var id: String { rawValue }

    var other: Player {
        self == .x ? .o : .x
    }
}

enum Difficulty: String, CaseIterable, Identifiable {
    case casual
    case sharp
    case unbeatable

    var id: String { rawValue }

    var title: String {
        switch self {
        case .casual:
            return "Casual"
        case .sharp:
            return "Sharp"
        case .unbeatable:
            return "Unbeatable"
        }
    }

    var detail: String {
        switch self {
        case .casual:
            return "Takes a win when it sees one, otherwise plays on instinct."
        case .sharp:
            return "Blocks threats and usually finds its best move."
        case .unbeatable:
            return "Plays perfectly. The best you can do is draw."
        }
    }
}

struct WinResult: Equatable {
    let player: Player
    let line: [Int]
}

/// Pure tic-tac-toe rules and the computer opponent.
///
/// The engine is kept free of UI and storage so it can be shared by the app
/// targets and exercised directly from the unit test bundle.
enum GameEngine {
    static let winLines: [[Int]] = [
        [0, 1, 2], [3, 4, 5], [6, 7, 8],
        [0, 3, 6], [1, 4, 7], [2, 5, 8],
        [0, 4, 8], [2, 4, 6]
    ]

    // Center first, then corners, then edges. This improves alpha-beta pruning
    // and gives equally good moves a natural tie-break order.
    private static let moveOrder = [4, 0, 2, 6, 8, 1, 3, 5, 7]

    static func winner(in board: [Player?]) -> WinResult? {
        for line in winLines {
            guard let first = board[line[0]],
                  first == board[line[1]],
                  first == board[line[2]] else {
                continue
            }
            return WinResult(player: first, line: line)
        }
        return nil
    }

    static func isBoardFull(_ board: [Player?]) -> Bool {
        board.allSatisfy { $0 != nil }
    }

    static func availableMoves(_ board: [Player?]) -> [Int] {
        board.indices.filter { board[$0] == nil }
    }

    static func wouldWin(_ board: [Player?], movingAt index: Int, player: Player) -> Bool {
        guard index >= 0, index < board.count, board[index] == nil else { return false }

        for line in winLines where line.contains(index) {
            let others = line.filter { $0 != index }
            guard others.count == 2 else { continue }
            if board[others[0]] == player, board[others[1]] == player {
                return true
            }
        }
        return false
    }

    private static func orderedMoves(_ board: [Player?]) -> [Int] {
        moveOrder.filter { board[$0] == nil }
    }

    private static func minimax(
        _ board: inout [Player?],
        toMove: Player,
        aiPlayer: Player,
        depth: Int,
        alpha: Int,
        beta: Int
    ) -> Int {
        if let result = winner(in: board) {
            return result.player == aiPlayer ? 10 - depth : depth - 10
        }
        if isBoardFull(board) { return 0 }

        var alpha = alpha
        var beta = beta

        if toMove == aiPlayer {
            var best = -1_000
            for move in orderedMoves(board) {
                board[move] = toMove
                let score = minimax(
                    &board,
                    toMove: toMove.other,
                    aiPlayer: aiPlayer,
                    depth: depth + 1,
                    alpha: alpha,
                    beta: beta
                )
                board[move] = nil
                best = max(best, score)
                alpha = max(alpha, best)
                if beta <= alpha { break }
            }
            return best
        }

        var best = 1_000
        for move in orderedMoves(board) {
            board[move] = toMove
            let score = minimax(
                &board,
                toMove: toMove.other,
                aiPlayer: aiPlayer,
                depth: depth + 1,
                alpha: alpha,
                beta: beta
            )
            board[move] = nil
            best = min(best, score)
            beta = min(beta, best)
            if beta <= alpha { break }
        }
        return best
    }

    static func optimalMoves(_ board: [Player?], aiPlayer: Player) -> [Int] {
        guard winner(in: board) == nil, !isBoardFull(board) else { return [] }

        var working = board
        var bestScore = -1_000
        var best: [Int] = []

        for move in orderedMoves(board) {
            working[move] = aiPlayer
            let score = minimax(
                &working,
                toMove: aiPlayer.other,
                aiPlayer: aiPlayer,
                depth: 1,
                alpha: -1_000,
                beta: 1_000
            )
            working[move] = nil

            if score > bestScore {
                bestScore = score
                best = [move]
            } else if score == bestScore {
                best.append(move)
            }
        }
        return best
    }

    private static func pickOne(_ moves: [Int], random: () -> Double) -> Int {
        guard !moves.isEmpty else { return -1 }
        let value = random()
        let normalized = value.isFinite ? value : 0
        let index = min(moves.count - 1, max(0, Int(normalized * Double(moves.count))))
        return moves[index]
    }

    /// Pick a move for the computer.
    ///
    /// - `casual`: takes a win, otherwise mostly plays at random.
    /// - `sharp`: always blocks a threat, then usually plays optimally.
    /// - `unbeatable`: always plays a minimax-optimal move and never loses.
    ///
    /// - Returns: A board index, or `-1` when the board is full.
    static func chooseMove(
        board: [Player?],
        aiPlayer: Player,
        difficulty: Difficulty,
        random: () -> Double = { Double.random(in: 0..<1) }
    ) -> Int {
        let moves = availableMoves(board)
        guard !moves.isEmpty, winner(in: board) == nil else { return -1 }

        let wins = moves.filter { wouldWin(board, movingAt: $0, player: aiPlayer) }
        if !wins.isEmpty { return pickOne(wins, random: random) }

        let opponent = aiPlayer.other
        let blocks = moves.filter { wouldWin(board, movingAt: $0, player: opponent) }

        switch difficulty {
        case .casual:
            if !blocks.isEmpty, random() < 0.25 {
                return pickOne(blocks, random: random)
            }
            if random() < 0.18 {
                return pickOne(optimalMoves(board, aiPlayer: aiPlayer), random: random)
            }
            return pickOne(moves, random: random)
        case .sharp:
            if !blocks.isEmpty {
                return pickOne(blocks, random: random)
            }
            if random() < 0.72 {
                return pickOne(optimalMoves(board, aiPlayer: aiPlayer), random: random)
            }
            return pickOne(moves, random: random)
        case .unbeatable:
            return pickOne(optimalMoves(board, aiPlayer: aiPlayer), random: random)
        }
    }
}
