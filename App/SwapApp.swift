import SwiftUI

@main
struct SwapApp: App {
    @State private var app = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .preferredColorScheme(app.appearance.scheme)
                .tint(Brand.ink)
        }
    }
}

struct RootView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        @Bindable var app = app
        ZStack {
            if app.onboarded {
                MainView()
                    .transition(.opacity)
            } else {
                OnboardingFlow()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: app.onboarded)
        .sheet(isPresented: $app.showProfile) { ProfileFlow() }
        .fullScreenCover(isPresented: $app.showOffer) { OfferView() }
        .sheet(isPresented: $app.showDemoMenu) { DemoMenu().presentationDetents([.medium]) }
    }
}

struct MainView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch app.tab {
                case .feed: FeedView(ideas: app.feedIdeas)
                case .today: NavigationStack { TodayView() }
                case .library: NavigationStack { LibraryView() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            GlassTabBar(onDark: app.tab == .feed && app.feedDark)
                .padding(.bottom, 4)
        }
        .ignoresSafeArea(.keyboard)
    }
}

/// Floating liquid-glass tab bar with three items.
struct GlassTabBar: View {
    @Environment(AppState.self) private var app
    var onDark: Bool
    @Namespace private var ns

    private let items: [(Tab, String, String)] = [
        (.feed, "Feed", "play"),
        (.today, "Today", "calendar"),
        (.library, "Library", "book"),
    ]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items, id: \.0) { tab, title, symbol in
                Button {
                    withAnimation(.spring(duration: 0.35, bounce: 0.2)) { app.tab = tab }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: symbol)
                            .font(.system(size: 18, weight: .regular))
                        Text(title.uppercased())
                            .font(Fonts.label(9.5, .semibold))
                            .tracking(1.2)
                    }
                    .foregroundStyle(onDark ? Color.white : Brand.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background {
                        if app.tab == tab {
                            Capsule()
                                .fill(onDark ? Color.white.opacity(0.18) : Brand.ink.opacity(0.07))
                                .matchedGeometryEffect(id: "pill", in: ns)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .simultaneousGesture(LongPressGesture(minimumDuration: 0.8).onEnded { _ in
                    if tab == .today { app.showDemoMenu = true }
                })
            }
        }
        .padding(5)
        .glassEffect(.regular, in: Capsule())
        .environment(\.colorScheme, onDark ? .dark : (app.appearance.scheme ?? .light))
        .padding(.horizontal, 40)
        .sensoryFeedback(.selection, trigger: app.tab)
    }
}

/// Hidden menu for presentations: long press TODAY in the tab bar.
struct DemoMenu: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SmallCaps(text: "Demo menu", color: Brand.secondary)
            Button("Show the offer") { dismiss(); app.showOffer = true }
            Button("Reset reviews for today") {
                app.reviews = app.reviews.map { var r = $0; r.done = false; return r }
                app.checkInDone = false
                dismiss()
            }
            Button("Start onboarding again") { dismiss(); app.reset() }
            Button(app.subscribed ? "Mark as not subscribed" : "Mark as subscribed") { app.subscribed.toggle(); dismiss() }
            Spacer()
        }
        .font(Fonts.serif(20))
        .foregroundStyle(Brand.ink)
        .padding(Metrics.margin)
        .padding(.top, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperBackground()
    }
}
