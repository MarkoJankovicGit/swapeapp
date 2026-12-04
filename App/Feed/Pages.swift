import SwiftUI

// MARK: - Video

struct VideoPage: View {
    @Environment(AppState.self) private var app
    let idea: Idea
    let progress: Double
    var time: Double = 0
    let paused: Bool
    let bottomInset: CGFloat
    let saved: Bool
    let onSave: () -> Void
    let onReport: () -> Void
    var inDeeper = false
    var onFormat: () -> Void = {}

    /// The second half of each video shows the idea's illustration.
    static func showsIllustration(_ idea: Idea, progress: Double) -> Bool {
        progress > 0.5 && Texts.illustration(idea.id) != nil
    }
    static func isDark(_ idea: Idea, progress: Double) -> Bool {
        showsIllustration(idea, progress: progress) ? false : idea.scene.isDark
    }

    private var illo: Bool { Self.showsIllustration(idea, progress: progress) }
    private var dark: Bool { Self.isDark(idea, progress: progress) }
    private var fg: Color { dark ? Brand.videoWhite : Brand.videoInk }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            ZStack {
                SceneView(scene: idea.scene, progress: min(1, progress * 2))
                    .opacity(illo ? 0 : 1)
                if let image = Texts.illustration(idea.id) {
                    IllustrationScene(image: image, progress: progress)
                        .opacity(illo ? 1 : 0)
                }
            }
            .animation(.easeInOut(duration: 0.7), value: illo)

            // Top: topic and format
            VStack {
                HStack {
                    SmallCaps(text: idea.topic.name, color: fg, size: 12)
                    Spacer()
                    FormatButton(format: .watch, color: fg, action: onFormat)
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 66)
                .opacity(inDeeper ? 0 : 1)
                Spacer()
            }

            // Bottom: live captions, source, tag, side icons
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 14) {
                    if app.captions {
                        if let timing = Texts.timing(idea.id) {
                            LiveCaption(timing: timing, time: time, marked: idea.lineMarked, color: fg, size: 32)
                                .frame(minHeight: 120, alignment: .bottomLeading)
                        } else {
                            MarkedText(before: idea.caption.0, marked: idea.caption.1, after: idea.caption.2,
                                       size: 40, weight: .medium, color: fg, markedColor: Brand.videoInk,
                                       markProgress: CGFloat(min(1, max(0, (progress - 0.15) * 4))))
                        }
                    }
                    Text("\(idea.title)  ·  \(idea.book.title)")
                        .font(Fonts.serif(15))
                        .foregroundStyle(fg.opacity(0.85))
                        .lineLimit(1)
                    HumanCheckedTag(color: fg)
                }
                Spacer(minLength: 0)
                VStack(spacing: 26) {
                    Button(action: onSave) {
                        Image(systemName: saved ? "bookmark.fill" : "bookmark").foregroundStyle(saved ? Brand.highlighter : fg)
                    }
                    ShareLink(item: "\(idea.title) — from \(idea.book.title). Learn it in 60 seconds on Swap.") {
                        Image(systemName: "square.and.arrow.up").foregroundStyle(fg)
                    }
                    Menu {
                        Button("Report a mistake", systemImage: "exclamationmark.bubble", action: onReport)
                        Button("Not interested", systemImage: "hand.thumbsdown") {}
                        Button("About this idea", systemImage: "info.circle") {}
                    } label: {
                        Image(systemName: "ellipsis").foregroundStyle(fg).frame(height: 24)
                    }
                }
                .font(.system(size: 22, weight: .light))
                .buttonStyle(.plain)
                .padding(.bottom, 6)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, bottomInset + 26)

            // Progress hairline
            GeometryReader { g in
                Capsule().fill(fg.opacity(0.9)).frame(width: g.size.width * progress, height: 2.5)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .frame(height: 3)
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, bottomInset + 6)

            if paused {
                Image(systemName: "pause.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(.white)
                    .frame(width: 76, height: 76)
                    .glassEffect(.regular, in: Circle())
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(.scale.combined(with: .opacity))
            }
        }
    }
}

/// Paper frame with the idea's illustration and a slow push-in.
struct IllustrationScene: View {
    let image: UIImage
    let progress: Double
    var body: some View {
        ZStack {
            Brand.videoPaper
            GridPattern(color: Brand.videoInk.opacity(0.05))
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .padding(.horizontal, 36)
                .scaleEffect(1 + 0.08 * max(0, (progress - 0.5) * 2))
                .offset(y: -90)
        }
    }
}

/// Karaoke-style caption: the chunk being spoken, word by word, with the key phrase on the marker.
struct LiveCaption: View {
    let timing: Timing
    let time: Double
    let marked: String
    var color: Color
    var size: CGFloat = 32

    var body: some View {
        let current = timing.wordIndex(at: time)
        let chunks = timing.chunks(max: 6)
        let chunk = chunks.first { $0.contains(max(0, current)) } ?? chunks.first ?? 0..<0
        let markedWords = Set(marked.lowercased().split(separator: " ").map { clean(String($0)) })
        WrapLayout(spacing: size * 0.24, lineSpacing: 0) {
            ForEach(Array(chunk), id: \.self) { i in
                let w = timing.words[i].text
                let spoken = i <= current
                let isMarked = spoken && markedWords.contains(clean(w))
                Text(w)
                    .font(Fonts.serif(size, .medium))
                    .foregroundStyle(isMarked ? Brand.videoInk : color.opacity(spoken ? 1 : 0.35))
                    .padding(.horizontal, isMarked ? 2 : 0)
                    .highlighted(isMarked, seed: i)
            }
        }
        .animation(.easeOut(duration: 0.12), value: current)
        .id(chunk.lowerBound)
        .transition(.opacity)
    }

    private func clean(_ s: String) -> String {
        s.lowercased().trimmingCharacters(in: .punctuationCharacters)
    }
}

// MARK: - Listen

struct ListenPage: View {
    @Environment(AppState.self) private var app
    let idea: Idea
    let progress: Double
    var time: Double = 0
    let paused: Bool
    let bottomInset: CGFloat
    let togglePause: () -> Void
    var onFormat: () -> Void = {}

    var body: some View {
        let timing = Texts.timing(idea.id)
        let duration = timing?.duration ?? Double(idea.seconds)
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                SmallCaps(text: idea.topic.name, size: 12)
                Spacer()
                FormatButton(format: .listen, color: Brand.ink, action: onFormat)
            }
            .padding(.top, 66)

            Text(idea.title)
                .font(Fonts.serifItalic(17))
                .foregroundStyle(Brand.secondary)
                .padding(.top, 22)

            Spacer(minLength: 16)
            if let timing {
                ListenText(timing: timing, time: time, marked: idea.lineMarked)
            }
            Spacer(minLength: 16)

            // Scrubber
            VStack(spacing: 8) {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Brand.rule).frame(height: 4)
                        Capsule().fill(Brand.ink).frame(width: g.size.width * progress, height: 4)
                    }
                }
                .frame(height: 4)
                HStack {
                    Text(clock(duration * progress))
                    Spacer()
                    Text("-" + clock(duration * (1 - progress)))
                }
                .font(Fonts.label(13, .regular).monospacedDigit())
                .foregroundStyle(Brand.secondary)
            }
            HStack {
                Image(systemName: "gobackward.15").font(.system(size: 26, weight: .light))
                Spacer()
                Button(action: togglePause) {
                    Image(systemName: paused ? "play.fill" : "pause.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(Brand.inkOnInk)
                        .frame(width: 74, height: 74)
                        .background(Brand.ink, in: Circle())
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)
                Spacer()
                Button {
                    app.speed = app.speed >= 1.5 ? 1 : app.speed + 0.25
                } label: {
                    Text(String(format: "%gx", app.speed)).font(Fonts.label(19, .medium))
                }
                .buttonStyle(.plain)
            }
            .foregroundStyle(Brand.ink)
            .padding(.top, 24)
            .padding(.horizontal, 6)

            Text("from \(idea.book.title) · \(idea.book.author)")
                .font(Fonts.serif(16))
                .foregroundStyle(Brand.ink)
                .frame(maxWidth: .infinity)
                .padding(.top, 22)
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.bottom, bottomInset + 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Brand.paper)
    }

    private func clock(_ s: Double) -> String {
        let t = Int(s.rounded())
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}

/// The current sentence large, the next one quietly below.
struct ListenText: View {
    let timing: Timing
    let time: Double
    let marked: String

    var body: some View {
        let current = max(0, timing.wordIndex(at: time))
        let sentences = timing.sentences()
        let si = sentences.firstIndex { $0.contains(current) } ?? 0
        let markedWords = Set(marked.lowercased().split(separator: " ").map { clean(String($0)) })
        VStack(alignment: .leading, spacing: 18) {
            WrapLayout(spacing: 8, lineSpacing: 2) {
                ForEach(Array(sentences[si]), id: \.self) { i in
                    let w = timing.words[i].text
                    let spoken = i <= current && time > 0
                    let isMarked = spoken && markedWords.contains(clean(w))
                    Text(w)
                        .font(Fonts.serif(34, .medium))
                        .foregroundStyle(isMarked ? Brand.videoInk : (spoken ? Brand.ink : Brand.ink.opacity(0.25)))
                        .padding(.horizontal, isMarked ? 2 : 0)
                        .highlighted(isMarked, seed: i)
                }
            }
            .id(si)
            .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
            if si + 1 < sentences.count {
                Text(sentences[si + 1].map { timing.words[$0].text }.joined(separator: " "))
                    .font(Fonts.serif(20))
                    .foregroundStyle(Brand.ink.opacity(0.3))
                    .lineLimit(3)
                    .id("next-\(si)")
            }
        }
        .animation(.spring(duration: 0.45), value: si)
        .animation(.easeOut(duration: 0.12), value: current)
    }

    private func clean(_ s: String) -> String {
        s.lowercased().trimmingCharacters(in: .punctuationCharacters)
    }
}

// MARK: - Read

struct ReadPage: View {
    let idea: Idea
    let bottomInset: CGFloat
    let done: () -> Void
    var onFormat: () -> Void = {}

    var body: some View {
        let blocks = Texts.all[idea.id]?.read ?? idea.read
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    SmallCaps(text: idea.topic.name, size: 12)
                    Spacer()
                    FormatButton(format: .read, color: Brand.ink, action: onFormat)
                }
                .padding(.top, 66)
                Text(idea.title)
                    .font(Fonts.serif(40, .medium))
                    .foregroundStyle(Brand.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(idea.book.title) · \(idea.book.author) · \(max(1, blocks.joined().split(separator: " ").count / 200)) min read")
                    .font(Fonts.serif(15))
                    .foregroundStyle(Brand.secondary)
                Rule()

                ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                    if block == "IMG:scene" {
                        SceneView(scene: idea.scene, progress: 1)
                            .frame(height: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .padding(.vertical, 6)
                    } else if block == "IMG:illo" {
                        if let image = Texts.illustration(idea.id) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .padding(22)
                                .frame(maxWidth: .infinity)
                                .background(Brand.videoPaper, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .padding(.vertical, 6)
                        }
                    } else if block.hasPrefix("MARK:") {
                        MarkedText(before: "", marked: String(block.dropFirst(5)), size: 23, weight: .medium)
                            .padding(.vertical, 6)
                    } else {
                        Text(block)
                            .font(Fonts.serif(19))
                            .foregroundStyle(Brand.ink)
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Rule().padding(.top, 8)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ideas retold in our own words.").font(Fonts.serifItalic(14)).foregroundStyle(Brand.secondary)
                        HumanCheckedTag(color: Brand.ink)
                    }
                    Spacer()
                    MarkView(pose: .point, size: 70).scaleEffect(x: -1)
                }
                Button("I read it", action: done).buttonStyle(InkButtonStyle()).padding(.top, 8)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, bottomInset + 30)
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Brand.paper)
    }
}

// MARK: - Try it today

struct TryItTodayPage: View {
    let idea: Idea
    let bottomInset: CGFloat
    let finish: (Bool) -> Void
    @State private var checked: Set<Int> = [0]

    var body: some View {
        let words = idea.action.split(separator: " ").map(String.init)
        VStack(alignment: .leading, spacing: 0) {
            SmallCaps(text: "Try it today", size: 12).padding(.top, 70)
            // Which idea this action belongs to, so it never reads like an instruction from the app itself.
            HStack(spacing: 10) {
                TopicBand(color: idea.topic.color, height: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("You just learned: \(idea.title)")
                        .font(Fonts.serifItalic(16))
                        .foregroundStyle(Brand.ink)
                    Text("from \(idea.book.title)")
                        .font(Fonts.serif(14))
                        .foregroundStyle(Brand.secondary)
                }
            }
            .padding(.top, 14)
            MarkedText(before: words.dropLast().joined(separator: " "), marked: words.last ?? "",
                       size: 36, weight: .medium, animate: true)
                .padding(.top, 22)
            Text("One small thing to do later today. Under 2 minutes.")
                .font(Fonts.serif(16))
                .foregroundStyle(Brand.secondary)
                .padding(.top, 10)

            VStack(spacing: 0) {
                ForEach(Array(idea.steps.enumerated()), id: \.offset) { i, step in
                    Button {
                        withAnimation(.spring(duration: 0.25)) {
                            if checked.contains(i) { checked.remove(i) } else { checked.insert(i) }
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: checked.contains(i) ? "checkmark.square.fill" : "square")
                                .font(.system(size: 24, weight: .light))
                                .contentTransition(.symbolEffect(.replace))
                            Text(step).font(Fonts.serif(20))
                            Spacer()
                        }
                        .foregroundStyle(Brand.ink)
                        .padding(.vertical, 14)
                    }
                    .buttonStyle(.plain)
                    Rule()
                }
            }
            .padding(.top, 34)
            .sensoryFeedback(.selection, trigger: checked)

            HStack(alignment: .bottom) {
                VStack(spacing: 0) {
                    PenNote(text: "just 2 minutes", size: 22)
                    Image(systemName: "arrow.turn.down.right").foregroundStyle(Brand.pen).offset(x: 30)
                }
                MarkView(pose: .point, size: 110)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 26)

            Spacer()
            Button("I'll do it") { finish(true) }.buttonStyle(InkButtonStyle())
            Button("Not today") { finish(false) }.buttonStyle(TextLinkStyle())
                .frame(maxWidth: .infinity).padding(.top, 14)
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.bottom, bottomInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Brand.paper)
        .environment(\.colorScheme, .light)
    }
}

// MARK: - Idea complete

struct IdeaCompletePage: View {
    let idea: Idea
    let accepted: Bool
    let bottomInset: CGFloat
    let next: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SmallCaps(text: "Idea complete", size: 12).padding(.top, 70)
            Text("Nice.")
                .font(Fonts.serif(72, .semibold))
                .foregroundStyle(Brand.ink)
                .padding(.horizontal, 2)
                .background(alignment: .bottom) {
                    HighlighterShape(seed: 9).fill(Brand.highlighter).frame(height: 20).offset(y: -6)
                }
                .padding(.top, 18)
            Text(accepted ? "You learned the idea\nand set an action." : "You learned the idea.\nIt comes back tomorrow.")
                .font(Fonts.serif(22))
                .foregroundStyle(Brand.ink)
                .padding(.top, 18)

            VStack(alignment: .leading, spacing: 16) {
                check("Watched", true)
                check("Picked an action", accepted)
                check("Recall on day 1", false)
            }
            .padding(.top, 30)

            Rule().padding(.vertical, 26)
            HStack {
                BookCard(book: idea.book)
                Image(systemName: "chevron.right").foregroundStyle(Brand.ink).padding(.leading, -36)
            }

            Spacer()
            Button("Continue", action: next).buttonStyle(InkButtonStyle())
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.bottom, bottomInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Brand.paper)
    }

    private func check(_ text: String, _ on: Bool) -> some View {
        HStack(spacing: 14) {
            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 26, weight: .light))
            Text(text).font(Fonts.serif(21))
        }
        .foregroundStyle(Brand.ink)
    }
}

// MARK: - Sheets

struct FormatSheet: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SmallCaps(text: "How do you want\nthis idea", size: 14)
                .lineSpacing(6)
                .padding(.top, 34)
                .padding(.bottom, 22)
            ForEach(IdeaFormat.allCases) { f in
                Button {
                    withAnimation(.spring(duration: 0.3)) { app.format = f }
                    Task { try? await Task.sleep(for: .milliseconds(250)); dismiss() }
                } label: {
                    HStack(spacing: 18) {
                        Image(systemName: f.symbol).font(.system(size: 24, weight: .light)).frame(width: 30)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(f.title).font(Fonts.serif(24, .medium))
                            Text(f.subtitle).font(Fonts.serif(16)).foregroundStyle(Brand.secondary)
                        }
                        Spacer()
                        if app.format == f { Image(systemName: "checkmark").font(.system(size: 20, weight: .medium)) }
                    }
                    .foregroundStyle(Brand.ink)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(app.format == f ? Brand.highlighterSoft : .clear,
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Brand.surface)
        .sensoryFeedback(.selection, trigger: app.format)
    }
}

struct SaveSheet: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    let idea: Idea
    @State private var series = false
    @State private var book = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SmallCaps(text: "Save to library", size: 14).padding(.top, 34).padding(.bottom, 20)
            row(symbol: "bookmark", title: "Save this idea", sub: nil, on: app.saved.contains(idea.id)) { app.toggleSave(idea) }
            row(symbol: "square.stack.3d.up", title: "Save the series", sub: "(\(idea.book.ideas.count) ideas)", on: series) { series.toggle() }
            row(symbol: "book", title: "Save the book", sub: idea.book.title, on: book) { book.toggle() }
            Spacer()
        }
        .padding(.horizontal, 18)
        .background(Brand.surface)
        .sensoryFeedback(.success, trigger: app.saved)
    }

    private func row(symbol: String, title: String, sub: String?, on: Bool, action: @escaping () -> Void) -> some View {
        Button { withAnimation(.spring(duration: 0.25)) { action() } } label: {
            HStack(spacing: 18) {
                Image(systemName: on ? symbol + ".fill" : symbol).font(.system(size: 22, weight: .light)).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Fonts.serif(21))
                    if let sub { Text(sub).font(Fonts.serif(17)).foregroundStyle(Brand.secondary) }
                }
                Spacer()
                if on { Image(systemName: "checkmark").font(.system(size: 20, weight: .medium)) }
            }
            .foregroundStyle(Brand.ink)
            .padding(.horizontal, 16).padding(.vertical, 14)
            .background(on ? Brand.highlighterSoft : .clear, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
