import SwiftUI

struct OnboardingFlow: View {
    @Environment(AppState.self) private var app
    @State private var step = 0

    var body: some View {
        ZStack {
            switch step {
            case 0: WelcomeStep { go(1) }
            case 1: GoalStep(back: { go(0) }) { go(2) }
            case 2: TopicsStep(back: { go(1) }) { go(3) }
            case 3: ScrollTimeStep(back: { go(2) }) { go(4) }
            default: GestureStep { app.onboarded = true }
            }
        }
        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)))
    }

    private func go(_ s: Int) {
        withAnimation(.spring(duration: 0.45, bounce: 0.1)) { step = s }
    }
}

// MARK: - Shared chrome

private struct StepHeader: View {
    let index: Int
    let back: () -> Void
    var body: some View {
        ZStack {
            SmallCaps(text: "\(index) of 3", size: 12)
            HStack {
                Button(action: back) {
                    Image(systemName: "chevron.left").font(.system(size: 20)).foregroundStyle(Brand.ink)
                        .frame(width: 44, height: 44, alignment: .leading)
                }
                Spacer()
            }
        }
        .padding(.horizontal, Metrics.margin)
    }
}

// MARK: - Welcome

private struct WelcomeStep: View {
    let next: () -> Void
    @State private var appear = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 70)
            Text("Swap")
                .font(Fonts.serif(84, .semibold))
                .foregroundStyle(Brand.ink)
                .padding(.horizontal, 4)
                .background(alignment: .bottom) {
                    HighlighterShape(seed: 2).fill(Brand.highlighter)
                        .frame(height: 22).offset(y: -2)
                        .scaleEffect(x: appear ? 1 : 0, anchor: .leading)
                }
                .frame(maxWidth: .infinity)

            Spacer().frame(height: 56)
            Text("Same thumb.")
                .font(Fonts.serif(38, .medium))
                .foregroundStyle(Brand.ink)
            Text("Something sticks.")
                .font(Fonts.serif(38, .medium))
                .foregroundStyle(Brand.videoInk)
                .padding(.horizontal, 4)
                .highlighted(true, progress: appear ? 1 : 0, seed: 5)

            Spacer()
            HStack {
                Spacer()
                MarkView(pose: .hello, size: 150)
                    .opacity(appear ? 1 : 0)
                    .scaleEffect(appear ? 1 : 0.6)
                Spacer()
            }
            Spacer()

            Button("Start", action: next).buttonStyle(InkButtonStyle())
            Button("I have a code") {}.buttonStyle(TextLinkStyle())
                .frame(maxWidth: .infinity)
                .padding(.top, 18)
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.bottom, 12)
        .paperBackground()
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) { appear = true }
        }
    }
}

// MARK: - Goal

private struct GoalStep: View {
    @Environment(AppState.self) private var app
    let back: () -> Void
    let next: () -> Void
    private let goals = ["Focus", "Money sense", "Calm", "Confidence", "Better habits"]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StepHeader(index: 1, back: back)
            VStack(alignment: .leading, spacing: 0) {
                Text("What do you\nwant more of?")
                    .font(Fonts.serif(36))
                    .foregroundStyle(Brand.ink)
                    .padding(.top, 28)

                HStack {
                    Spacer()
                    PenNote(text: "pick one", size: 22)
                    Image(systemName: "arrow.turn.right.down").foregroundStyle(Brand.pen).offset(y: 6)
                    MarkView(pose: .point, size: 74).scaleEffect(x: -1)
                }
                .padding(.top, 8)

                ForEach(goals, id: \.self) { g in
                    ChoiceRow(title: g, selected: app.goal == g)
                        .onTapGesture { withAnimation(.spring(duration: 0.3)) { app.goal = g } }
                }
                Spacer()
                Button("Next", action: next).buttonStyle(InkButtonStyle())
            }
            .padding(.horizontal, Metrics.margin)
        }
        .padding(.bottom, 12)
        .paperBackground()
        .sensoryFeedback(.selection, trigger: app.goal)
    }
}

// MARK: - Topics

private struct TopicsStep: View {
    @Environment(AppState.self) private var app
    let back: () -> Void
    let next: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StepHeader(index: 2, back: back)
            VStack(alignment: .leading, spacing: 0) {
                Text("Pick three.")
                    .font(Fonts.serif(36))
                    .foregroundStyle(Brand.ink)
                    .padding(.top, 28)
                    .padding(.bottom, 30)

                ForEach(Library.topics) { t in
                    ChoiceRow(title: t.name, selected: app.topicIDs.contains(t.id), band: t.color)
                        .onTapGesture { toggle(t) }
                }
                Spacer()
                Button("Next", action: next)
                    .buttonStyle(InkButtonStyle())
                    .disabled(app.topicIDs.count != 3)
                    .opacity(app.topicIDs.count == 3 ? 1 : 0.35)
            }
            .padding(.horizontal, Metrics.margin)
        }
        .padding(.bottom, 12)
        .paperBackground()
        .sensoryFeedback(.selection, trigger: app.topicIDs)
    }

    private func toggle(_ t: Topic) {
        withAnimation(.spring(duration: 0.3)) {
            if app.topicIDs.contains(t.id) {
                app.topicIDs.remove(t.id)
            } else if app.topicIDs.count < 3 {
                app.topicIDs.insert(t.id)
            }
        }
    }
}

// MARK: - Scroll time

private struct ScrollTimeStep: View {
    @Environment(AppState.self) private var app
    let back: () -> Void
    let next: () -> Void

    var body: some View {
        @Bindable var app = app
        VStack(alignment: .leading, spacing: 0) {
            StepHeader(index: 3, back: back)
            VStack(alignment: .leading, spacing: 0) {
                Text("How much do\nyou scroll a day?")
                    .font(Fonts.serif(36))
                    .foregroundStyle(Brand.ink)
                    .padding(.top, 28)

                Spacer()
                HStack(alignment: .center) {
                    Text(label)
                        .font(Fonts.serif(110, .medium))
                        .foregroundStyle(Brand.ink)
                        .contentTransition(.numericText())
                        .animation(.snappy, value: app.scrollHours)
                    Spacer()
                    VStack(spacing: 2) {
                        PenNote(text: app.scrollHours >= 2 ? "same here" : "nice", size: 22)
                        MarkView(pose: app.scrollHours >= 4 ? .hmm : .happy, size: 96)
                    }
                }
                Slider(value: $app.scrollHours, in: 0.5...6, step: 0.5)
                    .tint(Brand.ink)
                    .padding(.top, 20)
                Spacer()
                Button("Show me", action: next).buttonStyle(InkButtonStyle())
            }
            .padding(.horizontal, Metrics.margin)
        }
        .padding(.bottom, 12)
        .paperBackground()
        .sensoryFeedback(.selection, trigger: app.scrollHours)
    }

    private var label: String {
        let h = app.scrollHours
        return h == floor(h) ? "\(Int(h)) h" : String(format: "%.1f h", h)
    }
}

// MARK: - Gestures

private struct GestureStep: View {
    let start: () -> Void
    @State private var shown = 0

    var body: some View {
        ZStack {
            SceneView(scene: .bigNumber("1%", chart: true, dark: true), progress: 1)
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.35).ignoresSafeArea())

            VStack {
                VStack(spacing: 4) {
                    PenNote(text: "next idea", size: 26, color: .white, rotation: -3)
                    Image(systemName: "arrow.up").font(.system(size: 26, weight: .light)).foregroundStyle(.white)
                }
                .opacity(shown >= 1 ? 1 : 0)
                .padding(.top, 70)

                Spacer()

                HStack {
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Image(systemName: "arrow.right").font(.system(size: 26, weight: .light)).foregroundStyle(.white)
                        PenNote(text: "go deeper", size: 26, color: .white, rotation: -3)
                    }
                }
                .opacity(shown >= 2 ? 1 : 0)
                .padding(.bottom, 30)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Image(systemName: "arrow.left").font(.system(size: 26, weight: .light)).foregroundStyle(.white)
                        PenNote(text: "watch · listen · read", size: 26, color: .white, rotation: -3)
                    }
                    Spacer()
                }
                .opacity(shown >= 3 ? 1 : 0)

                Spacer().frame(height: 90)
                SmallCaps(text: "Tap to start", color: .white, size: 14)
                    .opacity(shown >= 3 ? 1 : 0.0)
                    .padding(.bottom, 40)
            }
            .padding(.horizontal, Metrics.margin + 8)
        }
        .contentShape(Rectangle())
        .onTapGesture { start() }
        .task {
            for i in 1...3 {
                try? await Task.sleep(for: .milliseconds(550))
                withAnimation(.easeOut(duration: 0.4)) { shown = i }
            }
        }
        .preferredColorScheme(.dark)
    }
}
