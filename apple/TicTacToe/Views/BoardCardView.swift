import SwiftUI

struct BoardCardView: View {
    @Environment(\.palette) private var palette

    let isCompact: Bool
    let boardMaxWidth: CGFloat

    var body: some View {
        VStack(spacing: 16) {
            BoardHeaderView(isCompact: isCompact)
            BoardView(maxWidth: boardMaxWidth)
            BoardFooterView()
        }
        .padding(isCompact ? 18 : 22)
        .cardSurface(radius: isCompact ? 26 : 30)
    }
}

private struct BoardHeaderView: View {
    let isCompact: Bool

    @EnvironmentObject private var model: GameModel
    @Environment(\.palette) private var palette

    private var toneColor: Color { model.tone.color(in: palette) }
    private var titleSize: CGFloat { isCompact ? 24 : 27 }
    private var markSize: CGFloat { isCompact ? 21 : 24 }

    var body: some View {
        if isCompact {
            VStack(alignment: .leading, spacing: 12) {
                statusBlock
                playersBlock.frame(maxWidth: .infinity)
            }
        } else {
            HStack(alignment: .center, spacing: 12) {
                statusBlock
                Spacer(minLength: 8)
                playersBlock
            }
        }
    }

    private var statusBlock: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 9) {
                LiveDot(color: toneColor, isActive: !model.isRoundOver)
                Text(model.statusKicker)
                    .textCase(.uppercase)
                    .tracking(1.4)
                    .font(AppFont.bold(10.5, relativeTo: .caption))
                    .foregroundStyle(palette.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            HStack(spacing: isCompact ? 8 : 10) {
                statusIcon
                    .shadow(color: toneColor.opacity(0.35), radius: 6)
                Text(model.statusTitle)
                    .font(AppFont.display(titleSize, relativeTo: .title2))
                    .tracking(-0.6)
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .accessibilityIdentifier("status-title")
                if model.isComputerThinking {
                    ThinkingDots()
                }
            }
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch model.tone {
        case .x:
            MarkGlyph(player: .x, color: palette.x, size: markSize)
        case .o:
            MarkGlyph(player: .o, color: palette.o, size: markSize)
        case .draw:
            DrawGlyph(color: palette.muted, size: markSize)
        }
    }

    private var playersBlock: some View {
        HStack(spacing: 6) {
            PlayerChipView(player: .x, fillWidth: isCompact)
            PlayerChipView(player: .o, fillWidth: isCompact)
        }
    }
}

private struct PlayerChipView: View {
    let player: Player
    let fillWidth: Bool

    @EnvironmentObject private var model: GameModel
    @Environment(\.palette) private var palette

    var body: some View {
        let name = model.name(for: player)
        let active = !model.isRoundOver && model.current == player
        let isWinner = model.winner == player
        let color = player.color(in: palette)

        HStack(spacing: 7) {
            MarkGlyph(player: player, color: color, size: 15)
                .opacity(active || isWinner ? 1 : 0.55)
                .shadow(color: active || isWinner ? color.opacity(0.38) : .clear, radius: 5)
            Text(name)
                .font(AppFont.demibold(12.5, relativeTo: .footnote))
                .foregroundStyle(active || isWinner ? palette.text : palette.muted)
                .lineLimit(1)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 11)
        .frame(maxWidth: fillWidth ? .infinity : nil)
        .background(
            Capsule(style: .continuous)
                .fill(active ? palette.chipActiveFill : isWinner ? color.opacity(0.09) : Color.clear)
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(active ? palette.border : isWinner ? color.opacity(0.32) : Color.clear, lineWidth: 1)
        )
        .contentShape(Capsule(style: .continuous))
        .animation(.easeInOut(duration: 0.22), value: active)
        .animation(.easeInOut(duration: 0.22), value: isWinner)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(player.rawValue)\(isWinner ? ", winner" : "")")
    }
}

private struct BoardFooterView: View {
    @EnvironmentObject private var model: GameModel
    @Environment(\.palette) private var palette
    @State private var isHovering = false

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(model.hint)
                .font(AppFont.regular(12, relativeTo: .caption))
                .foregroundStyle(palette.muted)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                model.newRound()
            } label: {
                HStack(spacing: 8) {
                    Text("New round")
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 13, weight: .semibold))
                }
                .font(AppFont.demibold(13, relativeTo: .subheadline))
                .foregroundStyle(palette.primaryButtonText)
                .padding(.horizontal, 16)
                .frame(height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(isHovering ? palette.primaryButtonHoverFill : palette.primaryButtonFill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(
                            model.isRoundOver ? model.tone.color(in: palette).opacity(0.35) : Color.clear,
                            lineWidth: 1.5
                        )
                )
                .shadow(color: palette.cardShadow.opacity(0.55), radius: 14, x: 0, y: 9)
            }
            .buttonStyle(PressableButtonStyle())
            .keyboardShortcut("r", modifiers: [])
            .onHover { hovering in
                isHovering = hovering
            }
            .accessibilityLabel("New round")
            .accessibilityHint("Starts a new round. Press R.")
            .accessibilityIdentifier("new-round")
        }
    }
}

private struct BoardView: View {
    @EnvironmentObject private var model: GameModel

    let maxWidth: CGFloat
    @State private var hoveredIndex: Int?

    private let spacing: CGFloat = 12

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let cell = (side - spacing * 2) / 3

            VStack(spacing: spacing) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: spacing) {
                        ForEach(0..<3, id: \.self) { column in
                            BoardCellView(
                                index: row * 3 + column,
                                side: cell,
                                hoveredIndex: $hoveredIndex
                            )
                        }
                    }
                }
            }
            .frame(width: side, height: side)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: maxWidth)
        .frame(maxWidth: .infinity, alignment: .center)
        .background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: BoardCenterKey.self,
                    value: CGPoint(
                        x: proxy.frame(in: .named("root")).midX,
                        y: proxy.frame(in: .named("root")).midY
                    )
                )
            }
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Tic-tac-toe board, 3 by 3")
    }
}

private struct BoardCellView: View {
    let index: Int
    let side: CGFloat
    @Binding var hoveredIndex: Int?

    @EnvironmentObject private var model: GameModel
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var mark: Player? { model.board[index] }
    private var isWinning: Bool { model.isWinningCell(index) }
    private var isPlayable: Bool { model.canHumanPlay && mark == nil }
    private var isHovered: Bool { hoveredIndex == index && isPlayable }
    private var isDimmed: Bool { model.winner != nil && !isWinning }
    private var markColor: Color? { mark?.color(in: palette) }
    private var cornerRadius: CGFloat { side * 0.16 }

    var body: some View {
        Button {
            model.playCell(index)
        } label: {
            cellContent
        }
        .buttonStyle(PressableButtonStyle(pressedScale: 0.97))
        .disabled(!isPlayable)
        .onHover { hovering in
            guard isPlayable else { return }
            if hovering {
                hoveredIndex = index
            } else if hoveredIndex == index {
                hoveredIndex = nil
            }
        }
        .keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: [])
        .accessibilityIdentifier("cell-\(index)")
        .accessibilityLabel("Row \(index / 3 + 1), column \(index % 3 + 1), \(mark?.rawValue ?? "empty")")
        .accessibilityHint(isPlayable ? "Press \(index + 1) to play this square." : "")
    }

    private var cellContent: some View {
        ZStack {
            backgroundShape

            if let mark, let color = markColor {
                AnimatedMark(player: mark, color: color, size: side * 0.6)
                    .shadow(color: isWinning ? color.opacity(0.55) : .clear, radius: isWinning ? 8 : 0)
            } else if isHovered {
                MarkGlyph(player: model.current, color: model.current.color(in: palette), size: side * 0.56)
                    .opacity(palette.ghostOpacity)
                    .transition(.opacity)
            }
        }
        .frame(width: side, height: side)
        .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .opacity(isDimmed ? 0.5 : 1)
        .saturation(isDimmed ? 0.75 : 1)
        .offset(y: isHovered ? -2 : 0)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: isWinning)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: isDimmed)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: isHovered)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: model.current)
    }

    private var backgroundShape: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let fill: LinearGradient
        let border: Color
        let shadowColor: Color
        let shadowRadius: CGFloat
        let shadowY: CGFloat

        if isWinning, let color = markColor {
            fill = LinearGradient(
                colors: [color.opacity(0.17), color.opacity(0.05)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            border = color.opacity(0.5)
            shadowColor = color.opacity(0.32)
            shadowRadius = 18
            shadowY = 10
        } else if isHovered {
            fill = LinearGradient(
                colors: [palette.cellHoverTop, palette.cellHoverBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            border = palette.cellHoverBorder
            shadowColor = palette.cellHoverShadow
            shadowRadius = 10
            shadowY = 6
        } else {
            fill = LinearGradient(
                colors: [palette.cellTop, palette.cellBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            border = palette.cellBorder
            shadowColor = palette.cellShadow
            shadowRadius = 5
            shadowY = 3
        }

        return shape
            .fill(fill)
            .overlay(shape.strokeBorder(border, lineWidth: 1))
            .shadow(color: shadowColor, radius: shadowRadius, x: 0, y: shadowY)
    }
}

private struct LiveDot: View {
    let color: Color
    let isActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isActive || reduceMotion)) { timeline in
            let phase = max(0, timeline.date.timeIntervalSinceReferenceDate)
                .truncatingRemainder(dividingBy: 2.2) / 2.2

            ZStack {
                Circle()
                    .fill(color.opacity(0.3))
                    .frame(width: 8, height: 8)
                    .scaleEffect(isActive && !reduceMotion ? 1 + phase * 1.9 : 1.5)
                    .opacity(isActive && !reduceMotion ? 1 - phase : 0.35)
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
            }
            .frame(width: 18, height: 18)
        }
    }
}

private struct ThinkingDots: View {
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.24)) { context in
            let tick = Int(context.date.timeIntervalSinceReferenceDate / 0.24) % 4

            HStack(spacing: 3) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(palette.text)
                        .frame(width: 4, height: 4)
                        .scaleEffect(reduceMotion ? 1 : (index == tick ? 1.25 : 1))
                        .opacity(reduceMotion ? 0.85 : (index == tick ? 1 : 0.3))
                }
            }
        }
        .padding(.top, 8)
        .accessibilityHidden(true)
    }
}
