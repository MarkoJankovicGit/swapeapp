import SwiftUI

struct ProfileFlow: View {
    var body: some View {
        NavigationStack { YouView() }
            .presentationCornerRadius(Metrics.sheetRadius)
    }
}

// MARK: - Shared

private struct PageTitle: View {
    let text: String
    var body: some View {
        Text(text)
            .font(Fonts.serif(48, .semibold))
            .foregroundStyle(Brand.ink)
            .padding(.horizontal, 2)
            .background(alignment: .bottom) {
                HighlighterShape(seed: text.count).fill(Brand.highlighter).frame(height: 16).offset(y: -4)
                    .padding(.leading, 30)
            }
    }
}

private struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .padding(.horizontal, 16)
            .background(Brand.surface, in: RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous))
    }
}

private struct SettingsRow: View {
    let symbol: String
    let title: String
    var value: String? = nil
    var sub: String? = nil
    var last = false
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                Image(systemName: symbol).font(.system(size: 19, weight: .light)).frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Fonts.serif(19))
                    if let sub { Text(sub).font(Fonts.serif(15)).foregroundStyle(Brand.secondary) }
                }
                if let value {
                    Text("· \(value)").font(Fonts.serif(17)).foregroundStyle(Brand.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 14))
            }
            .foregroundStyle(Brand.ink)
            .padding(.vertical, 15)
            .contentShape(Rectangle())
            if !last { Rule().padding(.leading, 42) }
        }
    }
}

private struct ProfileScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var close = false
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if close {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.down").font(.system(size: 20)).foregroundStyle(Brand.ink)
                            .frame(width: 44, height: 44, alignment: .leading)
                    }
                } else {
                    BackButton()
                }
                PageTitle(text: title).padding(.top, 8)
                if let subtitle {
                    Text(subtitle).font(Fonts.serif(20)).foregroundStyle(Brand.ink).padding(.top, 10)
                }
                content.padding(.top, 24)
                Spacer().frame(height: 40)
            }
            .padding(.horizontal, Metrics.margin)
        }
        .scrollIndicators(.hidden)
        .paperBackground()
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - You

struct YouView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        ProfileScaffold(title: "You", close: true) {
            VStack(alignment: .leading, spacing: 22) {
                NavigationLink { AccountView() } label: {
                    HStack(spacing: 14) {
                        Text("M").font(Fonts.serif(24)).foregroundStyle(Brand.ink)
                            .frame(width: 52, height: 52)
                            .background(Brand.paper, in: Circle())
                        Text("marko@example.com").font(Fonts.serif(19)).foregroundStyle(Brand.ink)
                        Spacer()
                    }
                    .padding(14)
                    .background(Brand.surface, in: RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous))
                }
                .buttonStyle(.plain)

                HStack(alignment: .bottom) {
                    MarkedText(before: "", marked: "\(app.keptTotal)", after: "ideas kept since March.", size: 28, weight: .medium)
                    MarkView(pose: .happy, size: 86)
                }

                SettingsCard {
                    NavigationLink { TopicsSettingsView() } label: { SettingsRow(symbol: "square.stack.3d.up", title: "Topics") }
                    NavigationLink { NotificationsView() } label: { SettingsRow(symbol: "bell", title: "Notifications") }
                    NavigationLink { AppearanceView() } label: { SettingsRow(symbol: "sun.max", title: "Appearance", value: app.appearance.title) }
                    NavigationLink { AppearanceView() } label: { SettingsRow(symbol: "play", title: "Playback") }
                    NavigationLink { SubscriptionView() } label: {
                        SettingsRow(symbol: "creditcard", title: "Subscription", value: app.cancelled ? "Ends Dec 11" : (app.subscribed ? "Yearly" : "Free trial"))
                    }
                    NavigationLink { AccountView() } label: { SettingsRow(symbol: "questionmark.circle", title: "Help", last: true) }
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Topics

struct TopicsSettingsView: View {
    @Environment(AppState.self) private var app
    var body: some View {
        ProfileScaffold(title: "Your topics", subtitle: "Pick three.") {
            VStack(spacing: 10) {
                ForEach(Library.topics) { t in
                    let on = app.topicIDs.contains(t.id)
                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            if on { app.topicIDs.remove(t.id) } else if app.topicIDs.count < 3 { app.topicIDs.insert(t.id) }
                        }
                    } label: {
                        HStack(spacing: 14) {
                            TopicBand(color: t.color, height: 26)
                            Text(t.name).font(Fonts.serif(20))
                            Spacer()
                            if on { Image(systemName: "checkmark").font(.system(size: 18, weight: .medium)) }
                        }
                        .foregroundStyle(Brand.ink)
                        .padding(.horizontal, 16).padding(.vertical, 16)
                        .background(on ? Brand.highlighterSoft : Brand.surface,
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .sensoryFeedback(.selection, trigger: app.topicIDs)
        }
    }
}

// MARK: - Notifications

struct NotificationsView: View {
    @Environment(AppState.self) private var app
    var body: some View {
        @Bindable var app = app
        ProfileScaffold(title: "Notifications", subtitle: "Two a day at most.") {
            VStack(spacing: 16) {
                SettingsCard {
                    toggle("bell", "Evening check-in", "8:00 PM", $app.notifyEvening)
                    toggle("bubble.left", "Questions waiting", "around noon", $app.notifyQuestions)
                    toggle("calendar", "Your week", "Sunday 6:00 PM", $app.notifyWeek)
                    toggle("creditcard", "Billing reminders", "always on", .constant(true), locked: true, last: true)
                }
                SettingsCard {
                    SettingsRow(symbol: "moon", title: "Quiet hours", sub: "10 PM to 8 AM", last: true)
                }
            }
        }
    }

    private func toggle(_ symbol: String, _ title: String, _ sub: String, _ value: Binding<Bool>, locked: Bool = false, last: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                Image(systemName: symbol).font(.system(size: 19, weight: .light)).frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Fonts.serif(19))
                    Text(sub).font(Fonts.serif(15)).foregroundStyle(Brand.secondary)
                }
                Spacer()
                Toggle("", isOn: value).labelsHidden().tint(Brand.ok).disabled(locked).opacity(locked ? 0.6 : 1)
            }
            .foregroundStyle(Brand.ink)
            .padding(.vertical, 13)
            if !last { Rule().padding(.leading, 42) }
        }
    }
}

// MARK: - Appearance and playback

struct AppearanceView: View {
    @Environment(AppState.self) private var app
    @State private var textSize: Double = 0.5

    var body: some View {
        @Bindable var app = app
        ProfileScaffold(title: "Appearance") {
            HStack(spacing: 16) {
                ForEach(Appearance.allCases) { a in
                    Button { withAnimation(.easeInOut(duration: 0.3)) { app.appearance = a } } label: {
                        VStack(spacing: 10) {
                            thumb(a)
                                .frame(width: 78, height: 116)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(app.appearance == a ? Brand.highlighter : Brand.rule, lineWidth: app.appearance == a ? 3 : 1))
                                .overlay {
                                    if app.appearance == a {
                                        Image(systemName: "checkmark.circle.fill").font(.system(size: 24)).foregroundStyle(Brand.ink)
                                    }
                                }
                            Text(a.title).font(Fonts.serif(17)).foregroundStyle(Brand.ink)
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
            }
            .sensoryFeedback(.selection, trigger: app.appearance)

            Rule().padding(.vertical, 28)
            SmallCaps(text: "Playback", size: 12).padding(.bottom, 12)
            SettingsCard {
                Menu {
                    ForEach(IdeaFormat.allCases) { f in Button(f.title) { app.format = f } }
                } label: {
                    row("play", "Default format", app.format.title)
                }
                Menu {
                    ForEach([1.0, 1.25, 1.5], id: \.self) { s in Button(String(format: "%gx", s)) { app.speed = s } }
                } label: {
                    row("gauge.with.needle", "Speed", String(format: "%gx", app.speed))
                }
                HStack(spacing: 16) {
                    Image(systemName: "captions.bubble").font(.system(size: 19, weight: .light)).frame(width: 26)
                    Text("Captions").font(Fonts.serif(19))
                    Spacer()
                    Toggle("", isOn: $app.captions).labelsHidden().tint(Brand.ok)
                }
                .foregroundStyle(Brand.ink)
                .padding(.vertical, 12)
                Rule().padding(.leading, 42)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 16) {
                        Image(systemName: "textformat.size").font(.system(size: 19, weight: .light)).frame(width: 26)
                        Text("Text size").font(Fonts.serif(19))
                    }
                    Slider(value: $textSize).tint(Brand.ink).padding(.leading, 42)
                }
                .foregroundStyle(Brand.ink)
                .padding(.vertical, 12)
            }
        }
    }

    private func row(_ symbol: String, _ title: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                Image(systemName: symbol).font(.system(size: 19, weight: .light)).frame(width: 26)
                Text(title).font(Fonts.serif(19))
                Spacer()
                Text(value).font(Fonts.serif(17)).foregroundStyle(Brand.secondary)
                Image(systemName: "chevron.right").font(.system(size: 14))
            }
            .foregroundStyle(Brand.ink)
            .padding(.vertical, 15)
            Rule().padding(.leading, 42)
        }
    }

    @ViewBuilder
    private func thumb(_ a: Appearance) -> some View {
        switch a {
        case .system:
            ZStack {
                Color(hex: 0xE9E8E3)
                Path { p in p.move(to: CGPoint(x: 78, y: 0)); p.addLine(to: CGPoint(x: 78, y: 116)); p.addLine(to: CGPoint(x: 0, y: 116)); p.closeSubpath() }
                    .fill(Color(hex: 0x3A3833))
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))
        case .paper:
            RoundedRectangle(cornerRadius: 14).fill(Color(hex: 0xF7F6F1))
        case .ink:
            RoundedRectangle(cornerRadius: 14).fill(Color(hex: 0x14120E))
        }
    }
}

// MARK: - Account

struct AccountView: View {
    @State private var confirmDelete = false
    var body: some View {
        ProfileScaffold(title: "Account") {
            VStack(spacing: 18) {
                SettingsCard {
                    SettingsRow(symbol: "envelope", title: "Email", sub: "marko@example.com")
                    SettingsRow(symbol: "arrow.clockwise", title: "Restore purchases")
                    SettingsRow(symbol: "doc.text", title: "Terms")
                    SettingsRow(symbol: "shield", title: "Privacy")
                    SettingsRow(symbol: "bubble.left", title: "Contact us")
                    SettingsRow(symbol: "rectangle.portrait.and.arrow.right", title: "Sign out", last: true)
                }
                Button { confirmDelete = true } label: {
                    Label("Delete account", systemImage: "trash")
                        .font(Fonts.serif(19))
                        .foregroundStyle(Brand.signal)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Brand.signal.opacity(0.08), in: RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous))
                }
                .buttonStyle(.plain)
                Text("Swap 0.1 · demo").font(Fonts.serif(15)).foregroundStyle(Brand.secondary)
            }
        }
        .alert("Delete your account?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {}
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This is a demo. Nothing will be deleted.")
        }
    }
}

// MARK: - Subscription

struct SubscriptionView: View {
    @Environment(AppState.self) private var app
    @State private var confirm = false

    var body: some View {
        ProfileScaffold(title: "Subscription") {
            if app.cancelled {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Cancelled.").font(Fonts.serif(34, .medium)).foregroundStyle(Brand.ink)
                    Text("You keep access until \(Dates.charge). Your saved ideas stay.")
                        .font(Fonts.serif(19)).foregroundStyle(Brand.ink)
                    HStack {
                        PenNote(text: "thanks for trying", size: 22)
                        MarkView(pose: .rest, size: 110)
                    }
                    .frame(maxWidth: .infinity)
                    Button("Resubscribe") { withAnimation { app.cancelled = false } }.buttonStyle(OutlineButtonStyle())
                }
                .transition(.opacity)
            } else {
                VStack(spacing: 24) {
                    SettingsCard {
                        info("Plan", app.subscribed ? "Yearly" : "Free trial")
                        info("Next charge", Dates.charge)
                        info("Amount", "$59.99", marked: true)
                        info("Reminder", "2 days before, by email and push", last: true)
                    }
                    Button("Cancel subscription") { confirm = true }
                        .font(Fonts.serif(19))
                        .foregroundStyle(Brand.signal)
                    Text("Cancel in one tap. No questions needed.")
                        .font(Fonts.serif(15)).foregroundStyle(Brand.secondary)
                }
            }
        }
        .confirmationDialog("Cancel your subscription?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Cancel subscription", role: .destructive) { withAnimation(.spring) { app.cancelled = true } }
            Button("Keep it", role: .cancel) {}
        } message: {
            Text("You keep access until \(Dates.charge). Demo only, nothing is charged.")
        }
    }

    private func info(_ k: String, _ v: String, marked: Bool = false, last: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(k).font(Fonts.serif(19)).foregroundStyle(Brand.ink)
                Spacer()
                Text(v).font(Fonts.serif(18, marked ? .medium : .regular)).foregroundStyle(Brand.ink)
                    .multilineTextAlignment(.trailing)
                    .padding(.horizontal, marked ? 4 : 0)
                    .highlighted(marked)
            }
            .padding(.vertical, 16)
            if !last { Rule() }
        }
    }
}

enum Dates {
    static func fmt(_ days: Int, _ format: String = "MMM d") -> String {
        let f = DateFormatter(); f.dateFormat = format
        return f.string(from: Calendar.current.date(byAdding: .day, value: days, to: .now) ?? .now)
    }
    static var remind: String { fmt(5) }
    static var charge: String { fmt(7, "MMM d, yyyy") }
    static var chargeShort: String { fmt(7) }
}
