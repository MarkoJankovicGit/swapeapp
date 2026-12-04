import SwiftUI

/// One recall question. One tap answers; no submit button.
struct RecallQuestionView: View {
    let review: Review
    var showClose = true
    var bottomInset: CGFloat = 20
    var onClose: () -> Void = {}
    let onFinish: (Bool) -> Void

    @State private var picked: Int? = nil

    private var q: Question { review.idea.question }
    private var correct: Bool { picked == q.correct }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                SmallCaps(text: "Recall · Day \(review.day)", size: 12)
                Spacer()
                if showClose {
                    Button(action: onClose) {
                        Image(systemName: "xmark").font(.system(size: 18, weight: .light)).foregroundStyle(Brand.ink)
                    }
                }
            }
            .padding(.top, 66)

            MarkedText(before: q.prompt.0, marked: q.prompt.1, after: q.prompt.2, size: 38, weight: .medium)
                .padding(.top, 26)

            VStack(spacing: 6) {
                ForEach(Array(q.options.enumerated()), id: \.offset) { i, option in
                    answerRow(i, option)
                }
            }
            .padding(.top, 34)

            if let picked {
                HStack(alignment: .bottom) {
                    if picked == q.correct {
                        PenNote(text: review.day == 7 ? "kept it" : "good start", size: 24)
                        Image(systemName: "arrow.turn.down.right").foregroundStyle(Brand.pen)
                        MarkView(pose: .run, size: 110)
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                Image(systemName: "play.circle").font(.system(size: 26, weight: .light))
                                VStack(alignment: .leading, spacing: 2) {
                                    SmallCaps(text: "10-second recap", size: 11)
                                    Text(review.idea.title).font(Fonts.serif(18))
                                }
                            }
                            .foregroundStyle(Brand.ink)
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Brand.surface, in: RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous))
                            HStack {
                                PenNote(text: "back tomorrow", size: 22)
                                Spacer()
                                MarkView(pose: .hmm, size: 84)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 22)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            Spacer()
            Text("\(review.idea.book.title) · idea \(review.idea.order) of \(review.idea.book.ideas.count)")
                .font(Fonts.serifItalic(15))
                .foregroundStyle(Brand.secondary)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 14)
            Button("Continue") { onFinish(correct) }
                .buttonStyle(InkButtonStyle())
                .opacity(picked == nil ? 0.3 : 1)
                .disabled(picked == nil)
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.bottom, bottomInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sensoryFeedback(trigger: picked) { _, new in
            guard let new else { return nil }
            return new == q.correct ? .success : .error
        }
    }

    @ViewBuilder
    private func answerRow(_ i: Int, _ option: String) -> some View {
        let isPicked = picked == i
        let isRight = i == q.correct
        let reveal = picked != nil
        Button {
            guard picked == nil else { return }
            withAnimation(.spring(duration: 0.35)) { picked = i }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: reveal && isRight ? "checkmark.circle.fill" : (isPicked ? "xmark.circle" : "circle"))
                    .font(.system(size: 26, weight: .light))
                    .contentTransition(.symbolEffect(.replace))
                Text(option)
                    .font(Fonts.serif(21))
                    .multilineTextAlignment(.leading)
                    .underline(reveal && isPicked && !isRight, color: Brand.signal)
                Spacer()
            }
            .foregroundStyle(Brand.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(reveal && isRight ? Brand.highlighter.opacity(0.55) : .clear,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct KeptView: View {
    let idea: Idea
    let next: () -> Void
    @State private var appear = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SmallCaps(text: "Kept", size: 12).padding(.top, 66)
            Text("Kept.")
                .font(Fonts.serif(88, .semibold))
                .foregroundStyle(Brand.ink)
                .background(alignment: .bottom) {
                    HighlighterShape(seed: 11).fill(Brand.highlighter).frame(height: 22).offset(y: -8)
                        .scaleEffect(x: appear ? 1 : 0, anchor: .leading)
                }
                .padding(.top, 18)
            Text("You recalled the idea\nafter 7 days.")
                .font(Fonts.serif(23))
                .foregroundStyle(Brand.ink)
                .padding(.top, 18)
            BookCard(book: idea.book).padding(.top, 28)
            Spacer()
            MarkView(pose: .happy, size: 170)
                .frame(maxWidth: .infinity)
                .scaleEffect(appear ? 1 : 0.5)
                .opacity(appear ? 1 : 0)
            Spacer()
            Button("Next idea", action: next).buttonStyle(InkButtonStyle())
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .paperBackground()
        .onAppear { withAnimation(.spring(duration: 0.6, bounce: 0.35).delay(0.15)) { appear = true } }
        .sensoryFeedback(.success, trigger: appear)
    }
}

/// Runs today's reviews one after another, starting from a chosen one.
struct RecallFlow: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    let start: Review

    @State private var queue: [Review] = []
    @State private var current = 0
    @State private var keptIdea: Idea? = nil

    var body: some View {
        ZStack {
            Brand.paper.ignoresSafeArea()
            if let keptIdea {
                KeptView(idea: keptIdea) { advance() }
                    .transition(.opacity)
            } else if current < queue.count {
                RecallQuestionView(review: queue[current], onClose: { dismiss() }) { correct in
                    let r = queue[current]
                    app.completeReview(r, correct: correct)
                    if correct && r.day == 7 {
                        withAnimation(.spring(duration: 0.45)) { keptIdea = r.idea }
                    } else {
                        advance()
                    }
                }
                .id(queue[current].id)
                .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
            }
        }
        .onAppear {
            let pending = app.pendingReviews
            queue = [start] + pending.filter { $0 != start }
        }
    }

    private func advance() {
        withAnimation(.spring(duration: 0.45)) {
            keptIdea = nil
            if current + 1 < queue.count { current += 1 } else { dismiss() }
        }
    }
}
