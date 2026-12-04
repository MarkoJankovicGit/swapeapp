import SwiftUI

// MARK: - Highlighter

/// A hand-drawn yellow marker stroke with slightly uneven edges.
nonisolated struct HighlighterShape: Shape {
    var seed: Int = 1

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let h = rect.height
        let w = rect.width
        func j(_ i: Int) -> CGFloat { // deterministic jitter
            let v = sin(Double(seed * 31 + i * 17)) * 43758.5453
            return CGFloat(v - floor(v)) - 0.5
        }
        let top = rect.minY + h * 0.12
        let bottom = rect.maxY - h * 0.06
        p.move(to: CGPoint(x: rect.minX + 2, y: top + j(1) * 4))
        let steps = 6
        for i in 1...steps {
            let x = rect.minX + w * CGFloat(i) / CGFloat(steps)
            p.addLine(to: CGPoint(x: x, y: top + j(i + 2) * 5))
        }
        p.addQuadCurve(to: CGPoint(x: rect.maxX - 1, y: bottom + j(20) * 3),
                       control: CGPoint(x: rect.maxX + 5, y: rect.midY))
        for i in stride(from: steps - 1, through: 0, by: -1) {
            let x = rect.minX + w * CGFloat(i) / CGFloat(steps)
            p.addLine(to: CGPoint(x: x, y: bottom + j(i + 9) * 5))
        }
        p.addQuadCurve(to: CGPoint(x: rect.minX + 2, y: top + j(1) * 4),
                       control: CGPoint(x: rect.minX - 5, y: rect.midY + 2))
        p.closeSubpath()
        return p
    }
}

extension View {
    /// Puts a marker stroke behind the view. `progress` animates the stroke from left to right.
    func highlighted(_ on: Bool = true, progress: CGFloat = 1, seed: Int = 1) -> some View {
        background(alignment: .leading) {
            if on {
                GeometryReader { geo in
                    HighlighterShape(seed: seed)
                        .fill(Brand.highlighter)
                        .frame(width: (geo.size.width + 12) * progress, height: geo.size.height * 0.78)
                        .offset(x: -6, y: geo.size.height * 0.2)
                }
            }
        }
    }
}

/// A headline where one phrase sits on the marker.
struct MarkedText: View {
    let before: String
    let marked: String
    var after: String = ""
    var size: CGFloat = 34
    var weight: Font.Weight = .regular
    var color: Color = Brand.ink
    var markedColor: Color = Brand.videoInk
    var animate = false
    /// When set, the marker follows this value instead of animating on its own.
    var markProgress: CGFloat? = nil

    @State private var progress: CGFloat = 0

    var body: some View {
        // Wrap word by word so the marked phrase can break across lines.
        FlowText(words: tokens, size: size, weight: weight)
            .onAppear {
                if animate {
                    progress = 0
                    withAnimation(.easeOut(duration: 0.55).delay(0.25)) { progress = 1 }
                } else {
                    progress = 1
                }
            }
            .environment(\.markProgress, markProgress ?? progress)
    }

    private var tokens: [FlowText.Word] {
        func split(_ s: String, marked: Bool) -> [FlowText.Word] {
            s.split(separator: " ").map { .init(text: String($0), marked: marked, color: marked ? markedColor : color, base: color) }
        }
        return split(before, marked: false) + split(marked, marked: true) + split(after, marked: false)
    }
}

private struct MarkProgressKey: EnvironmentKey { static let defaultValue: CGFloat = 1 }
extension EnvironmentValues {
    var markProgress: CGFloat {
        get { self[MarkProgressKey.self] }
        set { self[MarkProgressKey.self] = newValue }
    }
}

/// Simple word-wrapping layout used for headlines with a marked phrase.
struct FlowText: View {
    struct Word: Identifiable {
        let id = UUID()
        let text: String
        let marked: Bool
        let color: Color
        var base: Color = .primary
    }
    let words: [Word]
    var size: CGFloat
    var weight: Font.Weight
    @Environment(\.markProgress) private var progress

    var body: some View {
        WrapLayout(spacing: size * 0.24, lineSpacing: size * 0.02) {
            ForEach(Array(words.enumerated()), id: \.element.id) { index, w in
                Text(w.text)
                    .font(Fonts.serif(size, weight))
                    .foregroundStyle(w.marked && progress < 0.5 ? w.base : w.color)
                    .padding(.horizontal, w.marked ? 2 : 0)
                    .highlighted(w.marked, progress: progress, seed: index + 3)
            }
        }
    }
}

nonisolated struct WrapLayout: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0, widest: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                y += lineHeight + lineSpacing
                x = 0
                lineHeight = 0
            }
            x += size.width + spacing
            widest = max(widest, x - spacing)
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: proposal.width ?? widest, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, lineHeight: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                y += lineHeight + lineSpacing
                x = bounds.minX
                lineHeight = 0
            }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

// MARK: - Type helpers

struct SmallCaps: View {
    let text: String
    var color: Color = Brand.ink
    var size: CGFloat = 12
    var body: some View {
        Text(text.uppercased())
            .font(Fonts.label(size, .semibold))
            .tracking(size * 0.22)
            .foregroundStyle(color)
    }
}

struct PenNote: View {
    let text: String
    var size: CGFloat = 20
    var color: Color = Brand.pen
    var rotation: Double = -4
    var body: some View {
        Text(text)
            .font(Fonts.pen(size))
            .foregroundStyle(color)
            .rotationEffect(.degrees(rotation))
    }
}

// MARK: - Buttons

struct InkButtonStyle: ButtonStyle {
    var inverted = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Fonts.label(15, .semibold))
            .tracking(3)
            .textCase(.uppercase)
            .foregroundStyle(inverted ? Brand.videoInk : Brand.inkOnInk)
            .frame(maxWidth: .infinity)
            .frame(height: Metrics.buttonHeight)
            .background(inverted ? Brand.videoWhite : Brand.ink,
                        in: RoundedRectangle(cornerRadius: Metrics.buttonRadius, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Fonts.label(15, .semibold))
            .tracking(3)
            .textCase(.uppercase)
            .foregroundStyle(Brand.ink)
            .frame(maxWidth: .infinity)
            .frame(height: Metrics.buttonHeight)
            .overlay(RoundedRectangle(cornerRadius: Metrics.buttonRadius, style: .continuous)
                .stroke(Brand.ink, lineWidth: 1.2))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct TextLinkStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Fonts.serif(18))
            .foregroundStyle(Brand.ink)
            .underline()
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

// MARK: - Small components

struct Rule: View {
    var body: some View { Rectangle().fill(Brand.rule).frame(height: 1) }
}

struct HumanCheckedTag: View {
    var color: Color = Brand.videoWhite
    var body: some View {
        Text("HUMAN-CHECKED")
            .font(Fonts.label(9.5, .bold))
            .tracking(1.6)
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .overlay(Capsule().stroke(color, lineWidth: 1))
    }
}

struct KeptStamp: View {
    var size: CGFloat = 12
    var body: some View {
        Text("KEPT")
            .font(Fonts.label(size, .bold))
            .tracking(size * 0.3)
            .foregroundStyle(Brand.ink)
            .padding(.horizontal, size * 0.8)
            .padding(.vertical, size * 0.35)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Brand.ink, lineWidth: 1.3))
    }
}

struct TopicBand: View {
    let color: Color
    var height: CGFloat = 26
    var body: some View {
        RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 5, height: height)
    }
}

/// A book shown as a typographic card. Never with cover art.
struct BookCard: View {
    let book: Book
    var large = false
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            RoundedRectangle(cornerRadius: 3).fill(book.topic.color).frame(width: large ? 7 : 5)
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(Fonts.serif(large ? 34 : 20, .medium))
                    .foregroundStyle(Brand.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(book.author)
                    .font(large ? Fonts.serif(20) : Fonts.serif(15))
                    .foregroundStyle(large ? Brand.ink : Brand.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(large ? 22 : 16)
        .background(Brand.surface, in: RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
    }
}

struct BackButton: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(Brand.ink)
                .frame(width: 44, height: 44, alignment: .leading)
        }
    }
}

struct ProfileButton: View {
    @Environment(AppState.self) private var app
    var body: some View {
        Button { app.showProfile = true } label: {
            Image(systemName: "person")
                .font(.system(size: 21, weight: .light))
                .foregroundStyle(Brand.ink)
                .frame(width: 44, height: 44)
        }
    }
}

/// Row with hairline below, used for lists of choices.
struct ChoiceRow: View {
    let title: String
    var selected = false
    var band: Color? = nil
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                if let band { TopicBand(color: band) }
                Text(title)
                    .font(Fonts.serif(21))
                    .foregroundStyle(Brand.ink)
                    .padding(.horizontal, selected && band == nil ? 8 : 0)
                    .highlighted(selected && band == nil)
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(Brand.ink)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.vertical, 15)
            .contentShape(Rectangle())
            Rule()
        }
    }
}

extension View {
    func paperBackground() -> some View {
        background(Brand.paper.ignoresSafeArea())
    }
}
