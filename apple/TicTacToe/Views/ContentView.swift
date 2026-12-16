import SwiftUI

#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Applies the effective appearance and hands every descendant its palette.
struct RootView: View {
    @EnvironmentObject private var model: GameModel
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        let scheme = model.appearance.colorScheme ?? systemScheme

        ContentView()
            .environment(\.palette, Palette(colorScheme: scheme))
            .preferredColorScheme(model.appearance.colorScheme)
    }
}

struct ContentView: View {
    @EnvironmentObject private var model: GameModel
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var boardCenter: CGPoint = .zero

    var body: some View {
        ZStack {
            AuroraBackground()
                .ignoresSafeArea()

            GeometryReader { proxy in
                let size = proxy.size
                let isWide = size.width >= 940
                let isCompact = size.width < 560
                let horizontalPadding: CGFloat = isWide ? 28 : (size.width < 420 ? 14 : 18)
                let verticalPadding: CGFloat = isWide ? 22 : 14
                let contentMaxWidth: CGFloat = isWide ? 1040 : 640
                let boardMaxWidth: CGFloat = isWide
                    ? min(470, max(420, size.height * 0.46))
                    : 440

                ZStack {
                    ScrollView(.vertical) {
                        VStack(spacing: isWide ? 18 : 14) {
                            HeaderView()

                            if isWide {
                                HStack(alignment: .top, spacing: 20) {
                                    BoardCardView(isCompact: false, boardMaxWidth: boardMaxWidth)
                                    SidePanelsView()
                                        .frame(width: 352)
                                }
                            } else {
                                VStack(spacing: 14) {
                                    BoardCardView(isCompact: isCompact, boardMaxWidth: boardMaxWidth)
                                    SidePanelsView()
                                }
                                .frame(maxWidth: 600)
                            }

                            FooterView()
                        }
                        .padding(.horizontal, horizontalPadding)
                        .padding(.vertical, verticalPadding)
                        .frame(maxWidth: contentMaxWidth)
                        .frame(minHeight: size.height, alignment: .center)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollIndicators(.hidden)
                    .scrollBounceBehavior(.basedOnSize)

                    ConfettiView(trigger: model.confettiToken, origin: boardCenter)

                    if let toast = model.toast {
                        ToastView(message: toast.text)
                            .padding(.bottom, 16)
                            .padding(.horizontal, 16)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .coordinateSpace(name: "root")
                .animation(
                    reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.82),
                    value: model.toast
                )
            }
        }
        .onPreferenceChange(BoardCenterKey.self) { center in
            boardCenter = center
        }
        .onChange(of: model.statusTitle) { _, title in
            AccessibilityAnnouncer.announce("\(model.statusKicker). \(title)")
        }
        .onChange(of: model.toast) { _, toast in
            if let toast {
                AccessibilityAnnouncer.announce(toast.text)
            }
        }
    }
}

private struct HeaderView: View {
    @EnvironmentObject private var model: GameModel
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 12) {
            BrandMarkView()

            VStack(alignment: .leading, spacing: 3) {
                Text("Tic Tac Toe")
                    .font(AppFont.display(18, relativeTo: .headline))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                Text("THREE IN A ROW")
                    .font(AppFont.bold(10, relativeTo: .caption2))
                    .tracking(1.6)
                    .foregroundStyle(palette.muted)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            IconButton(
                systemName: model.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill",
                accessibilityLabel: "Sound",
                action: { model.toggleSound() }
            )
            .accessibilityIdentifier("sound-toggle")
            .accessibilityValue(model.soundEnabled ? "On" : "Off")

            IconButton(
                systemName: palette.isDark ? "sun.max.fill" : "moon.fill",
                accessibilityLabel: palette.isDark
                    ? "Switch to light appearance"
                    : "Switch to dark appearance",
                action: {
                    let next: Appearance = palette.isDark ? .light : .dark
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
                        model.setAppearance(next)
                    }
                }
            )
            .accessibilityIdentifier("appearance-toggle")
            .contextMenu {
                Button("Match System Appearance") {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
                        model.setAppearance(.system)
                    }
                }
            }
            .accessibilityAction(named: "Match System Appearance") {
                model.setAppearance(.system)
            }
        }
        .padding(.horizontal, 2)
    }
}

private struct FooterView: View {
    @Environment(\.palette) private var palette

    private var showsKeyboardHints: Bool {
        #if os(macOS)
        return true
        #else
        return UIDevice.current.userInterfaceIdiom == .pad
        #endif
    }

    var body: some View {
        Group {
            if showsKeyboardHints {
                HStack(spacing: 12) {
                    tagline
                    Spacer(minLength: 12)
                    keyboardHints
                }
            } else {
                tagline
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .padding(.horizontal, 4)
    }

    private var tagline: some View {
        Text("Three in a row wins.")
            .font(AppFont.regular(11.5, relativeTo: .caption2))
            .foregroundStyle(palette.muted)
    }

    private var keyboardHints: some View {
        HStack(spacing: 5) {
            KeyCap(text: "1–9")
            Text("play")
            Text("·").opacity(0.6)
            KeyCap(text: "R")
            Text("new round")
        }
        .font(AppFont.regular(11.5, relativeTo: .caption2))
        .foregroundStyle(palette.muted)
    }
}

private struct KeyCap: View {
    let text: String

    @Environment(\.palette) private var palette

    var body: some View {
        Text(text)
            .font(AppFont.demibold(10, relativeTo: .caption2))
            .foregroundStyle(palette.textSecondary)
            .padding(.horizontal, 5)
            .frame(minWidth: 20, minHeight: 20)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(palette.well)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(palette.border, lineWidth: 1)
            )
    }
}

enum AccessibilityAnnouncer {
    static func announce(_ message: String) {
        #if os(iOS)
        DispatchQueue.main.async {
            UIAccessibility.post(notification: .announcement, argument: message)
        }
        #elseif os(macOS)
        guard let window = NSApp.mainWindow ?? NSApp.windows.first else { return }
        NSAccessibility.post(
            element: window,
            notification: .announcementRequested,
            userInfo: [
                .announcement: message,
                .priority: NSAccessibilityPriorityLevel.medium.rawValue
            ]
        )
        #endif
    }
}
