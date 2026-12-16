const test = require('node:test');
const assert = require('node:assert/strict');

const {
  WIN_LINES,
  availableMoves,
  chooseMove,
  getWinner,
  isBoardFull,
  optimalMoves,
  other,
  wouldWin
} = require('../engine.js');

function emptyBoard() {
  return Array(9).fill(null);
}

function makeRandom(seed) {
  let state = seed >>> 0;
  return () => {
    state = (state * 1664525 + 1013904223) >>> 0;
    return state / 4294967296;
  };
}

test('there are eight winning lines', () => {
  assert.equal(WIN_LINES.length, 8);
  for (const line of WIN_LINES) {
    assert.equal(line.length, 3);
    assert.equal(new Set(line).size, 3);
  }
});

test('getWinner finds every row, column and diagonal', () => {
  for (const line of WIN_LINES) {
    const board = emptyBoard();
    board[line[0]] = 'X';
    board[line[1]] = 'X';
    board[line[2]] = 'X';

    const winner = getWinner(board);
    assert.ok(winner);
    assert.equal(winner.player, 'X');
    assert.deepEqual(winner.line, line);
  }
});

test('getWinner does not award a line to mixed marks', () => {
  const board = ['X', 'X', 'O', 'O', 'O', 'X', 'X', 'O', 'X'];
  assert.equal(getWinner(board), null);
});

test('wouldWin detects a winning move and rejects occupied cells', () => {
  const board = ['X', 'X', null, 'O', 'O', null, null, null, null];

  assert.equal(wouldWin(board, 2, 'X'), true);
  assert.equal(wouldWin(board, 5, 'O'), true);
  assert.equal(wouldWin(board, 2, 'O'), false);
  assert.equal(wouldWin(board, 5, 'X'), false);
  assert.equal(wouldWin(board, 0, 'X'), false);
  assert.equal(wouldWin(board, 4, 'X'), false);
});

test('other, availableMoves and isBoardFull describe the board', () => {
  assert.equal(other('X'), 'O');
  assert.equal(other('O'), 'X');

  const board = ['X', null, 'O', null, 'X', null, 'O', null, 'X'];
  assert.deepEqual(availableMoves(board), [1, 3, 5, 7]);
  assert.equal(isBoardFull(board), false);
  assert.equal(isBoardFull(Array(9).fill('X')), true);
});

test('the computer takes an immediate win at every skill level', () => {
  // O can win at 2, while X is also one move from winning at 5.
  const board = ['O', 'O', null, 'X', 'X', null, null, null, null];

  for (const difficulty of ['casual', 'sharp', 'hard']) {
    assert.equal(chooseMove(board, 'O', difficulty, () => 0.5), 2);
  }
});

test('sharp always blocks an immediate threat', () => {
  const board = ['X', 'X', null, 'O', null, null, null, null, null];
  assert.equal(chooseMove(board, 'O', 'sharp', () => 0.99), 2);
  assert.deepEqual(optimalMoves(board, 'O'), [2]);
});

test('casual can miss an immediate threat', () => {
  const board = ['X', 'X', null, 'O', null, null, null, null, null];
  assert.notEqual(chooseMove(board, 'O', 'casual', () => 0.99), 2);
});

test('optimalMoves picks a block when that is the only way to draw', () => {
  const board = ['X', 'X', null, 'O', null, null, null, null, null];
  assert.deepEqual(optimalMoves(board, 'O'), [2]);
});

test('chooseMove returns -1 when there is nothing left to play', () => {
  assert.equal(chooseMove(emptyBoard().map(() => 'X'), 'O', 'hard'), -1);
  assert.equal(chooseMove(['X', 'X', 'X', 'O', 'O', null, null, null, null], 'O', 'hard'), -1);
});

test('chooseMove does not leave the caller board mutated', () => {
  const board = ['X', null, 'O', null, 'X', null, 'O', null, null];
  const before = board.slice();

  for (const difficulty of ['casual', 'sharp', 'hard']) {
    for (let i = 0; i < 20; i += 1) {
      chooseMove(board, 'O', difficulty, makeRandom(i + 1));
      assert.deepEqual(board, before);
    }
  }
});

test('unbeatable never loses, no matter how the human plays or ties are broken', () => {
  function survives(board, turn) {
    const winner = getWinner(board);
    if (winner) return winner.player !== 'X';
    if (isBoardFull(board)) return true;

    if (turn === 'O') {
      const moves = optimalMoves(board, 'O');
      assert.ok(moves.length > 0);
      return moves.every((move) => {
        board[move] = 'O';
        const result = survives(board, 'X');
        board[move] = null;
        return result;
      });
    }

    return availableMoves(board).every((move) => {
      board[move] = 'X';
      const result = survives(board, 'O');
      board[move] = null;
      return result;
    });
  }

  assert.equal(survives(emptyBoard(), 'X'), true);
});

test('every difficulty only returns legal moves during random games', () => {
  for (const difficulty of ['casual', 'sharp', 'hard']) {
    const random = makeRandom(2026);

    for (let game = 0; game < 120; game += 1) {
      const board = emptyBoard();
      let turn = 'X';

      while (!getWinner(board) && !isBoardFull(board)) {
        let move;

        if (turn === 'O') {
          move = chooseMove(board, 'O', difficulty, random);
        } else {
          const moves = availableMoves(board);
          move = moves[Math.floor(random() * moves.length)];
        }

        assert.ok(Number.isInteger(move) && move >= 0 && move < 9);
        assert.equal(board[move], null);
        board[move] = turn;
        turn = other(turn);
      }

      const winner = getWinner(board);
      if (difficulty === 'hard' && winner) {
        assert.notEqual(winner.player, 'X', 'unbeatable should never lose a simulated game');
      }
    }
  }
});
