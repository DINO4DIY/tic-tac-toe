# Tic Tac Toe

A modern, dependency-free take on tic-tac-toe. Play locally with a friend or take on a computer opponent with three skill levels.

## Native iPhone, iPad, and Mac app

A native SwiftUI port lives in [apple/](apple/README.md). Open [apple/TicTacToe.xcodeproj](apple/TicTacToe.xcodeproj) and choose the **TicTacToe** scheme for iPhone/iPad or **TicTacToeMac** for Mac. It includes the same rules and computer opponent, plus native sound, haptics, hover previews, keyboard shortcuts, appearance handling, and XCUITests.

<p align="center">
  <img src="apple/screenshots/iphone-win.jpg" alt="Native iPhone app after a winning round" width="30%">
  <img src="apple/screenshots/ipad-light.jpg" alt="Native iPad app in the two-column layout" width="58%">
</p>

See [apple/README.md](apple/README.md) for build and test instructions.

The rest of this README covers the browser version.

## Preview

| Dark | Light |
| --- | --- |
| ![Desktop view in dark mode](screenshots/desktop-dark.png) | ![Desktop view in light mode](screenshots/desktop-light.png) |

![Phone view in light mode](screenshots/mobile-light.png)

## Run it

Open `index.html` directly, or serve the folder:

```bash
npm start
```

Then visit [http://127.0.0.1:4173](http://127.0.0.1:4173). Use `PORT=4174 npm start` if that port is busy.

## Features

- **Two ways to play** — local two-player mode, or against the computer.
- **Three computer skill levels** — Casual, Sharp, and a genuinely unbeatable minimax opponent.
- **Tactile board** — animated strokes, ghost previews, glowing winning cells, and subtle sound effects.
- **Scoreboard** — keeps score for the current match and remembers it between visits.
- **Dark and light themes** — follows your system preference initially, with a circular reveal when changed.
- **Keyboard friendly** — press `1`–`9` to play a square, arrow keys to move focus around the board, and `R` for a new round.
- **Responsive and accessible** — works from small phones up to wide desktops, with labels, live announcements, visible focus states, and reduced-motion support.
- **No dependencies** — plain HTML, CSS, and JavaScript. The sound is synthesized with the Web Audio API and confetti is drawn on a canvas.

## Notes

The opening move alternates each round. Changing modes or computer skill starts a fresh match and resets the scoreboard. Preferences and scores are stored in `localStorage` under `ttt:v1`.

## Project structure

```text
apple/                Native SwiftUI app for iPhone, iPad, and Mac
index.html            Markup and inline theme bootstrap
styles.css            Theme tokens, layout, animations, responsive styles
app.js                UI, persistence, sound, confetti, input handling
engine.js             Pure game rules and computer opponent (browser + Node)
tests/engine.test.js  Rule and opponent tests using node:test
server.mjs            Tiny static file server for local preview
screenshots/          Preview images used in this README
```

## Tests

```bash
npm test
```

The suite covers win detection, legal move selection, forced wins and blocks, and verifies by exhaustive search that the Unbeatable opponent never loses.
