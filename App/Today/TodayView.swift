import SwiftUI

struct TodayView: View {
    @Environment(AppState.self) private var app
    @State private var recallStart: Review? = nil
    @State private var showCheckIn = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    SmallCaps(text: "Today", size: 12)
                    Spacer()
                    ProfileButton()
                }
                .padding(.top, 8)

                MarkedText(before: "Your reviews for", marked: "today.", size: 40, weight: .medium)
                    .padding(.top, 18)

                // Reviews
                VStack(spacing: 0) {
                    Rule().padding(.top, 26)
                    ForEach(app.reviews) { r in
                        Button { if !r.done { recallStart = r } } label: {
                            HStack(spacing: 14) {
                                TopicBand(color: r.idea.topic.color, height: 40)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(r.idea.book.title).font(Fonts.serif(21)).foregroundStyle(Brand.ink)
                                    Text("Day \(r.day) · Recall").font(Fonts.serif(16)).foregroundStyle(Brand.secondary)
                                }
                                Spacer()
                                Image(systemName: r.done ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 28, weight: .light))
                                    .foregroundStyle(Brand.ink)
                                    .contentTransition(.symbolEffect(.replace))
                            }
                            .padding(.vertical, 16)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Rule()
                    }
                }

                if app.pendingReviews.isEmpty {
                    HStack(alignment: .bottom) {
                        PenNote(text: "all done for today", size: 22)
                        MarkView(pose: .happy, size: 90)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 18)
                    .transition(.opacity)
                } else {
                    Button("Start · \(app.pendingReviews.count) questions") {
                        recallStart = app.pendingReviews.first
                    }
                    .buttonStyle(InkButtonStyle())
                    .padding(.top, 24)
                }

                // Tonight
                SmallCaps(text: "Tonight's check-in", color: Brand.secondary, size: 11).padding(.top, 40)
                Button { showCheckIn = true } label: {
                    HStack(alignment: .top, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(app.checkInDone ? "Done. Nice work." : "Did you try it?")
                                .font(Fonts.serif(22, .medium))
                            Text(app.todayAction ?? "Pick an action from the feed.")
                                .font(Fonts.serifItalic(17))
                                .foregroundStyle(Brand.secondary)
                                .multilineTextAlignment(.leading)
                            Text("from \(app.todayActionBook)").font(Fonts.serif(14)).foregroundStyle(Brand.secondary)
                        }
                        Spacer()
                        Image(systemName: app.checkInDone ? "checkmark.circle.fill" : "moon")
                            .font(.system(size: 22, weight: .light))
                    }
                    .foregroundStyle(Brand.ink)
                    .padding(18)
                    .background(Brand.surface, in: RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.top, 12)

                // Week
                SmallCaps(text: "Your week", color: Brand.secondary, size: 11).padding(.top, 32)
                NavigationLink { WeekView() } label: {
                    HStack {
                        Text("\(app.kept.count + 7) kept · 4 actions done").font(Fonts.serif(20))
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .foregroundStyle(Brand.ink)
                    .padding(18)
                    .background(Brand.surface, in: RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.top, 12)

                // Journal
                SmallCaps(text: "Journal", color: Brand.secondary, size: 11).padding(.top, 32)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(app.journal, id: \.0) { date, note in
                        HStack(alignment: .firstTextBaseline, spacing: 14) {
                            Text(date).font(Fonts.label(12, .semibold)).foregroundStyle(Brand.secondary).frame(width: 52, alignment: .leading)
                            Text(note).font(Fonts.serifItalic(17)).foregroundStyle(Brand.ink)
                        }
                        .padding(.vertical, 12)
                        Rule()
                    }
                }
                .padding(.top, 4)

                Spacer().frame(height: 130)
            }
            .padding(.horizontal, Metrics.margin)
            .animation(.spring(duration: 0.4), value: app.pendingReviews.count)
        }
        .scrollIndicators(.hidden)
        .paperBackground()
        .toolbar(.hidden, for: .navigationBar)
        .fullScreenCover(item: $recallStart) { r in RecallFlow(start: r) }
        .sheet(isPresented: $showCheckIn) {
            CheckInView().presentationDetents([.large]).presentationCornerRadius(Metrics.sheetRadius)
        }
    }
}

struct CheckInView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var note = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SmallCaps(text: "8:00 PM check-in", size: 12).padding(.top, 40)
            MarkedText(before: "Did you", marked: "try it?", size: 44, weight: .medium, animate: true).padding(.top, 20)
            Text(app.todayAction ?? "")
                .font(Fonts.serifItalic(21))
                .foregroundStyle(Brand.ink)
                .padding(.top, 16)
            Spacer()
            MarkView(pose: .card, size: 160).frame(maxWidth: .infinity)
            Spacer()
            TextField("One line for your journal (optional)", text: $note)
                .font(Fonts.serif(18))
                .padding(.vertical, 12)
                .overlay(alignment: .bottom) { Rule() }
                .padding(.bottom, 24)
            Button("Done") {
                app.checkInDone = true
                if !note.isEmpty { app.journal.insert(("Today", note), at: 0) }
                dismiss()
            }
            .buttonStyle(InkButtonStyle())
            Button("Not yet") { dismiss() }.buttonStyle(OutlineButtonStyle()).padding(.top, 12)
            Button("Skip") { dismiss() }.buttonStyle(TextLinkStyle()).frame(maxWidth: .infinity).padding(.top, 14)
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.bottom, 12)
        .paperBackground()
        .sensoryFeedback(.success, trigger: app.checkInDone)
    }
}

struct WeekView: View {
    @Environment(AppState.self) private var app
    @State private var circle: CGFloat = 0

    private var range: String {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: .now)) ?? .now
        let end = cal.date(byAdding: .day, value: 6, to: start) ?? .now
        let f = DateFormatter(); f.dateFormat = "MMM d"
        let d = DateFormatter(); d.dateFormat = "d"
        return "\(f.string(from: start))–\(d.string(from: end))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BackButton()
            SmallCaps(text: "Your week · \(range)", size: 12).padding(.top, 8)
            MarkedText(before: "Something", marked: "stuck.", size: 48, weight: .medium, animate: true).padding(.top, 18)

            VStack(spacing: 0) {
                Rule().padding(.top, 28)
                stat("23", "ideas")
                stat("\(app.kept.count + 7)", "kept", circled: true)
                stat("4", "actions done")
                stat("1h 52m", "here instead of scrolling")
            }

            Spacer()
            ShareLink(item: "My week on Swap: 23 ideas, \(app.kept.count + 7) kept, 4 actions done.") {
                Text("Share your week")
            }
            .buttonStyle(InkButtonStyle())
            .padding(.bottom, 110)
        }
        .padding(.horizontal, Metrics.margin)
        .paperBackground()
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { withAnimation(.easeInOut(duration: 0.8).delay(0.4)) { circle = 1 } }
    }

    private func stat(_ value: String, _ label: String, circled: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 18) {
                Text(value)
                    .font(Fonts.serif(44, .medium))
                    .foregroundStyle(Brand.ink)
                    .overlay {
                        if circled {
                            Ellipse()
                                .trim(from: 0, to: circle)
                                .stroke(Brand.pen, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                                .frame(width: 74, height: 62)
                                .rotationEffect(.degrees(-20))
                        }
                    }
                SmallCaps(text: label, color: Brand.ink, size: 12)
                Spacer()
                if circled {
                    VStack(spacing: -6) {
                        PenNote(text: "best week yet", size: 20)
                        MarkView(pose: .circle, size: 70)
                    }
                }
            }
            .padding(.vertical, 14)
            Rule()
        }
    }
}
