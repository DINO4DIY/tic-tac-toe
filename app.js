(function () {
  'use strict';

  const Engine = window.TicTacToeEngine;
  if (!Engine) {
    console.error('Tic Tac Toe engine failed to load.');
    return;
  }

  const { chooseMove, getWinner, isBoardFull, other } = Engine;

  const STORAGE_KEY = 'ttt:v1';
  const MODES = ['duo', 'cpu'];
  const DIFFICULTIES = ['casual', 'sharp', 'hard'];
  const DIFFICULTY_LABELS = {
    casual: 'Casual',
    sharp: 'Sharp',
    hard: 'Unbeatable'
  };
  const NAMES = {
    duo: { X: 'Player 1', O: 'Player 2' },
    cpu: { X: 'You', O: 'Computer' }
  };
  const MODE_NOTES = {
    duo: 'Two players, one device. The opening move alternates each round.',
    cpu: "You're X, the computer is O. The opening move alternates each round."
  };

  const MARKS = {
    X: '<svg class="mark mark--x" viewBox="0 0 100 100" aria-hidden="true" focusable="false"><path class="mark-stroke" d="M27 27 73 73" pathLength="1"/><path class="mark-stroke mark-stroke--delay" d="M73 27 27 73" pathLength="1"/></svg>',
    O: '<svg class="mark mark--o" viewBox="0 0 100 100" aria-hidden="true" focusable="false"><circle class="mark-stroke" cx="50" cy="50" r="23" pathLength="1"/></svg>',
    draw: '<svg class="mark mark--draw" viewBox="0 0 100 100" aria-hidden="true" focusable="false"><path class="mark-stroke" d="M27 38h46" pathLength="1"/><path class="mark-stroke mark-stroke--delay" d="M27 62h46" pathLength="1"/></svg>'
  };

  const $ = (id) => document.getElementById(id);
  const dom = {
    boardCard: $('boardCard'),
    board: $('board'),
    statusKicker: $('statusKicker'),
    statusLive: $('statusLive'),
    statusMark: $('statusMark'),
    statusTitle: $('statusTitle'),
    playerChipX: $('playerChipX'),
    playerChipO: $('playerChipO'),
    playerNameX: $('playerNameX'),
    playerNameO: $('playerNameO'),
    hintText: $('hintText'),
    newRoundBtn: $('newRoundBtn'),
    modeSwitch: $('modeSwitch'),
    difficultyWrap: $('difficultyWrap'),
    difficultyGroup: $('difficultyGroup'),
    modeNote: $('modeNote'),
    resetScoresBtn: $('resetScoresBtn'),
    scoreRowX: $('scoreRowX'),
    scoreRowO: $('scoreRowO'),
    scoreRowDraw: $('scoreRowDraw'),
    scoreNameX: $('scoreNameX'),
    scoreNameO: $('scoreNameO'),
    scoreX: $('scoreX'),
    scoreO: $('scoreO'),
    scoreDraws: $('scoreDraws'),
    soundToggle: $('soundToggle'),
    themeToggle: $('themeToggle'),
    toast: $('toast')
  };

  const state = {
    mode: 'cpu',
    difficulty: 'sharp',
    sound: true,
    theme: 'dark',
    scores: { X: 0, O: 0, draws: 0 },
    board: Array(9).fill(null),
    starter: 'X',
    current: 'X',
    round: 1,
    winner: null,
    winLine: null
  };

  let cells = [];
  let lastScores = { ...state.scores };
  let aiTimer = null;
  let effectTimers = [];
  let toastTimer = null;
  let audioContext = null;
  let scoreBumpTimers = new WeakMap();

  const modeButtons = Array.from(document.querySelectorAll('[data-mode]'));
  const difficultyButtons = Array.from(document.querySelectorAll('[data-difficulty]'));

  const prefersReducedMotion = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const padRound = (round) => String(round).padStart(2, '0');

  function clampScore(value) {
    const number = Number(value);
    if (!Number.isFinite(number) || number < 0) return 0;
    return Math.min(999, Math.floor(number));
  }

  function loadPreferences() {
    const systemTheme = document.documentElement.dataset.theme === 'light' ? 'light' : 'dark';
    const preferences = {
      mode: 'cpu',
      difficulty: 'sharp',
      sound: true,
      theme: systemTheme,
      scores: { X: 0, O: 0, draws: 0 }
    };

    try {
      const saved = JSON.parse(localStorage.getItem(STORAGE_KEY) || 'null');
      if (!saved || typeof saved !== 'object') return preferences;

      if (MODES.includes(saved.mode)) preferences.mode = saved.mode;
      if (DIFFICULTIES.includes(saved.difficulty)) preferences.difficulty = saved.difficulty;
      if (typeof saved.sound === 'boolean') preferences.sound = saved.sound;
      if (saved.theme === 'dark' || saved.theme === 'light') preferences.theme = saved.theme;

      if (saved.scores && typeof saved.scores === 'object') {
        preferences.scores = {
          X: clampScore(saved.scores.X),
          O: clampScore(saved.scores.O),
          draws: clampScore(saved.scores.draws)
        };
      }
    } catch (error) {
      // Private browsing or blocked storage should never stop the game.
    }

    return preferences;
  }

  function savePreferences() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify({
        version: 1,
        mode: state.mode,
        difficulty: state.difficulty,
        sound: state.sound,
        theme: state.theme,
        scores: { ...state.scores }
      }));
    } catch (error) {
      // Saving preferences is a nice-to-have, not a requirement for play.
    }
  }

  /* ------------------------------------------------------------------------
     Audio
     ------------------------------------------------------------------------ */

  function getAudioContext() {
    if (!state.sound) return null;
    const AudioContextClass = window.AudioContext || window.webkitAudioContext;
    if (!AudioContextClass) return null;

    if (!audioContext) {
      try {
        audioContext = new AudioContextClass();
      } catch (error) {
        return null;
      }
    }

    if (audioContext.state === 'suspended') {
      audioContext.resume().catch(() => {});
    }
    return audioContext;
  }

  function primeAudio() {
    getAudioContext();
  }

  function tone({ freq, to = freq, type = 'sine', duration = 0.12, gain = 0.04, delay = 0 }) {
    const context = getAudioContext();
    if (!context) return;

    try {
      const start = context.currentTime + Math.max(0, delay);
      const oscillator = context.createOscillator();
      const amplifier = context.createGain();

      oscillator.type = type;
      oscillator.frequency.setValueAtTime(freq, start);
      if (to !== freq) {
        oscillator.frequency.exponentialRampToValueAtTime(to, start + duration);
      }

      amplifier.gain.setValueAtTime(0.0001, start);
      amplifier.gain.exponentialRampToValueAtTime(Math.max(0.0002, gain), start + 0.012);
      amplifier.gain.exponentialRampToValueAtTime(0.0001, start + duration);

      oscillator.connect(amplifier);
      amplifier.connect(context.destination);
      oscillator.start(start);
      oscillator.stop(start + duration + 0.03);
    } catch (error) {
      // Sound is decorative; never let it interrupt a move.
    }
  }

  function playMarkSound(player, isComputer) {
    const gain = isComputer ? 0.027 : 0.038;
    if (player === 'X') {
      tone({ freq: 392, to: 523.25, type: 'triangle', duration: 0.11, gain });
    } else {
      tone({ freq: 523.25, to: 392, type: 'sine', duration: 0.13, gain });
    }
  }

  function playWinSound() {
    [523.25, 659.25, 783.99, 1046.5].forEach((freq, index) => {
      tone({ freq, type: 'triangle', duration: 0.3, gain: 0.038, delay: index * 0.085 });
    });
    tone({ freq: 1046.5, type: 'sine', duration: 0.55, gain: 0.022, delay: 0.36 });
  }

  function playLossSound() {
    tone({ freq: 392, type: 'sine', duration: 0.22, gain: 0.032 });
    tone({ freq: 329.63, type: 'sine', duration: 0.28, gain: 0.03, delay: 0.13 });
  }

  function playDrawSound() {
    tone({ freq: 440, type: 'sine', duration: 0.2, gain: 0.03 });
    tone({ freq: 392, type: 'sine', duration: 0.26, gain: 0.028, delay: 0.12 });
  }

  function playUiTap() {
    tone({ freq: 620, to: 700, type: 'sine', duration: 0.06, gain: 0.02 });
  }

  /* ------------------------------------------------------------------------
     Confetti
     ------------------------------------------------------------------------ */

  const confetti = (function () {
    const canvas = $('confetti');
    const context = canvas ? canvas.getContext('2d') : null;
    let particles = [];
    let frameId = 0;
    let lastTime = 0;
    let width = 0;
    let height = 0;

    function resize() {
      if (!canvas || !context) return;
      const ratio = Math.min(window.devicePixelRatio || 1, 2);
      width = window.innerWidth;
      height = window.innerHeight;
      canvas.width = Math.max(1, Math.floor(width * ratio));
      canvas.height = Math.max(1, Math.floor(height * ratio));
      canvas.style.width = `${width}px`;
      canvas.style.height = `${height}px`;
      context.setTransform(ratio, 0, 0, ratio, 0, 0);
    }

    function burst(originX, originY) {
      if (!context || prefersReducedMotion()) return;
      resize();

      const rootStyle = getComputedStyle(document.documentElement);
      const colors = [
        `rgb(${rootStyle.getPropertyValue('--x-rgb').trim()})`,
        `rgb(${rootStyle.getPropertyValue('--o-rgb').trim()})`,
        `rgb(${rootStyle.getPropertyValue('--gold-rgb').trim()})`,
        state.theme === 'light' ? '#171a22' : '#fff6e8'
      ];

      for (let i = 0; i < 78; i += 1) {
        const angle = -Math.PI / 2 + (Math.random() - 0.5) * 2.15;
        const speed = 380 + Math.random() * 600;
        particles.push({
          x: originX + (Math.random() - 0.5) * 46,
          y: originY + (Math.random() - 0.5) * 26,
          vx: Math.cos(angle) * speed + (Math.random() - 0.5) * 120,
          vy: Math.sin(angle) * speed,
          size: 5 + Math.random() * 7,
          color: colors[Math.floor(Math.random() * colors.length)],
          rotation: Math.random() * Math.PI * 2,
          rotationSpeed: (Math.random() - 0.5) * 0.34,
          shape: Math.random() < 0.28 ? 'circle' : 'rect',
          life: 0,
          ttl: 1.7 + Math.random() * 1.1,
          wobble: Math.random() * Math.PI * 2
        });
      }

      if (!frameId) {
        lastTime = performance.now();
        frameId = window.requestAnimationFrame(tick);
      }
    }

    function tick(now) {
      frameId = 0;
      if (!context) return;

      const delta = Math.min((now - lastTime) / 1000, 0.05);
      lastTime = now;
      context.clearRect(0, 0, width, height);

      particles = particles.filter((particle) => {
        particle.life += delta;
        if (particle.life > particle.ttl || particle.y > height + 30) return false;

        particle.vy += 1250 * delta;
        particle.vx *= Math.exp(-0.8 * delta);
        particle.x += particle.vx * delta + Math.sin(particle.life * 9 + particle.wobble) * 0.35;
        particle.y += particle.vy * delta;
        particle.rotation += particle.rotationSpeed * delta * 60;

        const alpha = Math.min(1, (particle.ttl - particle.life) / 0.35);
        context.save();
        context.globalAlpha = Math.max(0, alpha);
        context.translate(particle.x, particle.y);
        context.rotate(particle.rotation);
        context.fillStyle = particle.color;

        if (particle.shape === 'circle') {
          context.beginPath();
          context.arc(0, 0, particle.size * 0.42, 0, Math.PI * 2);
          context.fill();
        } else {
          const stripHeight = particle.size * 0.55;
          context.fillRect(-particle.size / 2, -stripHeight / 2, particle.size, stripHeight);
        }

        context.restore();
        return true;
      });

      if (particles.length > 0) {
        frameId = window.requestAnimationFrame(tick);
      } else {
        context.clearRect(0, 0, width, height);
      }
    }

    return { resize, burst };
  }());

  /* ------------------------------------------------------------------------
     Game rules
     ------------------------------------------------------------------------ */

  function humanCanPlay() {
    return !state.winner && (state.mode === 'duo' || state.current === 'X');
  }

  function aiShouldMove() {
    return state.mode === 'cpu' && !state.winner && state.current === 'O';
  }

  function cellAriaLabel(index, player) {
    const row = Math.floor(index / 3) + 1;
    const column = (index % 3) + 1;
    return `Row ${row}, column ${column}, ${player || 'empty'}`;
  }

  function clearAiTimer() {
    if (aiTimer !== null) {
      window.clearTimeout(aiTimer);
      aiTimer = null;
    }
  }

  function clearEffectTimers() {
    effectTimers.forEach((timer) => window.clearTimeout(timer));
    effectTimers = [];
  }

  function scheduleEffect(callback, delay) {
    const timer = window.setTimeout(callback, delay);
    effectTimers.push(timer);
  }

  function scheduleAi() {
    clearAiTimer();
    if (!aiShouldMove()) return;

    const delay = 430 + Math.random() * 240;
    aiTimer = window.setTimeout(() => {
      aiTimer = null;
      if (!aiShouldMove()) return;

      const move = chooseMove(state.board.slice(), 'O', state.difficulty);
      if (!Number.isInteger(move) || move < 0 || move > 8 || state.board[move]) return;
      makeMove(move, 'O');
    }, delay);
  }

  function makeMove(index, player) {
    if (state.winner || state.board[index]) return;

    state.board[index] = player;
    const result = getWinner(state.board);

    if (result) {
      state.winner = result.player;
      state.winLine = result.line;
      state.scores[result.player] += 1;
    } else if (isBoardFull(state.board)) {
      state.winner = 'draw';
      state.winLine = null;
      state.scores.draws += 1;
    } else {
      state.current = other(player);
    }

    render();
    playMarkSound(player, state.mode === 'cpu' && player === 'O');

    if (state.winner) {
      savePreferences();
      runRoundEndEffects();
    } else if (aiShouldMove()) {
      scheduleAi();
    }
  }

  function runRoundEndEffects() {
    if (state.winner === 'draw') {
      scheduleEffect(playDrawSound, 150);
      return;
    }

    const humanWon = state.mode === 'duo' || state.winner === 'X';
    scheduleEffect(() => {
      if (humanWon) playWinSound();
      else playLossSound();
    }, 130);

    if (humanWon) {
      scheduleEffect(() => {
        const boardRect = dom.board.getBoundingClientRect();
        let x = boardRect.left + boardRect.width / 2;
        let y = boardRect.top + boardRect.height / 2;

        if (state.winLine) {
          const first = cells[state.winLine[0]].getBoundingClientRect();
          const last = cells[state.winLine[2]].getBoundingClientRect();
          x = (first.left + first.width / 2 + last.left + last.width / 2) / 2;
          y = (first.top + first.height / 2 + last.top + last.height / 2) / 2;
        }

        confetti.burst(x, y);
      }, 90);
    }
  }

  function startRound() {
    clearAiTimer();
    clearEffectTimers();

    state.board = Array(9).fill(null);
    state.current = state.starter;
    state.winner = null;
    state.winLine = null;

    render();
    scheduleAi();
  }

  function nextRound() {
    state.starter = other(state.starter);
    state.round += 1;
    playUiTap();
    startRound();
  }

  function resetMatch() {
    clearAiTimer();
    clearEffectTimers();

    state.scores = { X: 0, O: 0, draws: 0 };
    lastScores = { X: 0, O: 0, draws: 0 };
    state.starter = 'X';
    state.round = 1;

    savePreferences();
    startRound();
  }

  /* ------------------------------------------------------------------------
     Rendering
     ------------------------------------------------------------------------ */

  function setText(element, text) {
    if (element.textContent !== text) element.textContent = text;
  }

  function bumpScore(element) {
    window.clearTimeout(scoreBumpTimers.get(element));
    element.classList.remove('is-bumped');
    // Force a reflow so the animation can restart on consecutive wins.
    void element.offsetWidth;
    element.classList.add('is-bumped');
    scoreBumpTimers.set(element, window.setTimeout(() => element.classList.remove('is-bumped'), 460));
  }

  function syncControls() {
    modeButtons.forEach((button) => {
      const checked = button.dataset.mode === state.mode;
      button.setAttribute('aria-checked', String(checked));
      button.tabIndex = checked ? 0 : -1;
    });
    dom.modeSwitch.style.setProperty('--seg-index', state.mode === 'cpu' ? '1' : '0');

    difficultyButtons.forEach((button) => {
      const checked = button.dataset.difficulty === state.difficulty;
      button.setAttribute('aria-checked', String(checked));
      button.tabIndex = checked ? 0 : -1;
    });

    const showDifficulty = state.mode === 'cpu';
    dom.difficultyWrap.classList.toggle('is-open', showDifficulty);
    dom.difficultyWrap.inert = !showDifficulty;
    dom.difficultyWrap.setAttribute('aria-hidden', String(!showDifficulty));
    setText(dom.modeNote, MODE_NOTES[state.mode]);
  }

  function statusForRound() {
    const round = padRound(state.round);
    const ended = Boolean(state.winner);

    if (ended) {
      if (state.winner === 'draw') {
        return { kicker: `Round ${round} · Draw`, title: "It's a draw", tone: 'draw', thinking: false };
      }
      if (state.mode === 'cpu') {
        const humanWon = state.winner === 'X';
        return {
          kicker: `Round ${round} · ${humanWon ? 'You win' : 'Computer wins'}`,
          title: humanWon ? 'You win!' : 'Computer wins',
          tone: state.winner,
          thinking: false
        };
      }
      return {
        kicker: `Round ${round} · ${state.winner} wins`,
        title: `${NAMES.duo[state.winner]} wins!`,
        tone: state.winner,
        thinking: false
      };
    }

    if (state.mode === 'cpu') {
      if (state.current === 'X') {
        return { kicker: `Round ${round}`, title: 'Your turn', tone: 'X', thinking: false };
      }
      return { kicker: `Round ${round}`, title: 'Computer is thinking', tone: 'O', thinking: true };
    }

    return { kicker: `Round ${round}`, title: `${state.current}'s turn`, tone: state.current, thinking: false };
  }

  function hintForRound() {
    if (state.winner === 'draw') return 'No three in a row this time.';
    if (state.winner) {
      if (state.mode === 'cpu' && state.winner === 'O') return 'The computer takes this one.';
      return 'Three in a row. Nicely done.';
    }
    if (state.mode === 'cpu' && state.current === 'O') return 'Over to the computer.';
    return 'Click a square to play.';
  }

  function render() {
    const names = NAMES[state.mode];
    const ended = Boolean(state.winner);
    const winningCells = state.winLine || [];
    const canPlay = humanCanPlay();
    const status = statusForRound();

    // Cells: update only what changed so the mark-in and draw animations keep
    // their timing when the rest of the interface re-renders.
    cells.forEach((cell, index) => {
      const player = state.board[index] || null;
      const renderedPlayer = cell.dataset.player || null;

      if (player !== renderedPlayer) {
        if (player) {
          cell.dataset.player = player;
          cell.classList.add('is-filled');
          cell.querySelector('.cell-mark').innerHTML = MARKS[player];
        } else {
          delete cell.dataset.player;
          cell.classList.remove('is-filled');
          cell.querySelector('.cell-mark').innerHTML = '';
        }
      }

      cell.classList.toggle('is-win', winningCells.includes(index));
      cell.setAttribute('aria-disabled', String(Boolean(player) || !canPlay));

      const label = cellAriaLabel(index, player);
      if (cell.getAttribute('aria-label') !== label) cell.setAttribute('aria-label', label);
    });

    dom.board.dataset.turn = ended ? 'none' : state.current;
    dom.board.classList.toggle('is-won', Boolean(ended && state.winner !== 'draw'));

    // Tone tints the status mark, live dot and board-card accents.
    const tone = ended ? (state.winner === 'draw' ? 'draw' : state.winner) : state.current;
    dom.boardCard.dataset.tone = tone;
    dom.boardCard.dataset.ended = String(ended);

    setText(dom.statusKicker, status.kicker);
    setText(dom.statusTitle, status.title);
    dom.statusLive.classList.toggle('is-thinking', status.thinking);

    const markName = status.tone === 'draw' ? 'draw' : status.tone;
    if (dom.statusMark.dataset.icon !== markName) {
      dom.statusMark.dataset.icon = markName;
      dom.statusMark.innerHTML = MARKS[markName];
    }

    // Players
    const players = [
      { player: 'X', chip: dom.playerChipX, nameElement: dom.playerNameX },
      { player: 'O', chip: dom.playerChipO, nameElement: dom.playerNameO }
    ];
    players.forEach(({ player, chip, nameElement }) => {
      const name = names[player];
      setText(nameElement, name);
      const isWinner = ended && state.winner === player;
      chip.classList.toggle('is-active', !ended && state.current === player);
      chip.classList.toggle('is-winner', isWinner);
      chip.setAttribute('aria-label', `${name}, ${player}${isWinner ? ', winner' : ''}`);
    });

    // Scoreboard
    setText(dom.scoreNameX, names.X);
    setText(dom.scoreNameO, names.O);

    const scoreEntries = [
      { key: 'X', element: dom.scoreX },
      { key: 'O', element: dom.scoreO },
      { key: 'draws', element: dom.scoreDraws }
    ];
    scoreEntries.forEach(({ key, element }) => {
      const value = state.scores[key];
      if (element.textContent !== String(value)) {
        element.textContent = String(value);
        if (value > lastScores[key]) bumpScore(element);
      }
    });
    lastScores = { X: state.scores.X, O: state.scores.O, draws: state.scores.draws };

    dom.scoreRowX.classList.toggle('is-lit', ended && state.winner === 'X');
    dom.scoreRowO.classList.toggle('is-lit', ended && state.winner === 'O');
    dom.scoreRowDraw.classList.toggle('is-lit', ended && state.winner === 'draw');
    dom.resetScoresBtn.disabled = state.scores.X + state.scores.O + state.scores.draws === 0;

    setText(dom.hintText, hintForRound());
    syncControls();
  }

  /* ------------------------------------------------------------------------
     Interaction
     ------------------------------------------------------------------------ */

  function buildBoard() {
    const fragment = document.createDocumentFragment();
    cells = [];

    for (let index = 0; index < 9; index += 1) {
      const cell = document.createElement('button');
      cell.type = 'button';
      cell.className = 'cell';
      cell.dataset.index = String(index);
      cell.setAttribute('aria-label', cellAriaLabel(index, null));
      cell.setAttribute('aria-disabled', 'true');
      cell.innerHTML = [
        `<span class="cell-ghost cell-ghost--x" aria-hidden="true">${MARKS.X}</span>`,
        `<span class="cell-ghost cell-ghost--o" aria-hidden="true">${MARKS.O}</span>`,
        '<span class="cell-mark" aria-hidden="true"></span>'
      ].join('');
      fragment.appendChild(cell);
      cells.push(cell);
    }

    dom.board.appendChild(fragment);
  }

  function handleBoardClick(event) {
    const cell = event.target.closest('.cell');
    if (!cell || !dom.board.contains(cell)) return;

    const index = Number(cell.dataset.index);
    if (!humanCanPlay() || state.board[index]) return;
    makeMove(index, state.current);
  }

  function selectMode(mode) {
    if (!MODES.includes(mode) || state.mode === mode) return;
    state.mode = mode;
    resetMatch();
    showToast(mode === 'cpu' ? 'New match · versus the computer' : 'New match · two players');
  }

  function selectDifficulty(difficulty) {
    if (!DIFFICULTIES.includes(difficulty) || state.difficulty === difficulty) return;
    state.difficulty = difficulty;
    resetMatch();
    showToast(`Skill set to ${DIFFICULTY_LABELS[difficulty]} · new match`);
  }

  function resetScores() {
    if (state.scores.X + state.scores.O + state.scores.draws === 0) return;
    state.scores = { X: 0, O: 0, draws: 0 };
    savePreferences();
    render();
    showToast('Scores reset');
  }

  function toggleSound() {
    state.sound = !state.sound;
    dom.soundToggle.setAttribute('aria-pressed', String(state.sound));
    dom.soundToggle.title = state.sound ? 'Mute sound' : 'Turn sound on';
    savePreferences();

    if (state.sound) {
      primeAudio();
      tone({ freq: 660, to: 880, type: 'sine', duration: 0.1, gain: 0.025 });
    }
  }

  function applyTheme(theme) {
    state.theme = theme;
    document.documentElement.dataset.theme = theme;

    const themeColor = document.querySelector('meta[name="theme-color"]');
    if (themeColor) themeColor.content = theme === 'dark' ? '#080a0f' : '#f2eee6';

    const label = theme === 'dark' ? 'Switch to light theme' : 'Switch to dark theme';
    dom.themeToggle.setAttribute('aria-label', label);
    dom.themeToggle.title = label;
  }

  function toggleTheme(event) {
    const nextTheme = state.theme === 'dark' ? 'light' : 'dark';
    const commit = () => {
      applyTheme(nextTheme);
      savePreferences();
    };

    if (!document.startViewTransition || prefersReducedMotion()) {
      commit();
      return;
    }

    const rect = dom.themeToggle.getBoundingClientRect();
    let x = rect.left + rect.width / 2;
    let y = rect.top + rect.height / 2;
    if (event && typeof event.clientX === 'number' && (event.clientX !== 0 || event.clientY !== 0)) {
      x = event.clientX;
      y = event.clientY;
    }

    const radius = Math.hypot(Math.max(x, window.innerWidth - x), Math.max(y, window.innerHeight - y));
    const root = document.documentElement;
    root.style.setProperty('--theme-x', `${x}px`);
    root.style.setProperty('--theme-y', `${y}px`);
    root.style.setProperty('--theme-r', `${radius}px`);

    const clearAnimationVariables = () => {
      root.style.removeProperty('--theme-x');
      root.style.removeProperty('--theme-y');
      root.style.removeProperty('--theme-r');
    };

    try {
      const transition = document.startViewTransition(commit);
      if (transition && transition.finished) {
        transition.finished.then(clearAnimationVariables, clearAnimationVariables);
      } else {
        clearAnimationVariables();
      }
    } catch (error) {
      clearAnimationVariables();
      commit();
    }
  }

  function showToast(message) {
    if (!dom.toast) return;
    dom.toast.textContent = message;
    dom.toast.classList.add('is-visible');
    window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(() => dom.toast.classList.remove('is-visible'), 2200);
  }

  function wireRadioGroup(container) {
    container.addEventListener('keydown', (event) => {
      if (!['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown'].includes(event.key)) return;

      const options = Array.from(container.querySelectorAll('[role="radio"]'));
      const currentIndex = options.indexOf(document.activeElement);
      if (currentIndex === -1) return;

      event.preventDefault();
      const step = event.key === 'ArrowRight' || event.key === 'ArrowDown' ? 1 : -1;
      const next = options[(currentIndex + step + options.length) % options.length];
      next.focus();
      next.click();
    });
  }

  function isTypingTarget(target) {
    if (!target) return false;
    const tagName = target.tagName;
    return tagName === 'INPUT' || tagName === 'TEXTAREA' || tagName === 'SELECT' || target.isContentEditable;
  }

  function handleGlobalKeydown(event) {
    if (event.defaultPrevented || event.metaKey || event.ctrlKey || event.altKey) return;
    if (event.isComposing || isTypingTarget(event.target)) return;

    const key = event.key;

    if (key === 'r' || key === 'R') {
      event.preventDefault();
      if (!event.repeat) nextRound();
      return;
    }

    if (/^[1-9]$/.test(key)) {
      event.preventDefault();
      if (event.repeat) return;
      const index = Number(key) - 1;
      if (humanCanPlay() && !state.board[index]) makeMove(index, state.current);
      return;
    }

    if (!['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown'].includes(key)) return;

    const currentIndex = cells.indexOf(document.activeElement);
    if (currentIndex === -1) return;

    event.preventDefault();
    let row = Math.floor(currentIndex / 3);
    let column = currentIndex % 3;

    if (key === 'ArrowLeft') column = Math.max(0, column - 1);
    if (key === 'ArrowRight') column = Math.min(2, column + 1);
    if (key === 'ArrowUp') row = Math.max(0, row - 1);
    if (key === 'ArrowDown') row = Math.min(2, row + 1);

    cells[row * 3 + column].focus();
  }

  function bindEvents() {
    dom.board.addEventListener('click', handleBoardClick);
    dom.newRoundBtn.addEventListener('click', nextRound);
    dom.resetScoresBtn.addEventListener('click', resetScores);
    dom.soundToggle.addEventListener('click', toggleSound);
    dom.themeToggle.addEventListener('click', toggleTheme);

    dom.modeSwitch.addEventListener('click', (event) => {
      const button = event.target.closest('[data-mode]');
      if (button) selectMode(button.dataset.mode);
    });
    wireRadioGroup(dom.modeSwitch);

    dom.difficultyGroup.addEventListener('click', (event) => {
      const button = event.target.closest('[data-difficulty]');
      if (button) selectDifficulty(button.dataset.difficulty);
    });
    wireRadioGroup(dom.difficultyGroup);

    document.addEventListener('keydown', handleGlobalKeydown);

    // Browsers only allow audio after a gesture. Prime it as soon as one happens.
    window.addEventListener('pointerdown', () => {
      if (state.sound) primeAudio();
    }, { capture: true, passive: true, once: true });
    window.addEventListener('keydown', () => {
      if (state.sound) primeAudio();
    }, { capture: true, once: true });

    window.addEventListener('resize', () => {
      confetti.resize();
    }, { passive: true });
  }

  function initMarkSlots() {
    document.querySelectorAll('[data-mark-icon]').forEach((slot) => {
      const mark = MARKS[slot.dataset.markIcon];
      if (mark) slot.innerHTML = mark;
    });
  }

  function init() {
    const preferences = loadPreferences();
    state.mode = preferences.mode;
    state.difficulty = preferences.difficulty;
    state.sound = preferences.sound;
    state.scores = { ...preferences.scores };
    state.board = Array(9).fill(null);
    state.starter = 'X';
    state.current = 'X';
    state.round = 1;
    state.winner = null;
    state.winLine = null;
    lastScores = { ...state.scores };

    applyTheme(preferences.theme);
    dom.soundToggle.setAttribute('aria-pressed', String(state.sound));
    dom.soundToggle.title = state.sound ? 'Mute sound' : 'Turn sound on';

    initMarkSlots();
    buildBoard();
    bindEvents();
    confetti.resize();
    render();
    scheduleAi();
  }

  init();
}());
