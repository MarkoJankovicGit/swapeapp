import SwiftUI

// Demo content. Ideas are retold in our own words; no quotes from the books.

struct Topic: Identifiable, Hashable {
    let id: String
    let name: String
    let tagline: (String, String) // headline before marker, marked phrase
    let colorHex: UInt32
    var color: Color { Color(hex: colorHex) }

    static func == (a: Topic, b: Topic) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

struct Book: Identifiable, Hashable {
    let id: String
    let title: String
    let author: String
    let topicID: String
    let summary: String
    var topic: Topic { Library.topic(topicID) }
    var ideas: [Idea] { Library.ideas.filter { $0.bookID == id }.sorted { $0.order < $1.order } }
}

enum VideoScene: Hashable {
    /// Huge serif numeral with an optional rising line.
    case bigNumber(String, chart: Bool, dark: Bool)
    /// Big value with a progress bar under it.
    case bar(String, fraction: Double, dark: Bool)
    /// Empty box → highlighted box → checked box.
    case boxes(dark: Bool)
    /// One giant word.
    case word(String, dark: Bool)

    var isDark: Bool {
        switch self {
        case .bigNumber(_, _, let d), .bar(_, _, let d), .boxes(let d), .word(_, let d): d
        }
    }
}

struct Question: Hashable {
    let prompt: (String, String, String) // before, marked, after
    let options: [String]
    let correct: Int

    static func == (a: Question, b: Question) -> Bool { a.options == b.options }
    func hash(into h: inout Hasher) { h.combine(options) }
}

struct Idea: Identifiable, Hashable {
    let id: String
    let bookID: String
    let order: Int
    let title: String               // "Make it obvious."
    let caption: (String, String, String) // video caption: before, marked, after
    let line: String                // spoken line, shown word by word in Listen
    let lineMarked: String          // phrase in the spoken line that gets the marker
    let read: [String]              // paragraphs for Read
    let readMarked: String          // sentence highlighted in Read
    let scene: VideoScene
    let seconds: Int
    let action: String              // Try it today
    let steps: [String]
    let question: Question

    var book: Book { Library.book(bookID) }
    var topic: Topic { book.topic }
    var durationLabel: String { seconds >= 60 ? "\(seconds / 60) min" : "\(seconds) sec" }

    static func == (a: Idea, b: Idea) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

enum Library {
    static let topics: [Topic] = [
        Topic(id: "money", name: "Money & investing", tagline: ("Make money", "work quietly."), colorHex: 0x2F6B4F),
        Topic(id: "focus", name: "Focus & productivity", tagline: ("Do more with less", "distraction."), colorHex: 0x2E7C86),
        Topic(id: "habits", name: "Habits", tagline: ("Small steps that", "add up."), colorHex: 0xC9892B),
        Topic(id: "confidence", name: "Confidence & social skills", tagline: ("Speak up", "before you're ready."), colorHex: 0xB5483A),
        Topic(id: "stress", name: "Stress & anxiety", tagline: ("Calm is a", "skill."), colorHex: 0x5C7C8A),
        Topic(id: "mind", name: "How the mind works", tagline: ("Know your", "own mind."), colorHex: 0x6B4E8A),
    ]

    static let books: [Book] = [
        Book(id: "atomic", title: "Atomic Habits", author: "James Clear", topicID: "habits",
             summary: "Small changes that compound into big results."),
        Book(id: "deepwork", title: "Deep Work", author: "Cal Newport", topicID: "focus",
             summary: "Focus without distraction is the rarest skill at work."),
        Book(id: "psymoney", title: "The Psychology of Money", author: "Morgan Housel", topicID: "money",
             summary: "Doing well with money is about behavior, not math."),
        Book(id: "agility", title: "Emotional Agility", author: "Susan David", topicID: "stress",
             summary: "You are not your feelings. You can name them and move."),
        Book(id: "confgap", title: "The Confidence Gap", author: "Russ Harris", topicID: "confidence",
             summary: "Confidence follows action, not the other way around."),
        Book(id: "fastslow", title: "Thinking, Fast and Slow", author: "Daniel Kahneman", topicID: "mind",
             summary: "Two systems run your mind. Only one of them checks the work."),
    ]

    static let ideas: [Idea] = [
        // Atomic Habits
        Idea(id: "a1", bookID: "atomic", order: 1, title: "Small habits compound.",
             caption: ("Small habits", "compound.", ""),
             line: "Get one percent better every day, and in a year you are nearly thirty-seven times better.",
             lineMarked: "one percent",
             read: ["Tiny improvements look like nothing on any single day.", "Stacked over a year, one percent a day adds up to a result you could never force in a week."],
             readMarked: "Results are a lagging measure of habits.",
             scene: .bigNumber("1%", chart: true, dark: true), seconds: 42,
             action: "Pick one tiny habit and do it today.", steps: ["Choose a habit", "Make it obvious", "Do it for 2 minutes"],
             question: Question(prompt: ("Why do", "small habits", "matter?"), options: ["They feel good", "They compound over time", "They are easy to skip"], correct: 1)),
        Idea(id: "a2", bookID: "atomic", order: 2, title: "Make it obvious.",
             caption: ("Make it", "obvious.", ""),
             line: "The easier a cue is to notice, the more likely you are to act on it.",
             lineMarked: "easier",
             read: ["The easier a behavior is to notice, the more likely you are to do it.", "Set up your environment so the right choice is the obvious one."],
             readMarked: "You do what you see.",
             scene: .boxes(dark: false), seconds: 58,
             action: "Put tomorrow's book on your pillow.", steps: ["Pick the habit", "Place the cue", "Notice it tomorrow"],
             question: Question(prompt: ("What makes a habit more likely to", "stick?", ""), options: ["Strong willpower", "A clear trigger", "Doing it for longer"], correct: 1)),
        Idea(id: "a3", bookID: "atomic", order: 3, title: "Make it easy.",
             caption: ("Make it", "easy.", ""),
             line: "Reduce the effort, and the habit will stick. Shrink it until it takes two minutes.",
             lineMarked: "two minutes",
             read: ["Every habit has friction. Remove a step and you are more likely to show up.", "Scale the habit down until starting is almost silly."],
             readMarked: "Reduce the effort, and the habit will stick.",
             scene: .bar("2 min", fraction: 0.35, dark: true), seconds: 56,
             action: "Shrink one habit to two minutes.", steps: ["Pick a habit", "Cut it to 2 minutes", "Do it now"],
             question: Question(prompt: ("What's the main", "takeaway", "from this idea?"), options: ["Rely on motivation", "Make it easy to start", "Track only results"], correct: 1)),
        Idea(id: "a4", bookID: "atomic", order: 4, title: "Stack a new habit on an old one.",
             caption: ("Stack it on an", "old habit.", ""),
             line: "After I pour my coffee, I will read one page. Tie the new habit to something you already do.",
             lineMarked: "already do",
             read: ["Your day already has anchors: coffee, commute, brushing your teeth.", "Attach the new habit right after one of them, and it borrows the old habit's routine."],
             readMarked: "After I pour my coffee, I read one page.",
             scene: .word("After →", dark: false), seconds: 51,
             action: "Write one sentence: After I ___, I will ___.", steps: ["Find an anchor", "Attach the habit", "Say it out loud"],
             question: Question(prompt: ("What is", "habit stacking", "?"), options: ["Doing many habits at once", "Tying a new habit to an old one", "Tracking habits in an app"], correct: 1)),
        Idea(id: "a5", bookID: "atomic", order: 5, title: "Never miss twice.",
             caption: ("Missing once is human.", "Never miss twice.", ""),
             line: "Missing once is an accident. Missing twice is the start of a new habit.",
             lineMarked: "Missing twice",
             read: ["Perfect streaks are not the goal.", "When you slip, the only rule is to get back on track the next day."],
             readMarked: "Missing twice is the start of a new habit.",
             scene: .bigNumber("×2", chart: false, dark: true), seconds: 39,
             action: "Plan your comeback for the habit you skipped.", steps: ["Name the habit", "Pick the time", "Do the smallest version"],
             question: Question(prompt: ("What is the rule after a", "missed day", "?"), options: ["Start over next month", "Don't miss again tomorrow", "Double the effort"], correct: 1)),
        Idea(id: "a6", bookID: "atomic", order: 6, title: "Become the type of person.",
             caption: ("Every action is a", "vote", "for who you are."),
             line: "Every action you take is a vote for the type of person you want to become.",
             lineMarked: "a vote",
             read: ["Goals are about what you get. Identity is about who you become.", "Each small action is proof to yourself."],
             readMarked: "Every action is a vote for who you are.",
             scene: .word("Vote.", dark: true), seconds: 48,
             action: "Do one thing a reader would do today.", steps: ["Pick the identity", "Pick the action", "Cast the vote"],
             question: Question(prompt: ("Identity habits focus on", "who you become", ""), options: ["True", "False", "Only for athletes"], correct: 0)),

        // Deep Work
        Idea(id: "d1", bookID: "deepwork", order: 1, title: "Do the hard thing first.",
             caption: ("Do the", "hard thing", "first."),
             line: "Do the hard thing first, before the day decides for you.",
             lineMarked: "hard thing",
             read: ["Your best focus comes before the inbox and the meetings.", "Spend it on the one task that moves things forward."],
             readMarked: "Before the day decides for you.",
             scene: .word("First.", dark: true), seconds: 60,
             action: "Write tomorrow's hard thing on a sticky note.", steps: ["Pick the task", "Write it down", "Start before email"],
             question: Question(prompt: ("Why do the", "hard thing", "first?"), options: ["It's the fastest", "Before the day decides for you", "It impresses people"], correct: 1)),
        Idea(id: "d2", bookID: "deepwork", order: 2, title: "Turn off the noise.",
             caption: ("A simple way to get", "started", "faster."),
             line: "After a switch, your attention needs time to come back. Close what you don't need.",
             lineMarked: "close what you don't need",
             read: ["Every switch leaves some attention behind on the last task.", "Close tabs and silence the phone before deep work."],
             readMarked: "Attention residue is real.",
             scene: .bar("47 sec", fraction: 0.25, dark: false), seconds: 47,
             action: "Put your phone in another room for 30 minutes.", steps: ["Pick the block", "Move the phone", "Start the timer"],
             question: Question(prompt: ("What does", "switching tasks", "cost you?"), options: ["Nothing", "Some attention", "Only time"], correct: 1)),
        Idea(id: "d3", bookID: "deepwork", order: 3, title: "Protect your attention.",
             caption: ("Schedule", "focus", "like a meeting."),
             line: "Put deep work on your calendar, the same way you would a meeting.",
             lineMarked: "on your calendar",
             read: ["If it is not scheduled, it gets eaten.", "Block 90 minutes and guard it."],
             readMarked: "If it's not scheduled, it gets eaten.",
             scene: .bigNumber("90", chart: false, dark: true), seconds: 58,
             action: "Block 90 minutes on tomorrow's calendar.", steps: ["Open the calendar", "Pick 90 minutes", "Name the task"],
             question: Question(prompt: ("How do you", "protect", "deep work?"), options: ["Wait for free time", "Schedule it", "Work late"], correct: 1)),

        // Psychology of Money
        Idea(id: "m1", bookID: "psymoney", order: 1, title: "Pay yourself first.",
             caption: ("Save", "before", "you spend."),
             line: "Move money to savings the day you get paid, before anything else can touch it.",
             lineMarked: "the day you get paid",
             read: ["Saving what is left at the end of the month rarely works.", "Make it automatic and first."],
             readMarked: "Savings come first, not last.",
             scene: .bar("20%", fraction: 0.2, dark: true), seconds: 45,
             action: "Set up one automatic transfer, even $10.", steps: ["Open your bank", "Pick an amount", "Make it automatic"],
             question: Question(prompt: ("When should you", "save", "?"), options: ["At the end of the month", "On payday, first", "When you feel rich"], correct: 1)),
        Idea(id: "m2", bookID: "psymoney", order: 2, title: "Time beats timing.",
             caption: ("Time in the market beats", "timing", "the market."),
             line: "Most of the gain comes from staying in long enough, not from guessing the perfect moment.",
             lineMarked: "staying in",
             read: ["Compounding needs time more than brilliance.", "The best plan is the one you can stick with."],
             readMarked: "Staying in is the strategy.",
             scene: .bigNumber("30 yrs", chart: true, dark: false), seconds: 52,
             action: "Check how long your money has been invested.", steps: ["Open the account", "Find the start date", "Leave it alone"],
             question: Question(prompt: ("What drives most", "long-term", "gains?"), options: ["Perfect timing", "Time invested", "Hot tips"], correct: 1)),

        // Emotional Agility
        Idea(id: "s1", bookID: "agility", order: 1, title: "Name the feeling.",
             caption: ("Name it to", "tame it.", ""),
             line: "Putting a precise name on a feeling gives you a little space from it.",
             lineMarked: "precise name",
             read: ["'Stressed' is vague. 'Worried about Friday' is something you can work with.", "The more exact the word, the more room you get."],
             readMarked: "A precise word creates space.",
             scene: .word("Name it.", dark: false), seconds: 40,
             action: "Write down one feeling in three exact words.", steps: ["Pause", "Find the word", "Write it"],
             question: Question(prompt: ("Why", "name", "a feeling?"), options: ["To ignore it", "To get space from it", "To share it online"], correct: 1)),

        // Confidence Gap
        Idea(id: "c1", bookID: "confgap", order: 1, title: "Act before you feel ready.",
             caption: ("Confidence", "follows", "action."),
             line: "You rarely feel confident first. You act, and the feeling catches up.",
             lineMarked: "the feeling catches up",
             read: ["Waiting to feel ready keeps you waiting.", "Take the small step while nervous."],
             readMarked: "Confidence is built, not found.",
             scene: .word("Go.", dark: true), seconds: 44,
             action: "Say one thing in a meeting you'd usually keep to yourself.", steps: ["Pick the moment", "Say it short", "Notice the result"],
             question: Question(prompt: ("What comes first,", "action", "or confidence?"), options: ["Confidence", "Action", "Neither"], correct: 1)),

        // Thinking, Fast and Slow
        Idea(id: "f1", bookID: "fastslow", order: 1, title: "Your first answer is fast, not right.",
             caption: ("Fast is not", "right.", ""),
             line: "Your quick answer comes from the fast system. Slow down when it matters.",
             lineMarked: "Slow down",
             read: ["The fast mind guesses well most of the time.", "For big decisions, ask it to show its work."],
             readMarked: "Ask your fast mind to show its work.",
             scene: .bigNumber("2", chart: false, dark: false), seconds: 50,
             action: "Pause before your next big decision today.", steps: ["Notice the decision", "Ask: what am I assuming?", "Then choose"],
             question: Question(prompt: ("When should you", "slow down", "?"), options: ["Always", "When it matters", "Never"], correct: 1)),
    ]

    static func topic(_ id: String) -> Topic { topics.first { $0.id == id }! }
    static func book(_ id: String) -> Book { books.first { $0.id == id }! }
    static func idea(_ id: String) -> Idea { ideas.first { $0.id == id }! }
    static func ideas(in topic: Topic) -> [Idea] { ideas.filter { $0.topic == topic } }
    static func books(in topic: Topic) -> [Book] { books.filter { $0.topicID == topic.id } }

    /// Demo counts shown in the library, so it feels like a full catalog.
    static func catalogCount(_ topic: Topic) -> (ideas: Int, books: Int) {
        ["money": (72, 14), "focus": (68, 12), "habits": (66, 12), "confidence": (64, 11), "stress": (65, 12), "mind": (65, 13)][topic.id] ?? (60, 10)
    }
}
