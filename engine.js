/*
 * Tic-tac-toe rules and computer opponent.
 *
 * This file has no DOM dependencies so the game logic can be shared by the
 * browser app and the Node test suite.
 */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) {
    module.exports = factory();
  } else {
    root.TicTacToeEngine = factory();
  }
}(typeof globalThis !== 'undefined' ? globalThis : this, function () {
  'use strict';

  const WIN_LINES = Object.freeze([
    Object.freeze([0, 1, 2]),
    Object.freeze([3, 4, 5]),
    Object.freeze([6, 7, 8]),
    Object.freeze([0, 3, 6]),
    Object.freeze([1, 4, 7]),
    Object.freeze([2, 5, 8]),
    Object.freeze([0, 4, 8]),
    Object.freeze([2, 4, 6])
  ]);

  // Center first, then corners, then edges. This makes alpha-beta pruning
  // quicker and gives the computer natural-looking tie breaks.
  const MOVE_ORDER = Object.freeze([4, 0, 2, 6, 8, 1, 3, 5, 7]);

  function other(player) {
    return player === 'X' ? 'O' : 'X';
  }

  function getWinner(board) {
    for (const line of WIN_LINES) {
      const [a, b, c] = line;
      if (board[a] && board[a] === board[b] && board[a] === board[c]) {
        return { player: board[a], line: line.slice() };
      }
    }
    return null;
  }

  function isBoardFull(board) {
    return board.every(Boolean);
  }

  function availableMoves(board) {
    const moves = [];
    for (let i = 0; i < board.length; i += 1) {
      if (!board[i]) moves.push(i);
    }
    return moves;
  }

  function orderedMoves(board) {
    return MOVE_ORDER.filter((index) => !board[index]);
  }

  function wouldWin(board, index, player) {
    if (board[index]) return false;
    for (const line of WIN_LINES) {
      if (!line.includes(index)) continue;
      const rest = line.filter((cell) => cell !== index);
      if (board[rest[0]] === player && board[rest[1]] === player) return true;
    }
    return false;
  }

  function minimax(board, toMove, aiPlayer, depth, alpha, beta) {
    const winner = getWinner(board);
    if (winner) {
      return winner.player === aiPlayer ? 10 - depth : depth - 10;
    }
    if (isBoardFull(board)) return 0;

    if (toMove === aiPlayer) {
      let best = -Infinity;
      for (const move of orderedMoves(board)) {
        board[move] = toMove;
        const score = minimax(board, other(toMove), aiPlayer, depth + 1, alpha, beta);
        board[move] = null;
        if (score > best) best = score;
        if (best > alpha) alpha = best;
        if (beta <= alpha) break;
      }
      return best;
    }

    let best = Infinity;
    for (const move of orderedMoves(board)) {
      board[move] = toMove;
      const score = minimax(board, other(toMove), aiPlayer, depth + 1, alpha, beta);
      board[move] = null;
      if (score < best) best = score;
      if (best < beta) beta = best;
      if (beta <= alpha) break;
    }
    return best;
  }

  function optimalMoves(board, aiPlayer) {
    if (getWinner(board) || isBoardFull(board)) return [];

    let bestScore = -Infinity;
    let best = [];

    for (const move of orderedMoves(board)) {
      board[move] = aiPlayer;
      const score = minimax(board, other(aiPlayer), aiPlayer, 1, -Infinity, Infinity);
      board[move] = null;

      if (score > bestScore) {
        bestScore = score;
        best = [move];
      } else if (score === bestScore) {
        best.push(move);
      }
    }

    return best;
  }

  function pickOne(list, rng) {
    if (list.length === 0) return -1;
    const index = Math.min(list.length - 1, Math.floor(rng() * list.length));
    return list[Math.max(0, index)];
  }

  /**
   * Pick a move for the computer.
   *
   * - casual: takes a winning move, otherwise mostly plays at random.
   * - sharp: always takes wins and blocks threats, then usually plays optimally.
   * - hard: always plays the minimax-optimal move (never loses).
   *
   * @param {Array<'X'|'O'|null>} board
   * @param {'X'|'O'} aiPlayer
   * @param {'casual'|'sharp'|'hard'} difficulty
   * @param {() => number} rng injectable for tests
   * @returns {number} board index, or -1 when the board is full
   */
  function chooseMove(board, aiPlayer, difficulty, rng) {
    const random = typeof rng === 'function' ? rng : Math.random;
    const moves = availableMoves(board);
    if (moves.length === 0) return -1;
    if (getWinner(board)) return -1;

    const wins = moves.filter((move) => wouldWin(board, move, aiPlayer));
    if (wins.length > 0) return pickOne(wins, random);

    const opponent = other(aiPlayer);
    const blocks = moves.filter((move) => wouldWin(board, move, opponent));

    if (difficulty === 'casual') {
      if (blocks.length > 0 && random() < 0.25) return pickOne(blocks, random);
      if (random() < 0.18) return pickOne(optimalMoves(board, aiPlayer), random);
      return pickOne(moves, random);
    }

    if (difficulty === 'sharp') {
      if (blocks.length > 0) return pickOne(blocks, random);
      if (random() < 0.72) return pickOne(optimalMoves(board, aiPlayer), random);
      return pickOne(moves, random);
    }

    return pickOne(optimalMoves(board, aiPlayer), random);
  }

  return Object.freeze({
    WIN_LINES,
    MOVE_ORDER,
    other,
    getWinner,
    isBoardFull,
    availableMoves,
    wouldWin,
    minimax,
    optimalMoves,
    chooseMove
  });
}));
