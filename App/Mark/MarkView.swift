import SwiftUI

/// Mark, the living highlighter stroke. If an image named "mark-<pose>" exists in the asset
/// catalog (generated with kie.ai), it is used; otherwise Mark is drawn in vector.
struct MarkView: View {
    enum Pose: String, CaseIterable {
        case hello, point, run, hmm, happy, rest, calendar, card, circle
    }

    var pose: Pose = .hello
    var size: CGFloat = 110
    @State private var bob = false

    var body: some View {
        Group {
            if let ui = UIImage(named: "mark-\(pose.rawValue)") {
                Image(uiImage: ui).resizable().scaledToFit()
            } else {
                VectorMark(pose: pose)
            }
        }
        .frame(width: size, height: size * 0.8)
        .offset(y: bob ? -2 : 2)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { bob = true }
        }
        .accessibilityLabel("Mark")
    }
}

private struct VectorMark: View {
    let pose: MarkView.Pose
    private let penColor = Color(hex: 0x2C46B0)
    private let inkColor = Color(hex: 0x1D1A14)

    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width / 100, size.height / 80)
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            let pen = StrokeStyle(lineWidth: 2.4 * s, lineCap: .round, lineJoin: .round)
            func line(_ pts: [(CGFloat, CGFloat)]) {
                var p = Path()
                p.move(to: pt(pts[0].0, pts[0].1))
                for q in pts.dropFirst() { p.addLine(to: pt(q.0, q.1)) }
                ctx.stroke(p, with: .color(penColor), style: pen)
            }
            func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: Color) {
                ctx.fill(Path(ellipseIn: CGRect(x: (x - r) * s, y: (y - r) * s, width: 2 * r * s, height: 2 * r * s)), with: .color(c))
            }

            let resting = pose == .rest
            // Body: a highlighter blob.
            let bodyRect = resting
                ? CGRect(x: 12 * s, y: 50 * s, width: 76 * s, height: 18 * s)
                : CGRect(x: 15 * s, y: 12 * s, width: 70 * s, height: 30 * s)
            var blob = HighlighterShape(seed: 7).path(in: bodyRect)
            if pose == .run { blob = blob.applying(CGAffineTransform(rotationAngle: -0.06)) }
            ctx.fill(blob, with: .color(Color(hex: 0xFFE25A)))

            // Eyes
            let eyeY: CGFloat = resting ? 58 : 26
            if pose == .happy || resting {
                for x in [43.0, 57.0] as [CGFloat] {
                    var arc = Path()
                    arc.addArc(center: pt(x, eyeY), radius: 3 * s, startAngle: .degrees(200), endAngle: .degrees(340), clockwise: resting)
                    ctx.stroke(arc, with: .color(inkColor), style: StrokeStyle(lineWidth: 1.8 * s, lineCap: .round))
                }
            } else {
                dot(44, eyeY, 2.3, inkColor)
                dot(56, eyeY, 2.3, inkColor)
            }

            if resting {
                line([(12, 62), (4, 66)])
                line([(88, 62), (96, 66)])
                let z = ctx.resolve(Text("z z").font(.custom("Noteworthy-Light", size: 12 * s)).foregroundStyle(penColor))
                ctx.draw(z, at: pt(84, 38))
                return
            }

            // Legs
            switch pose {
            case .run:
                line([(40, 42), (32, 58), (24, 62)])
                line([(58, 42), (64, 56), (74, 54)])
                line([(4, 26), (12, 26)]); line([(2, 32), (10, 32)])
            default:
                line([(40, 42), (38, 68), (32, 68)])
                line([(58, 42), (60, 68), (67, 68)])
            }

            // Left arm
            switch pose {
            case .happy, .circle:
                line([(16, 30), (6, 22)]); dot(6, 22, 1.8, penColor)
            case .card:
                line([(18, 34), (30, 44)])
            default:
                line([(16, 30), (9, 46)]); dot(9, 46, 1.8, penColor)
            }

            // Right arm and props
            switch pose {
            case .hello:
                line([(84, 28), (92, 14)]); dot(92, 14, 2, penColor)
                line([(90, 4), (91, 8)]); line([(96, 5), (95, 9)]); line([(100, 9), (97, 11)])
            case .point, .calendar:
                line([(84, 28), (99, 22)]); dot(99, 22, 2, penColor)
                if pose == .point {
                    line([(92, 12), (93, 16)]); line([(98, 12), (96, 16)])
                }
            case .run:
                line([(84, 26), (94, 20)]); dot(94, 20, 1.8, penColor)
            case .hmm:
                line([(84, 28), (88, 20), (82, 12)]); dot(82, 12, 1.8, penColor)
                let q = ctx.resolve(Text("?").font(.custom("Noteworthy-Light", size: 16 * s)).foregroundStyle(penColor))
                ctx.draw(q, at: pt(92, 4))
            case .happy:
                line([(84, 30), (94, 22)]); dot(94, 22, 1.8, penColor)
                line([(48, 2), (49, 7)]); line([(56, 2), (54, 7)]); line([(40, 4), (43, 8)])
            case .card:
                line([(82, 34), (70, 44)])
                let card = Path(roundedRect: CGRect(x: 32 * s, y: 38 * s, width: 36 * s, height: 22 * s), cornerRadius: 2 * s)
                ctx.fill(card, with: .color(.white))
                ctx.stroke(card, with: .color(penColor), style: StrokeStyle(lineWidth: 2 * s))
                let moon = ctx.resolve(Text(Image(systemName: "moon")).font(.system(size: 10 * s)).foregroundStyle(penColor))
                ctx.draw(moon, at: pt(50, 49))
            case .circle:
                line([(84, 30), (96, 40)]); dot(96, 40, 1.8, penColor)
            case .rest:
                break
            }
        }
    }
}

#Preview {
    VStack {
        ForEach(MarkView.Pose.allCases, id: \.self) { p in MarkView(pose: p, size: 90) }
    }
}
