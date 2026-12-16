# Tic Tac Toe

A modern, dependency-free tic-tac-toe game. This repository contains a native SwiftUI app for iPhone, iPad, and Mac, plus a browser version built with plain HTML, CSS, and JavaScript.

## Native Apple app

One shared SwiftUI codebase produces an iPhone/iPad app and a Mac app, with the same rules, opponent, scoring, themes, sounds, and celebration as the browser version.

### Screenshots

| iPhone, light | iPhone, dark | iPhone, win |
| --- | --- | --- |
| ![iPhone in light appearance](apple/screenshots/iphone-light-mode.jpg) | ![iPhone in dark appearance](apple/screenshots/iphone-dark-mode.jpg) | ![iPhone after a winning round](apple/screenshots/iphone-win.jpg) |

![iPad in the two-column layout](apple/screenshots/ipad-light.jpg)

![Mac app window in the two-column layout](apple/screenshots/macos-light.jpg)

### Open the app

Open `apple/TicTacToe.xcodeproj` in Xcode, choose a scheme, and run:

- **TicTacToe** — iPhone and iPad (a universal iOS app).
- **TicTacToeMac** — native Mac app.

The project was built and verified with Xcode 26.3. The deployment targets are iOS/iPadOS 17.0 and macOS 14.0.

The bundle identifiers are placeholders (`com.example.*`). Before installing on a physical device or distributing, select your team under Signing & Capabilities and change the bundle identifiers to your own. The Mac target does not enable App Sandbox by default; enable it if you plan to submit to the Mac App Store.

For native-only notes, see [apple/README.md](apple/README.md).

### What is included

- **Friends and Computer modes**, with Casual, Sharp, and Unbeatable opponents. The Unbeatable opponent uses the same minimax rules as the web version.
- **Alternating opening move** each round and per-match scoreboard for X, O, and draws.
- **Persistence** for mode, skill, appearance, sound preference, and scores through `UserDefaults`. The board and round number are session-only.
- **Native interactions**: hover previews on Mac and iPad pointer, pressed/hover states, keyboard shortcuts (`1`–`9`, `R`, and `⌘R` on Mac), haptics on iPhone/iPad, and synthesized sound effects built with AVAudioEngine.
- **SwiftUI presentation**: glass-style cards, animated X/O strokes, glowing winning cells, contrast fading for other cells, canvas confetti, and light/dark palettes.
- **Accessibility**: VoiceOver labels for every square and control, accessibility announcements when the turn changes or a round ends, reduced-motion handling, and Dynamic Type-friendly text.
- **System appearance awareness**: the app follows the system by default. The appearance button switches between light and dark; right-clicking (Mac) or long-pressing (iPhone/iPad) offers *Match System Appearance*.

### Controls

| Action | Touch / pointer | Keyboard |
| --- | --- | --- |
| Play a square | Tap or click it | `1`–`9` |
| New round | **New round** button | `R` (or `⌘R` on Mac) |
| Change mode / skill | Use the side panels | — |
| Sound | Speaker button | — |
| Appearance | Sun/moon button; context menu resets to system | — |

Changing mode or skill starts a fresh match and clears the scoreboard, just like the web version.

### Tests

The repository includes unit tests for the engine and game model, plus XCUITests that drive the real iPhone/iPad interface.

```bash
# macOS unit tests
xcodebuild -project apple/TicTacToe.xcodeproj -scheme TicTacToeMac \
  -destination 'platform=macOS' test

# iPhone/iPad unit tests and UI tests
xcodebuild -project apple/TicTacToe.xcodeproj -scheme TicTacToe \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

If `xcodebuild` reports that Xcode is required, your shell is probably using Command Line Tools. Prefix the commands with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`, or make Xcode active with `sudo xcode-select -s /Applications/Xcode.app`.

- `GameEngineTests` (12 tests) cover win detection, forced wins and blocks, legal moves, and exhaustively verify that Unbeatable never loses.
- `GameModelTests` (8 tests) cover scoring, round alternation, draws, computer turns, cancellation, and persistence.
- `TicTacToeUITests` (2 tests) exercise a Friends-mode win, the celebration state, starting the next round, a computer reply, changing skill, switching mode, and toggling sound and appearance.

The UI tests launch the app with `-ui-testing`, which gives them a reset and isolated preferences suite.

## Browser version

### Screenshots

| Dark | Light |
| --- | --- |
| ![Desktop view in dark mode](screenshots/desktop-dark.png) | ![Desktop view in light mode](screenshots/desktop-light.png) |

![Phone view in light mode](screenshots/mobile-light.png)

### Run it

Open `index.html` directly, or serve the folder:

```bash
npm start
```

Then visit [http://127.0.0.1:4173](http://127.0.0.1:4173). Use `PORT=4174 npm start` if that port is busy.

### Features

- **Two ways to play** — local two-player mode, or against the computer.
- **Three computer skill levels** — Casual, Sharp, and a genuinely unbeatable minimax opponent.
- **Tactile board** — animated strokes, ghost previews, glowing winning cells, and subtle sound effects.
- **Scoreboard** — keeps score for the current match and remembers it between visits.
- **Dark and light themes** — follows your system preference initially, with a circular reveal when changed.
- **Keyboard friendly** — press `1`–`9` to play a square, arrow keys to move focus around the board, and `R` for a new round.
- **Responsive and accessible** — works from small phones up to wide desktops, with labels, live announcements, visible focus states, and reduced-motion support.
- **No dependencies** — plain HTML, CSS, and JavaScript. The sound is synthesized with the Web Audio API and confetti is drawn on a canvas.

The opening move alternates each round. Changing modes or computer skill starts a fresh match and resets the scoreboard. Preferences and scores are stored in `localStorage` under `ttt:v1`.

### Browser tests

```bash
npm test
```

The suite covers win detection, legal move selection, forced wins and blocks, and verifies by exhaustive search that the Unbeatable opponent never loses.

## Project layout

```text
tic-tac-toe/
├── apple/                      Native SwiftUI app for iPhone, iPad, and Mac
│   ├── TicTacToe.xcodeproj/    Open this in Xcode
│   ├── project.yml             XcodeGen specification
│   ├── TicTacToe/              App sources, views, audio, design, and assets
│   ├── Tests/                  Unit tests
│   ├── UITests/                XCUITest coverage
│   ├── screenshots/            Native preview images
│   └── README.md               Native-only notes
├── screenshots/                Browser preview images
├── tests/engine.test.js        Browser engine tests
├── index.html                  Browser markup
├── styles.css                  Browser theme and layout
├── app.js                      Browser game interface
├── engine.js                   Browser rules and computer opponent
├── package.json                Browser start and test scripts
├── server.mjs                  Local browser preview server
└── README.md
```

The checked-in `.xcodeproj` is ready to open. If you change `apple/project.yml`, regenerate it with [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.49 or newer:

```bash
cd apple
xcodegen generate --spec project.yml
```

There are no third-party runtime dependencies.
