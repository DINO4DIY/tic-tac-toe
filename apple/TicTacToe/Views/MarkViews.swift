import SwiftUI

struct MarkLine: Shape {
    let start: CGPoint
    let end: CGPoint

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(
            x: rect.minX + start.x * rect.width,
            y: rect.minY + start.y * rect.height
        ))
        path.addLine(to: CGPoint(
            x: rect.minX + end.x * rect.width,
            y: rect.minY + end.y * rect.height
        ))
        return path
    }
}

private let xLineOne = MarkLine(start: CGPoint(x: 0.27, y: 0.27), end: CGPoint(x: 0.73, y: 0.73))
private let xLineTwo = MarkLine(start: CGPoint(x: 0.73, y: 0.27), end: CGPoint(x: 0.27, y: 0.73))

/// A crisp, static X or O used in chips, headers and hints.
struct MarkGlyph: View {
    let player: Player
    let color: Color
    let size: CGFloat

    var body: some View {
        ZStack {
            switch player {
            case .x:
                xLineOne.stroke(color, style: strokeStyle)
                xLineTwo.stroke(color, style: strokeStyle)
            case .o:
                Circle()
                    .inset(by: size * 0.27)
                    .stroke(color, style: strokeStyle)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var strokeStyle: StrokeStyle {
        StrokeStyle(lineWidth: size * 0.095, lineCap: .round, lineJoin: .round)
    }
}

/// The mark that appears on a played square and draws itself in.
struct AnimatedMark: View {
    let player: Player
    let color: Color
    let size: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var firstProgress: CGFloat = 0
    @State private var secondProgress: CGFloat = 0

    var body: some View {
        ZStack {
            switch player {
            case .x:
                xLineOne
                    .trim(from: 0, to: firstProgress)
                    .stroke(color, style: strokeStyle)
                xLineTwo
                    .trim(from: 0, to: secondProgress)
                    .stroke(color, style: strokeStyle)
            case .o:
                Circle()
                    .inset(by: size * 0.27)
                    .trim(from: 0, to: firstProgress)
                    .stroke(color, style: strokeStyle)
                    .rotationEffect(.degrees(-90))
            }
        }
        .frame(width: size, height: size)
        .onAppear {
            if reduceMotion {
                firstProgress = 1
                secondProgress = 1
            } else {
                withAnimation(.easeOut(duration: 0.34)) {
                    firstProgress = 1
                }
                withAnimation(.easeOut(duration: 0.34).delay(0.11)) {
                    secondProgress = 1
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var strokeStyle: StrokeStyle {
        StrokeStyle(lineWidth: size * 0.095, lineCap: .round, lineJoin: .round)
    }
}

struct DrawGlyph: View {
    let color: Color
    let size: CGFloat

    var body: some View {
        ZStack {
            MarkLine(start: CGPoint(x: 0.27, y: 0.38), end: CGPoint(x: 0.73, y: 0.38))
                .stroke(color, style: strokeStyle)
            MarkLine(start: CGPoint(x: 0.27, y: 0.62), end: CGPoint(x: 0.73, y: 0.62))
                .stroke(color, style: strokeStyle)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var strokeStyle: StrokeStyle {
        StrokeStyle(lineWidth: size * 0.095, lineCap: .round, lineJoin: .round)
    }
}

struct BrandMarkView: View {
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [palette.x.opacity(0.18), palette.o.opacity(0.12)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(palette.iconFill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(palette.border, lineWidth: 1)
                )
                .shadow(color: palette.cardShadow.opacity(palette.isDark ? 0.35 : 0.2), radius: 10, x: 0, y: 5)

            Canvas { context, size in
                let side = size.width

                var xPath = Path()
                xPath.move(to: CGPoint(x: side * 0.26, y: side * 0.26))
                xPath.addLine(to: CGPoint(x: side * 0.47, y: side * 0.47))
                xPath.move(to: CGPoint(x: side * 0.47, y: side * 0.26))
                xPath.addLine(to: CGPoint(x: side * 0.26, y: side * 0.47))
                context.stroke(
                    xPath,
                    with: .color(palette.x),
                    style: StrokeStyle(lineWidth: side * 0.082, lineCap: .round, lineJoin: .round)
                )

                let circleRect = CGRect(
                    x: side * 0.578,
                    y: side * 0.578,
                    width: side * 0.262,
                    height: side * 0.262
                )
                context.stroke(
                    Path(ellipseIn: circleRect),
                    with: .color(palette.o),
                    style: StrokeStyle(lineWidth: side * 0.082, lineCap: .round)
                )
            }
        }
        .frame(width: 44, height: 44)
        .accessibilityHidden(true)
    }
}
