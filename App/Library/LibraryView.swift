import SwiftUI

struct LibraryView: View {
    @Environment(AppState.self) private var app
    @State private var query = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    SmallCaps(text: "Library", size: 12)
                    Spacer()
                    ProfileButton()
                }
                .padding(.top, 8)

                MarkedText(before: "Explore ideas by", marked: "topic.", size: 40, weight: .medium)
                    .padding(.top, 18)

                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Brand.secondary)
                    TextField("Search ideas, books, authors", text: $query)
                        .font(Fonts.serif(17))
                        .submitLabel(.search)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(Brand.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.top, 22)

                if query.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Library.topics) { t in
                            NavigationLink(value: t) {
                                HStack(spacing: 14) {
                                    TopicBand(color: t.color, height: 30)
                                    Text(t.name).font(Fonts.serif(21)).foregroundStyle(Brand.ink)
                                    Spacer()
                                    Text("\(Library.catalogCount(t).ideas)").font(Fonts.label(13, .regular)).foregroundStyle(Brand.secondary)
                                    Image(systemName: "chevron.right").font(.system(size: 14)).foregroundStyle(Brand.ink)
                                }
                                .padding(.vertical, 16)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Rule()
                        }
                    }
                    .padding(.top, 18)

                    SmallCaps(text: "Yours", color: Brand.secondary, size: 11).padding(.top, 34)
                    VStack(spacing: 0) {
                        NavigationLink { IdeaListView(title: "Saved", ideas: Library.ideas.filter { app.saved.contains($0.id) }) } label: {
                            yoursRow("bookmark", "Saved", app.saved.count)
                        }
                        Rule()
                        NavigationLink { IdeaListView(title: "Kept", ideas: Library.ideas.filter { app.kept.contains($0.id) }) } label: {
                            yoursRow("checkmark.seal", "Kept", app.kept.count)
                        }
                        Rule()
                    }
                    .buttonStyle(.plain)
                } else {
                    SearchResults(query: query).padding(.top, 20)
                }
                Spacer().frame(height: 130)
            }
            .padding(.horizontal, Metrics.margin)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .paperBackground()
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: Topic.self) { TopicView(topic: $0) }
        .navigationDestination(for: Book.self) { BookView(book: $0) }
        .navigationDestination(for: Idea.self) { SeriesView(idea: $0) }
    }

    private func yoursRow(_ symbol: String, _ title: String, _ count: Int) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.system(size: 19, weight: .light)).frame(width: 24)
            Text(title).font(Fonts.serif(21))
            Spacer()
            Text("\(count)").font(Fonts.label(13, .regular)).foregroundStyle(Brand.secondary)
            Image(systemName: "chevron.right").font(.system(size: 14))
        }
        .foregroundStyle(Brand.ink)
        .padding(.vertical, 16)
        .contentShape(Rectangle())
    }
}

private struct SearchResults: View {
    let query: String
    var results: [Idea] {
        let q = query.lowercased()
        return Library.ideas.filter {
            $0.title.lowercased().contains(q) || $0.book.title.lowercased().contains(q)
                || $0.book.author.lowercased().contains(q) || $0.topic.name.lowercased().contains(q)
        }
    }
    var body: some View {
        if results.isEmpty {
            VStack(spacing: 12) {
                MarkView(pose: .hmm, size: 130)
                Text("Nothing on that yet.").font(Fonts.serif(24, .medium)).foregroundStyle(Brand.ink)
                Text("New topics arrive every month.").font(Fonts.serif(17)).foregroundStyle(Brand.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 50)
        } else {
            VStack(spacing: 0) {
                ForEach(results) { IdeaRow(idea: $0) }
            }
        }
    }
}

struct IdeaRow: View {
    @Environment(AppState.self) private var app
    let idea: Idea
    var body: some View {
        NavigationLink(value: idea) {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 16) {
                    Image(systemName: "play.circle")
                        .font(.system(size: 28, weight: .ultraLight))
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(idea.title).font(Fonts.serif(20, .medium)).multilineTextAlignment(.leading)
                        Text(idea.durationLabel).font(Fonts.serif(15)).foregroundStyle(Brand.secondary)
                    }
                    Spacer()
                    if app.kept.contains(idea.id) { KeptStamp(size: 9) }
                }
                .foregroundStyle(Brand.ink)
                .padding(.vertical, 14)
                Rule()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct TopicView: View {
    let topic: Topic

    var body: some View {
        let count = Library.catalogCount(topic)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack { BackButton(); Spacer(); ProfileButton() }
                HStack(spacing: 10) {
                    TopicBand(color: topic.color, height: 22)
                    SmallCaps(text: topic.name, size: 12)
                }
                .padding(.top, 14)
                ZStack(alignment: .bottomTrailing) {
                    MarkedText(before: topic.tagline.0, marked: topic.tagline.1, size: 44, weight: .medium, animate: true)
                        .padding(.trailing, 50)
                    MarkView(pose: .hello, size: 72).offset(x: 14, y: -4)
                }
                .padding(.top, 16)

                SmallCaps(text: "\(count.ideas) ideas · \(count.books) books", size: 11).padding(.top, 30)
                VStack(spacing: 0) {
                    ForEach(Library.ideas(in: topic)) { IdeaRow(idea: $0) }
                }
                .padding(.top, 8)

                SmallCaps(text: "Books", size: 11).padding(.top, 34)
                VStack(spacing: 12) {
                    ForEach(Library.books(in: topic)) { b in
                        NavigationLink(value: b) { BookCard(book: b) }.buttonStyle(.plain)
                    }
                }
                .padding(.top, 14)
                Spacer().frame(height: 130)
            }
            .padding(.horizontal, Metrics.margin)
        }
        .scrollIndicators(.hidden)
        .paperBackground()
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct BookView: View {
    let book: Book
    @State private var play: Idea? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BackButton()
                BookCard(book: book, large: true).padding(.top, 8)
                Text(book.summary)
                    .font(Fonts.serif(21))
                    .foregroundStyle(Brand.ink)
                    .padding(.top, 20)
                Text("Ideas retold in our own words.")
                    .font(Fonts.serifItalic(15))
                    .foregroundStyle(Brand.secondary)
                    .padding(.top, 8)
                Rule().padding(.top, 24)
                SmallCaps(text: "\(book.ideas.count) ideas", size: 11).padding(.top, 22)
                VStack(spacing: 0) {
                    ForEach(book.ideas) { IdeaRow(idea: $0) }
                }
                .padding(.top, 6)
                Button("Buy the book") {}
                    .buttonStyle(TextLinkStyle())
                    .padding(.top, 22)
                Spacer().frame(height: 200)
            }
            .padding(.horizontal, Metrics.margin)
        }
        .scrollIndicators(.hidden)
        .overlay(alignment: .bottom) {
            Button("Continue · idea 1 of \(book.ideas.count)") { play = book.ideas.first }
                .buttonStyle(InkButtonStyle())
                .padding(.horizontal, Metrics.margin)
                .padding(.bottom, 96)
        }
        .paperBackground()
        .toolbar(.hidden, for: .navigationBar)
        .fullScreenCover(item: $play) { i in
            FeedView(ideas: book.ideas, startIndex: book.ideas.firstIndex(of: i) ?? 0, standalone: true)
        }
    }
}

/// One idea inside its book (the "series"), with a button to watch it.
struct SeriesView: View {
    @Environment(AppState.self) private var app
    let idea: Idea
    @State private var play = false
    @State private var save = false

    var body: some View {
        let list = idea.book.ideas
        let pos = (list.firstIndex(of: idea) ?? 0) + 1
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                BackButton()
                Spacer()
                Button { save = true } label: {
                    Image(systemName: app.saved.contains(idea.id) ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 20, weight: .light)).foregroundStyle(Brand.ink)
                }
            }
            SmallCaps(text: "\(idea.book.title) · \(pos) of \(list.count)", size: 12).padding(.top, 14)
            HStack(spacing: 5) {
                ForEach(0..<list.count, id: \.self) { i in
                    Capsule().fill(i < pos ? Brand.highlighter : Brand.rule).frame(height: 4)
                }
            }
            .padding(.top, 12)

            MarkedText(before: String(idea.title.split(separator: " ").dropLast().joined(separator: " ")),
                       marked: String(idea.title.split(separator: " ").last ?? ""),
                       size: 48, weight: .medium, animate: true)
                .padding(.top, 34)
            Text(idea.read.first ?? "")
                .font(Fonts.serif(21))
                .foregroundStyle(Brand.ink)
                .padding(.top, 18)

            SceneView(scene: idea.scene, progress: 1)
                .frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .padding(.top, 26)

            Spacer()
            Button { play = true } label: {
                Label("Watch idea", systemImage: "play")
            }
            .buttonStyle(InkButtonStyle())
            .padding(.bottom, 96)
        }
        .padding(.horizontal, Metrics.margin)
        .paperBackground()
        .toolbar(.hidden, for: .navigationBar)
        .fullScreenCover(isPresented: $play) {
            FeedView(ideas: list, startIndex: pos - 1, standalone: true)
        }
        .sheet(isPresented: $save) {
            SaveSheet(idea: idea).presentationDetents([.height(360)]).presentationCornerRadius(Metrics.sheetRadius)
        }
    }
}

struct IdeaListView: View {
    let title: String
    let ideas: [Idea]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BackButton()
                MarkedText(before: "", marked: title, size: 44, weight: .medium).padding(.top, 8)
                VStack(spacing: 0) {
                    ForEach(ideas) { i in
                        VStack(alignment: .leading, spacing: 0) {
                            IdeaRow(idea: i)
                        }
                    }
                }
                .padding(.top, 18)
                if ideas.isEmpty {
                    VStack(spacing: 10) {
                        MarkView(pose: .rest, size: 130)
                        Text("Nothing here yet.").font(Fonts.serif(20)).foregroundStyle(Brand.secondary)
                    }
                    .frame(maxWidth: .infinity).padding(.top, 60)
                }
            }
            .padding(.horizontal, Metrics.margin)
        }
        .paperBackground()
        .toolbar(.hidden, for: .navigationBar)
    }
}
