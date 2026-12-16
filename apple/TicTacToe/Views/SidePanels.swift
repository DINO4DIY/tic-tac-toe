import SwiftUI

struct SidePanelsView: View {
    var body: some View {
        VStack(spacing: 16) {
            ModePanelView()
            ScorePanelView()
        }
    }
}

private struct ModePanelView: View {
    @EnvironmentObject private var model: GameModel
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Namespace private var thumbNamespace

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeader(title: "Game mode")

            ModeSwitcher(namespace: thumbNamespace)
                .padding(.top, 14)

            if model.mode == .computer {
                difficultySection
                    .padding(.top, 16)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Text(model.mode.note)
                .font(AppFont.regular(12, relativeTo: .footnote))
                .foregroundStyle(palette.muted)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 14)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 24)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.28), value: model.mode)
    }

    private var difficultySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Computer skill")
                .textCase(.uppercase)
                .tracking(1.3)
                .font(AppFont.bold(9.5, relativeTo: .caption2))
                .foregroundStyle(palette.muted)

            HStack(spacing: 6) {
                ForEach(Difficulty.allCases) { difficulty in
                    ChoiceButton(
                        title: difficulty.title,
                        isSelected: model.difficulty == difficulty
                    ) {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85)) {
                            model.selectDifficulty(difficulty)
                        }
                    }
                    .accessibilityIdentifier("difficulty-\(difficulty.rawValue)")
                    .accessibilityLabel("\(difficulty.title) computer")
                    .accessibilityHint(difficulty.detail)
                    .accessibilityAddTraits(model.difficulty == difficulty ? .isSelected : [])
                }
            }
        }
    }
}

private struct ModeSwitcher: View {
    let namespace: Namespace.ID

    @EnvironmentObject private var model: GameModel
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(GameMode.allCases) { mode in
                ModeSegment(
                    mode: mode,
                    isSelected: model.mode == mode,
                    namespace: namespace
                ) {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.82)) {
                        model.selectMode(mode)
                    }
                }
                .accessibilityIdentifier("mode-\(mode.rawValue)")
            }
        }
        .padding(4)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(palette.well)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(palette.wellBorder, lineWidth: 1)
                )
        }
    }
}

private struct ModeSegment: View {
    let mode: GameMode
    let isSelected: Bool
    let namespace: Namespace.ID
    let action: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: mode.symbol)
                    .font(.system(size: 15, weight: .semibold))
                Text(mode.title)
            }
            .font(AppFont.demibold(12.5, relativeTo: .subheadline))
            .foregroundStyle(
                isSelected
                    ? palette.thumbText
                    : (isHovering ? palette.text : palette.segmentText)
            )
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(palette.thumb)
                        .shadow(color: Color.black.opacity(0.22), radius: 8, x: 0, y: 5)
                        .matchedGeometryEffect(id: "mode-thumb", in: namespace)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) {
                isHovering = hovering
            }
        }
        .accessibilityLabel(mode.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct ChoiceButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.demibold(12, relativeTo: .footnote))
                .foregroundStyle(isSelected ? palette.text : palette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(
                            isSelected
                                ? palette.o.opacity(0.1)
                                : (isHovering ? palette.well : Color.clear)
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(
                            isSelected
                                ? palette.o.opacity(0.45)
                                : (isHovering ? palette.borderStrong : palette.border),
                            lineWidth: 1
                        )
                )
                .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle(pressedScale: 0.97))
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) {
                isHovering = hovering
            }
        }
    }
}

private struct ScorePanelView: View {
    @EnvironmentObject private var model: GameModel
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                SectionHeader(title: "Scoreboard")
                Spacer(minLength: 8)

                Button {
                    model.resetScores()
                } label: {
                    Text("Reset")
                        .font(AppFont.demibold(11.5, relativeTo: .caption))
                        .foregroundStyle(palette.muted)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!model.canResetScores)
                .opacity(model.canResetScores ? 1 : 0.35)
                .accessibilityIdentifier("reset-scores")
                .accessibilityHint("Clears the scoreboard for this match.")
            }
            .padding(.bottom, 14)

            VStack(spacing: 8) {
                ScoreRowView(
                    icon: .x,
                    name: model.name(for: .x),
                    letter: "X",
                    value: model.scores.x,
                    tint: palette.x,
                    isHighlighted: model.isRoundOver && model.winner == .x,
                    identifier: "score-x"
                )
                ScoreRowView(
                    icon: .draw,
                    name: "Draws",
                    letter: "No winner",
                    value: model.scores.draws,
                    tint: palette.muted,
                    isHighlighted: model.isRoundOver && model.isDraw,
                    identifier: "score-draws"
                )
                ScoreRowView(
                    icon: .o,
                    name: model.name(for: .o),
                    letter: "O",
                    value: model.scores.o,
                    tint: palette.o,
                    isHighlighted: model.isRoundOver && model.winner == .o,
                    identifier: "score-o"
                )
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 24)
    }
}

private struct ScoreRowView: View {
    enum Icon {
        case x
        case o
        case draw
    }

    let icon: Icon
    let name: String
    let letter: String
    let value: Int
    let tint: Color
    let isHighlighted: Bool
    let identifier: String

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            iconView
                .frame(width: 18, height: 18)
                .opacity(icon == .draw ? 0.8 : 1)
                .shadow(color: tint.opacity(0.22), radius: 6)

            VStack(alignment: .leading, spacing: 1) {
                Text(name)
                    .font(AppFont.demibold(13, relativeTo: .body))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                Text(letter)
                    .textCase(.uppercase)
                    .tracking(1.2)
                    .font(AppFont.bold(9, relativeTo: .caption2))
                    .foregroundStyle(palette.muted)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text("\(value)")
                .font(AppFont.demibold(24, relativeTo: .title2))
                .monospacedDigit()
                .foregroundStyle(icon == .draw ? palette.textSecondary : palette.text)
                .contentTransition(.numericText(value: Double(value)))
                .animation(
                    reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.78),
                    value: value
                )
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isHighlighted ? tint.opacity(0.085) : palette.scoreRowFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isHighlighted ? tint.opacity(0.32) : Color.clear, lineWidth: 1)
        )
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: isHighlighted)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(letter), \(value)")
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder
    private var iconView: some View {
        switch icon {
        case .x:
            MarkGlyph(player: .x, color: tint, size: 18)
        case .o:
            MarkGlyph(player: .o, color: tint, size: 18)
        case .draw:
            DrawGlyph(color: tint, size: 18)
        }
    }
}
