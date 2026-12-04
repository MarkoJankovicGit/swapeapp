import SwiftUI

/// The "video": a motion-graphics scene drawn in SwiftUI. `progress` (0...1) drives the animation.
struct SceneView: View {
    let scene: VideoScene
    var progress: Double

    private var dark: Bool { scene.isDark }
    private var fg: Color { dark ? Brand.videoWhite : Brand.videoInk }
    private var bg: Color { dark ? Brand.videoDark : Brand.videoPaper }
    private var appear: Double { min(1, progress * 4) } // first quarter builds the scene

    var body: some View {
        ZStack(alignment: .topLeading) {
            bg
            GridPattern(color: fg.opacity(dark ? 0.05 : 0.06))

            GeometryReader { geo in
                let w = geo.size.width
                content(w: w)
                    .padding(.horizontal, Metrics.margin + 4)
                    .padding(.top, geo.size.height * 0.15)
            }
        }
    }

    @ViewBuilder
    private func content(w: CGFloat) -> some View {
        switch scene {
        case let .bigNumber(text, chart, _):
            VStack(alignment: .leading, spacing: 0) {
                Text(text)
                    .font(Fonts.serif(text.count > 4 ? 110 : 160, .medium))
                    .foregroundStyle(fg)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .opacity(appear)
                    .offset(y: (1 - appear) * 20)
                if chart {
                    RisingLine()
                        .trim(from: 0, to: min(1, progress * 2.2))
                        .stroke(Brand.signal, style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                        .frame(height: 130)
                        .overlay(alignment: .topTrailing) {
                            Circle().fill(Brand.signal).frame(width: 13, height: 13)
                                .offset(x: 6, y: -6)
                                .opacity(progress > 0.45 ? 1 : 0)
                        }
                        .padding(.trailing, 10)
                }
            }
        case let .bar(text, fraction, _):
            VStack(alignment: .leading, spacing: 22) {
                Text(text)
                    .font(Fonts.serif(110, .medium))
                    .foregroundStyle(fg)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .opacity(appear)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(fg.opacity(0.18))
                        Capsule().fill(Brand.signal)
                            .frame(width: g.size.width * fraction * min(1, progress * 2))
                    }
                }
                .frame(height: 6)
            }
        case .boxes:
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 6).stroke(fg, lineWidth: 2.5).frame(width: 66, height: 66)
                Image(systemName: "arrow.right").font(.system(size: 26, weight: .light)).foregroundStyle(Brand.pen)
                    .opacity(progress > 0.15 ? 1 : 0)
                ZStack {
                    RoundedRectangle(cornerRadius: 6).fill(Brand.highlighter)
                    RoundedRectangle(cornerRadius: 6).stroke(fg, lineWidth: 2.5)
                    Image(systemName: "checkmark").font(.system(size: 30, weight: .semibold)).foregroundStyle(Brand.videoInk)
                        .opacity(progress > 0.4 ? 1 : 0)
                        .scaleEffect(progress > 0.4 ? 1 : 0.4)
                }
                .frame(width: 66, height: 66)
                .opacity(progress > 0.25 ? 1 : 0)
            }
            .animation(.spring(duration: 0.4), value: progress > 0.4)
            .padding(.top, 70)
        case let .word(text, _):
            Text(text)
                .font(Fonts.serif(96, .semibold))
                .foregroundStyle(fg)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .opacity(appear)
                .scaleEffect(0.92 + 0.08 * appear, anchor: .leading)
                .padding(.top, 40)
        }
    }
}

nonisolated struct RisingLine: Shape {
    func path(in r: CGRect) -> Path {
        let pts: [(CGFloat, CGFloat)] = [(0, 0.95), (0.13, 0.82), (0.25, 0.86), (0.38, 0.6), (0.5, 0.66), (0.63, 0.42), (0.75, 0.5), (0.88, 0.25), (1, 0.05)]
        var p = Path()
        p.move(to: CGPoint(x: r.minX + pts[0].0 * r.width, y: r.minY + pts[0].1 * r.height))
        for q in pts.dropFirst() { p.addLine(to: CGPoint(x: r.minX + q.0 * r.width, y: r.minY + q.1 * r.height)) }
        return p
    }
}

struct GridPattern: View {
    var color: Color
    var spacing: CGFloat = 34
    var body: some View {
        Canvas { ctx, size in
            var p = Path()
            var x: CGFloat = 0
            while x < size.width { p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: size.height)); x += spacing }
            var y: CGFloat = 0
            while y < size.height { p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y)); y += spacing }
            ctx.stroke(p, with: .color(color), lineWidth: 1)
        }
        .allowsHitTesting(false)
    }
}
