# Tic Tac Toe for iPhone, iPad, and Mac

The native SwiftUI version of the game. One shared codebase produces an iPhone/iPad app and a Mac app, with the same rules, opponent, scoring, themes, sounds, and celebration as the browser version.

## Screenshots

| iPhone, light | iPhone, dark | iPhone, win |
| --- | --- | --- |
| ![iPhone in light appearance](screenshots/iphone-light-mode.jpg) | ![iPhone in dark appearance](screenshots/iphone-dark-mode.jpg) | ![iPhone after a winning round](screenshots/iphone-win.jpg) |

![iPad in the two-column layout](screenshots/ipad-light.jpg)

![Mac app window in the two-column layout](screenshots/macos-light.jpg)

## Open the app

Open `TicTacToe.xcodeproj` in Xcode, choose a scheme, and run:

- **TicTacToe** — iPhone and iPad (a universal iOS app).
- **TicTacToeMac** — native Mac app.

The project was built and verified with Xcode 26.3. The deployment targets are iOS/iPadOS 17.0 and macOS 14.0.

The bundle identifiers are placeholders (`com.example.*`). Before installing on a physical device or distributing, select your team under Signing & Capabilities and change the bundle identifiers to your own. The Mac target does not enable App Sandbox by default; enable it if you plan to submit to the Mac App Store.

## What is included

- **Friends and Computer modes**, with Casual, Sharp, and Unbeatable opponents. The Unbeatable opponent uses the same minimax rules as the web version.
- **Alternating opening move** each round and per-match scoreboard for X, O, and draws.
- **Persistence** for mode, skill, appearance, sound preference, and scores through `UserDefaults`. The board and round number are session-only.
- **Native interactions**: hover previews on Mac and iPad pointer, pressed/hover states, keyboard shortcuts (`1`–`9`, `R`, and `⌘R` on Mac), haptics on iPhone/iPad, and synthesized sound effects built with AVAudioEngine.
- **SwiftUI presentation**: glass-style cards, animated X/O strokes, glowing winning cells, contrast fading for other cells, canvas confetti, and light/dark palettes.
- **Accessibility**: VoiceOver labels for every square and control, accessibility announcements when the turn changes or a round ends, reduced-motion handling, and Dynamic Type-friendly text.
- **System appearance awareness**: the app follows the system by default. The appearance button switches between light and dark; right-clicking (Mac) or long-pressing (iPhone/iPad) offers *Match System Appearance*.

## Controls

| Action | Touch / pointer | Keyboard |
| --- | --- | --- |
| Play a square | Tap or click it | `1`–`9` |
| New round | **New round** button | `R` (or `⌘R` on Mac) |
| Change mode / skill | Use the side panels | — |
| Sound | Speaker button | — |
| Appearance | Sun/moon button; context menu resets to system | — |

Changing mode or skill starts a fresh match and clears the scoreboard, just like the web version.

## Tests

The repository includes unit tests for the engine and game model, plus XCUITests that drive the real iPhone/iPad interface.

```bash
# macOS unit tests
xcodebuild -project TicTacToe.xcodeproj -scheme TicTacToeMac \
  -destination 'platform=macOS' test

# iPhone/iPad unit tests and UI tests
xcodebuild -project TicTacToe.xcodeproj -scheme TicTacToe \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

If `xcodebuild` reports that Xcode is required, your shell is probably using Command Line Tools. Prefix the commands with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`, or make Xcode active with `sudo xcode-select -s /Applications/Xcode.app`.

- `GameEngineTests` (12 tests) cover win detection, forced wins and blocks, legal moves, and exhaustively verify that Unbeatable never loses.
- `GameModelTests` (8 tests) cover scoring, round alternation, draws, computer turns, cancellation, and persistence.
- `TicTacToeUITests` (2 tests) exercise a Friends-mode win, the celebration state, starting the next round, a computer reply, changing skill, switching mode, and toggling sound and appearance.

The UI tests launch the app with `-ui-testing`, which gives them a reset and isolated preferences suite.

## Project layout

```text
apple/
  TicTacToe.xcodeproj/        Open this in Xcode
  project.yml                 XcodeGen specification
  TicTacToe/
    TicTacToeApp.swift        App entry, window, Mac commands
    Models/
      GameEngine.swift        Rules and minimax opponent
      GameModel.swift         Observable state, persistence, turn scheduling
    Audio/
      SoundPlayer.swift       Synthesized AVAudioEngine effects
    Design/
      Palette.swift           Light/dark colors and fonts
    Views/
      ContentView.swift       Adaptive layout, header, footer, background
      BoardCardView.swift     Status, player chips, square grid, new round
      SidePanels.swift        Mode and scoreboard panels
      MarkViews.swift         X/O glyphs and draw animation
      ConfettiView.swift      Canvas particle system
      Components.swift        Shared cards, buttons, toast
    Assets.xcassets/          App icon and accent color
  Tests/                      Unit tests
  UITests/                    XCUITest coverage
  screenshots/                Native preview images
```

The checked-in `.xcodeproj` is ready to open. If you change `project.yml`, regenerate it with [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.49 or newer:

```bash
xcodegen generate --spec project.yml
```

There are no third-party runtime dependencies.
