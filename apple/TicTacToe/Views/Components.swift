import SwiftUI

struct PressableButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.97

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? pressedScale : 1))
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct AuroraBackground: View {
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            palette.background

            GeometryReader { proxy in
                let width = proxy.size.width
                let height = proxy.size.height
                let xOrb = max(width * 0.66, 560)
                let oOrb = max(width * 0.72, 600)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [palette.x.opacity(palette.orbXOpacity), palette.x.opacity(0)],
                            center: .center,
                            startRadius: 0,
                            endRadius: xOrb * 0.5
                        )
                    )
                    .frame(width: xOrb, height: xOrb)
                    .position(x: width * 0.06, y: height * 0.01)
                    .blur(radius: 55)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [palette.o.opacity(palette.orbOOpacity), palette.o.opacity(0)],
                            center: .center,
                            startRadius: 0,
                            endRadius: oOrb * 0.5
                        )
                    )
                    .frame(width: oOrb, height: oOrb)
                    .position(x: width * 0.96, y: height * 1.0)
                    .blur(radius: 65)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct CardSurfaceModifier: ViewModifier {
    let radius: CGFloat

    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(palette.panelColor)
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(palette.panelSheen), Color.white.opacity(0)],
                                startPoint: .topLeading,
                                endPoint: .center
                            )
                        )
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(palette.border, lineWidth: 1)
                }
                .shadow(color: palette.cardShadow, radius: 30, x: 0, y: 20)
            }
    }
}

extension View {
    func cardSurface(radius: CGFloat) -> some View {
        modifier(CardSurfaceModifier(radius: radius))
    }
}

struct SectionHeader: View {
    let title: String

    @Environment(\.palette) private var palette

    var body: some View {
        Text(title)
            .textCase(.uppercase)
            .tracking(1.5)
            .font(AppFont.bold(11, relativeTo: .caption))
            .foregroundStyle(palette.muted)
            .lineLimit(1)
    }
}

struct IconButton: View {
    let systemName: String
    let accessibilityLabel: String
    let action: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(isHovering ? palette.text : palette.textSecondary)
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(isHovering ? palette.iconFillHover : palette.iconFill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(palette.border, lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) {
                isHovering = hovering
            }
        }
        .accessibilityLabel(accessibilityLabel)
    }
}

struct ToastView: View {
    let message: String

    @Environment(\.palette) private var palette

    var body: some View {
        Text(message)
            .font(AppFont.demibold(12.5, relativeTo: .footnote))
            .foregroundStyle(palette.primaryButtonText)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(palette.primaryButtonFill)
            )
            .shadow(color: palette.cardShadow, radius: 16, x: 0, y: 8)
            .accessibilityAddTraits(.isStaticText)
    }
}
