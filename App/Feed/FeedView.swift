import SwiftUI

enum FeedItem: Identifiable, Hashable {
    case idea(Idea)
    case recall(Review)
    var id: String {
        switch self {
        case .idea(let i): "i-\(i.id)"
        case .recall(let r): "r-\(r.id)"
        }
    }
    var idea: Idea? { if case .idea(let i) = self { i } else { nil } }
}

/// The vertical feed. Up/down = next/previous idea, right = go deeper into the book,
/// left = choose the format, tap = pause.
struct FeedView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss

    let ideas: [Idea]
    var startIndex = 0
    /// Opened from the library as a full-screen player (shows a close button, no tab bar).
    var standalone = false

    enum Stage { case playing, tryIt, complete }

    @State private var items: [FeedItem] = []
    @State private var index = 0
    @State private var drag: CGSize = .zero
    @State private var axis: Axis? = nil
    @State private var deeper: Book? = nil
    @State private var feedItemsBeforeDeeper: [FeedItem] = []
    @State private var feedIndexBeforeDeeper = 0

    @State private var progress: Double = 0
    @State private var audioTime: Double = 0
    @State private var paused = false
    @State private var stage: Stage = .playing
    @State private var showFormat = false
    @State private var saveIdea: Idea? = nil
    @State private var actionAccepted = true
    @State private var pageTick = 0
    @State private var toast: String? = nil

    private let demoSeconds: Double = 10

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let w = geo.size.width
            ZStack {
                Brand.videoDark

                // Deeper preview entering from the left while dragging right.
                if axis == .horizontal, drag.width > 0, let next = deeperPreview {
                    page(for: .idea(next), absolute: index, isCurrent: false)
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .offset(x: -w + drag.width)
                }

                ForEach([index - 1, index, index + 1], id: \.self) { k in
                    let isCurrent = k == index
                    page(for: item(k), absolute: k, isCurrent: isCurrent)
                        .clipShape(RoundedRectangle(cornerRadius: cornerFor(k), style: .continuous))
                        .scaleEffect(isCurrent ? currentScale(w: w) : 1)
                        .offset(x: isCurrent ? currentOffsetX : 0,
                                y: CGFloat(k - index) * h + (axis == .vertical ? drag.height : 0))
                }
            }
            .contentShape(Rectangle())
            .gesture(dragGesture(w: w, h: h))
        }
        .ignoresSafeArea()
        .overlay(alignment: .top) { topOverlay }
        .overlay(alignment: .bottom) {
            if let toast {
                Text(toast)
                    .font(Fonts.label(14, .medium))
                    .foregroundStyle(Brand.ink)
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .glassEffect(.regular, in: Capsule())
                    .padding(.bottom, standalone ? 50 : 110)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showFormat) {
            FormatSheet().presentationDetents([.height(380)]).presentationCornerRadius(Metrics.sheetRadius)
        }
        .sheet(item: $saveIdea) { idea in
            SaveSheet(idea: idea).presentationDetents([.height(360)]).presentationCornerRadius(Metrics.sheetRadius)
        }
        .onAppear {
            if items.isEmpty {
                items = buildItems()
                index = startIndex
            }
        }
        .onDisappear { Narrator.shared.stop() }
        .task(id: playKey) { await play() }
        .onChange(of: pageIsDark, initial: true) { _, dark in app.feedDark = dark }
        .onChange(of: app.format) {
            // A new format restarts the same idea instead of jumping to the end.
            progress = 0
            audioTime = 0
            paused = false
            withAnimation(.spring(duration: 0.4)) { stage = .playing }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: pageTick)
        .statusBarHidden(app.format == .watch)
    }

    // MARK: - Items

    private func buildItems() -> [FeedItem] {
        var out = ideas.map { FeedItem.idea($0) }
        if !standalone, let r = app.pendingReviews.first(where: { $0.day == 1 }) ?? app.pendingReviews.first, out.count > 3 {
            out.insert(.recall(r), at: 3)
        }
        return out
    }

    private func item(_ k: Int) -> FeedItem {
        guard !items.isEmpty else { return .idea(ideas.first ?? Library.ideas[0]) }
        let n = items.count
        return items[((k % n) + n) % n]
    }

    private var currentIdea: Idea? { item(index).idea }

    private var pageIsDark: Bool {
        guard stage == .playing, app.format == .watch, let idea = currentIdea else { return false }
        return VideoPage.isDark(idea, progress: progress)
    }

    private var deeperPreview: Idea? {
        guard let idea = currentIdea else { return nil }
        let list = idea.book.ideas
        guard let i = list.firstIndex(of: idea) else { return nil }
        return list[(i + 1) % list.count]
    }

    private var playKey: String { "\(index)-\(deeper?.id ?? "")-\(stage)-\(paused)-\(app.format.rawValue)-\(items.count)" }

    // MARK: - Playback

    private func play() async {
        let narrator = Narrator.shared
        guard stage == .playing, !paused, let idea = currentIdea, app.format != .read else {
            narrator.pause()
            return
        }
        if narrator.load(idea.id) {
            // Real narration: progress follows the audio.
            narrator.play(from: progress, rate: app.speed)
            while true {
                try? await Task.sleep(for: .milliseconds(40))
                if Task.isCancelled { narrator.pause(); return }
                if showFormat || saveIdea != nil { // hold while a sheet is open
                    if narrator.isPlaying { narrator.pause() }
                    continue
                }
                if !narrator.isPlaying {
                    if progress > 0.97 || narrator.time == 0 && progress > 0.5 { break }
                    narrator.play(from: progress, rate: app.speed)
                }
                let d = max(narrator.duration, 0.1)
                progress = min(1, narrator.time / d)
                audioTime = narrator.time
            }
            progress = 1
            narrator.pause()
        } else {
            while progress < 1 {
                try? await Task.sleep(for: .milliseconds(40))
                if Task.isCancelled { return }
                if showFormat || saveIdea != nil { continue } // hold while a sheet is open
                progress = min(1, progress + 0.04 / demoSeconds * app.speed)
            }
        }
        if let idea = currentIdea {
            app.finishWatching(idea)
            withAnimation(.spring(duration: 0.5)) { stage = .tryIt }
        }
    }

    private func go(_ delta: Int) {
        withAnimation(.spring(duration: 0.42, bounce: 0.08)) {
            index += delta
            drag = .zero
        }
        axis = nil
        progress = 0
        audioTime = 0
        paused = false
        stage = .playing
        actionAccepted = true
        pageTick += 1
    }

    // MARK: - Gestures

    private func dragGesture(w: CGFloat, h: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { v in
                guard stage == .playing || item(index).idea == nil else { return }
                if axis == nil {
                    let dx = abs(v.translation.width), dy = abs(v.translation.height)
                    // Horizontal only when clearly flatter than ~25°, and not from the screen edge.
                    if dx > dy * 2.1 && v.startLocation.x > 20 && v.startLocation.x < w - 20 {
                        axis = .horizontal
                    } else if dy > dx {
                        axis = .vertical
                    } else { return }
                }
                drag = v.translation
            }
            .onEnded { v in
                defer { if axis != nil && drag == .zero { axis = nil } }
                switch axis {
                case .vertical:
                    let t = v.translation.height, p = v.predictedEndTranslation.height
                    if t < -h * 0.18 || p < -h * 0.45 { go(1) }
                    else if t > h * 0.18 || p > h * 0.45 { go(-1) }
                    else { settle() }
                case .horizontal:
                    let t = v.translation.width
                    if t > w * 0.28 || v.predictedEndTranslation.width > w * 0.6 {
                        goDeeper(w: w)
                    } else if t < -70 {
                        settle()
                        showFormat = true
                    } else { settle() }
                default: settle()
                }
            }
            .simultaneously(with: TapGesture().onEnded {
                guard axis == nil, currentIdea != nil, stage == .playing, app.format != .read else { return }
                withAnimation(.spring(duration: 0.25)) { paused.toggle() }
            })
    }

    private func settle() {
        withAnimation(.spring(duration: 0.35)) { drag = .zero }
        axis = nil
    }

    private var currentOffsetX: CGFloat {
        guard axis == .horizontal else { return 0 }
        return drag.width > 0 ? drag.width : drag.width * 0.25
    }

    private func currentScale(w: CGFloat) -> CGFloat {
        guard axis == .horizontal, drag.width > 0 else { return 1 }
        return 1 - min(0.1, drag.width / w * 0.2)
    }

    private func cornerFor(_ k: Int) -> CGFloat {
        if axis == .horizontal && drag.width > 0 && k == index { return 28 }
        if axis == .vertical && drag.height != 0 { return 28 }
        return 0
    }

    private func goDeeper(w: CGFloat) {
        guard let idea = currentIdea, let next = deeperPreview else { settle(); return }
        withAnimation(.spring(duration: 0.3)) { drag.width = w }
        Task {
            try? await Task.sleep(for: .milliseconds(280))
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) {
                if deeper == nil {
                    feedItemsBeforeDeeper = items
                    feedIndexBeforeDeeper = index
                }
                deeper = idea.book
                items = idea.book.ideas.map { .idea($0) }
                index = idea.book.ideas.firstIndex(of: next) ?? 0
                drag = .zero
                axis = nil
                progress = 0
                audioTime = 0
                stage = .playing
                paused = false
            }
            pageTick += 1
        }
    }

    private func leaveDeeper() {
        withAnimation(.spring(duration: 0.4)) {
            items = feedItemsBeforeDeeper
            index = feedIndexBeforeDeeper + 1
            deeper = nil
            progress = 0
            audioTime = 0
            stage = .playing
        }
        pageTick += 1
    }

    // MARK: - Pages

    @ViewBuilder
    private func page(for item: FeedItem, absolute k: Int, isCurrent: Bool) -> some View {
        switch item {
        case .idea(let idea):
            if isCurrent && stage == .tryIt {
                TryItTodayPage(idea: idea, bottomInset: standalone ? 30 : 100) { accepted in
                    actionAccepted = accepted
                    if accepted {
                        app.todayAction = idea.action
                        app.todayActionBook = idea.book.title
                    }
                    withAnimation(.spring(duration: 0.45)) { stage = .complete }
                }
                .transition(.opacity)
            } else if isCurrent && stage == .complete {
                IdeaCompletePage(idea: idea, accepted: actionAccepted, bottomInset: standalone ? 30 : 100) {
                    if !app.subscribed && app.ideasWatched >= 3 && !standalone {
                        app.showOffer = true
                    }
                    go(1)
                }
                .transition(.opacity)
            } else {
                switch app.format {
                case .watch:
                    VideoPage(idea: idea,
                              progress: isCurrent ? progress : (k < index ? 1 : 0),
                              time: isCurrent ? audioTime : 0,
                              paused: isCurrent && paused,
                              bottomInset: standalone ? 40 : 100,
                              saved: app.saved.contains(idea.id),
                              onSave: { saveIdea = idea },
                              onReport: { flash("Thanks. A reviewer will check it.") },
                              inDeeper: deeper != nil,
                              onFormat: { showFormat = true })
                case .listen:
                    ListenPage(idea: idea, progress: isCurrent ? progress : 0, time: isCurrent ? audioTime : 0, paused: isCurrent && paused,
                               bottomInset: standalone ? 40 : 100,
                               togglePause: { withAnimation(.spring(duration: 0.25)) { paused.toggle() } },
                               onFormat: { showFormat = true })
                case .read:
                    ReadPage(idea: idea, bottomInset: standalone ? 40 : 100,
                             done: {
                                 app.finishWatching(idea)
                                 withAnimation(.spring(duration: 0.5)) { stage = .tryIt }
                             },
                             onFormat: { showFormat = true })
                }
            }
        case .recall(let review):
            RecallQuestionView(review: review, showClose: false, bottomInset: standalone ? 40 : 110) { correct in
                app.completeReview(review, correct: correct)
                go(1)
            }
            .paperBackground()
        }
    }

    // MARK: - Top overlay (close button / deeper header)

    @ViewBuilder
    private var topOverlay: some View {
        VStack(alignment: .leading, spacing: 10) {
            topButtons
            if let book = deeper, let idea = currentIdea, stage == .playing {
                let list = book.ideas
                let pos = (list.firstIndex(of: idea) ?? 0) + 1
                let fg: Color = (idea.scene.isDark && app.format == .watch) ? .white : Brand.videoInk
                VStack(alignment: .leading, spacing: 10) {
                    SmallCaps(text: "\(book.title) · \(pos) of \(list.count)", color: fg, size: 12)
                    HStack(spacing: 5) {
                        ForEach(0..<list.count, id: \.self) { i in
                            Capsule().fill(i < pos ? Brand.highlighter : fg.opacity(0.25)).frame(height: 4)
                        }
                    }
                }
                .padding(.horizontal, Metrics.margin)
                .transition(.opacity)
            }
        }
    }

    private var topButtons: some View {
        HStack {
            if deeper != nil {
                Button(action: leaveDeeper) {
                    Label("Feed", systemImage: "chevron.left")
                        .font(Fonts.label(13, .semibold))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .glassEffect(.regular, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            Spacer()
            if standalone {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .semibold))
                        .frame(width: 40, height: 40)
                        .glassEffect(.regular, in: Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 2)
        .opacity(stage == .playing ? 1 : 0)
    }

    private func flash(_ text: String) {
        withAnimation(.spring) { toast = text }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.spring) { toast = nil }
        }
    }
}

// MARK: - Format button (always visible way to switch Watch / Listen / Read)

struct FormatButton: View {
    let format: IdeaFormat
    let color: Color
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: format.symbol).font(.system(size: 12, weight: .semibold))
                Text(format.title.uppercased()).font(Fonts.label(11, .semibold)).tracking(1.4)
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(color)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .overlay(Capsule().stroke(color.opacity(0.45), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Format: \(format.title). Change")
    }
}

// MARK: - Format dots

struct FormatDots: View {
    let format: IdeaFormat
    var color: Color
    var body: some View {
        HStack(spacing: 5) {
            ForEach(IdeaFormat.allCases) { f in
                Circle()
                    .fill(f == format ? color : .clear)
                    .overlay(Circle().stroke(color, lineWidth: 1.2))
                    .frame(width: 7, height: 7)
            }
        }
    }
}
