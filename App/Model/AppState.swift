import SwiftUI
import Observation

enum IdeaFormat: String, CaseIterable, Identifiable {
    case watch, listen, read
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var subtitle: String {
        switch self {
        case .watch: "Video with captions"
        case .listen: "Audio, phone locked"
        case .read: "Text with images"
        }
    }
    var symbol: String {
        switch self {
        case .watch: "play"
        case .listen: "headphones"
        case .read: "doc.text"
        }
    }
}

enum Appearance: String, CaseIterable, Identifiable {
    case system, paper, ink
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .paper: .light
        case .ink: .dark
        }
    }
}

enum Tab: Hashable { case feed, today, library }

struct Review: Identifiable, Hashable {
    let ideaID: String
    let day: Int // 1, 3 or 7
    var done = false
    var id: String { "\(ideaID)-\(day)" }
    var idea: Idea { Library.idea(ideaID) }
}

@Observable
final class AppState {
    // Onboarding
    var onboarded: Bool = UserDefaults.standard.bool(forKey: "onboarded") {
        didSet { UserDefaults.standard.set(onboarded, forKey: "onboarded") }
    }
    var goal = "Focus"
    var topicIDs: Set<String> = ["focus", "habits", "mind"]
    var scrollHours: Double = 3

    // Navigation
    var tab: Tab = .feed
    var showProfile = false
    var showOffer = false
    var showDemoMenu = false

    // Feed
    var format: IdeaFormat = .watch
    var feedDark = true // current feed page is a dark video (tab bar style)
    var ideasWatched = 0

    // Progress
    var saved: Set<String> = ["a1", "d1", "m1", "s1"]
    var watched: Set<String> = ["a1", "d1", "m1"]
    var kept: Set<String> = ["s1", "m1"]
    var keptTotal = 42
    var reviews: [Review] = [
        Review(ideaID: "a2", day: 7),
        Review(ideaID: "d1", day: 3),
        Review(ideaID: "m1", day: 1),
    ]
    var todayAction: String? = "Put tomorrow's book on your pillow."
    var todayActionBook = "Atomic Habits"
    var checkInDone = false
    var journal: [(String, String)] = [("Dec 3", "Read one page after coffee."), ("Dec 2", "Phone in the kitchen, 30 min of focus.")]

    // Subscription (demo only, nothing is charged)
    var subscribed = false
    var cancelled = false

    // Settings
    var appearance: Appearance = .paper
    var captions = true
    var speed: Double = 1
    var notifyEvening = true
    var notifyQuestions = true
    var notifyWeek = true

    var topics: [Topic] { Library.topics.filter { topicIDs.contains($0.id) } }

    /// The main feed: ideas from the chosen topics first, then the rest.
    var feedIdeas: [Idea] {
        let mine = Library.ideas.filter { topicIDs.contains($0.topic.id) }
        let rest = Library.ideas.filter { !topicIDs.contains($0.topic.id) }
        // Interleave books so two ideas from the same book rarely follow each other.
        var byBook: [String: [Idea]] = [:]
        for i in mine { byBook[i.bookID, default: []].append(i) }
        var out: [Idea] = []
        var keys = byBook.keys.sorted()
        while !keys.isEmpty {
            for k in keys {
                if var list = byBook[k], !list.isEmpty {
                    out.append(list.removeFirst())
                    byBook[k] = list
                }
            }
            keys = keys.filter { !(byBook[$0]?.isEmpty ?? true) }
        }
        return out + rest
    }

    var pendingReviews: [Review] { reviews.filter { !$0.done } }

    func toggleSave(_ idea: Idea) {
        if saved.contains(idea.id) { saved.remove(idea.id) } else { saved.insert(idea.id) }
    }

    func finishWatching(_ idea: Idea) {
        if !watched.contains(idea.id) {
            watched.insert(idea.id)
        }
        ideasWatched += 1
        if !reviews.contains(where: { $0.ideaID == idea.id }) {
            reviews.append(Review(ideaID: idea.id, day: 1))
        }
    }

    func completeReview(_ review: Review, correct: Bool) {
        guard let i = reviews.firstIndex(of: review) else { return }
        reviews[i].done = true
        if correct && review.day == 7 {
            kept.insert(review.ideaID)
            keptTotal += 1
        }
    }

    func reset() {
        onboarded = false
        tab = .feed
        ideasWatched = 0
        subscribed = false
        cancelled = false
        checkInDone = false
        reviews = reviews.map { var r = $0; r.done = false; return r }
    }
}
