import Foundation
import AVFoundation
import UIKit

/// Long-form text for an idea: the spoken script and the Read article.
struct IdeaText: Decodable {
    let script: String
    let read: [String]   // paragraphs; "IMG:scene", "IMG:illo" and "MARK:<sentence>" are special blocks
}

/// Word timings from ElevenLabs (start of each word in seconds).
struct Timing: Decodable {
    let duration: Double
    let words: [Word]
    struct Word: Decodable {
        let text: String
        let start: Double
        init(from decoder: Decoder) throws {
            var c = try decoder.unkeyedContainer()
            text = try c.decode(String.self)
            start = try c.decode(Double.self)
        }
    }

    func wordIndex(at t: Double) -> Int {
        var lo = 0, hi = words.count - 1, ans = -1
        while lo <= hi {
            let mid = (lo + hi) / 2
            if words[mid].start <= t { ans = mid; lo = mid + 1 } else { hi = mid - 1 }
        }
        return ans
    }

    /// Caption chunks of up to `max` words, broken after punctuation.
    func chunks(max: Int = 6) -> [Range<Int>] {
        var out: [Range<Int>] = []
        var start = 0
        for i in words.indices {
            let w = words[i].text
            let ends = w.hasSuffix(".") || w.hasSuffix("?") || w.hasSuffix("!") || w.hasSuffix(",")
            if i - start + 1 >= max || ends || i == words.count - 1 {
                out.append(start..<(i + 1))
                start = i + 1
            }
        }
        return out
    }

    /// Sentences as word ranges.
    func sentences() -> [Range<Int>] {
        var out: [Range<Int>] = []
        var start = 0
        for i in words.indices {
            let w = words[i].text
            if w.hasSuffix(".") || w.hasSuffix("?") || w.hasSuffix("!") || i == words.count - 1 {
                out.append(start..<(i + 1))
                start = i + 1
            }
        }
        return out
    }
}

enum Texts {
    static let all: [String: IdeaText] = {
        guard let url = Bundle.main.url(forResource: "ideas-text", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: IdeaText].self, from: data)) ?? [:]
    }()

    private static var timingCache: [String: Timing] = [:]

    static func timing(_ id: String) -> Timing? {
        if let t = timingCache[id] { return t }
        guard let url = resource(id, "json"), let data = try? Data(contentsOf: url),
              let t = try? JSONDecoder().decode(Timing.self, from: data) else { return nil }
        timingCache[id] = t
        return t
    }

    static func resource(_ name: String, _ ext: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: ext)
            ?? Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "audio")
            ?? Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Resources/audio")
    }

    static func illustration(_ id: String) -> UIImage? { UIImage(named: "illo-\(id)") }
}

/// Plays the narration of the current idea with a quiet music bed underneath.
@MainActor
final class Narrator {
    static let shared = Narrator()

    private var voice: AVAudioPlayer?
    private var music: AVAudioPlayer?
    private(set) var loadedID: String?

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        if let url = Texts.resource("music", "mp3"), let p = try? AVAudioPlayer(contentsOf: url) {
            p.numberOfLoops = -1
            p.volume = 0.14
            p.prepareToPlay()
            music = p
        }
    }

    /// Loads the narration for an idea. Returns false if there is none.
    @discardableResult
    func load(_ id: String) -> Bool {
        if loadedID == id, voice != nil { return true }
        voice?.stop()
        voice = nil
        loadedID = nil
        guard let url = Texts.resource(id, "mp3"), let p = try? AVAudioPlayer(contentsOf: url) else { return false }
        p.enableRate = true
        p.prepareToPlay()
        voice = p
        loadedID = id
        return true
    }

    var duration: Double { voice?.duration ?? 0 }
    var time: Double { voice?.currentTime ?? 0 }
    var isPlaying: Bool { voice?.isPlaying ?? false }

    func play(from progress: Double, rate: Double) {
        guard let v = voice else { return }
        v.rate = Float(rate)
        if progress >= 0.999 { v.currentTime = 0 } else { v.currentTime = progress * v.duration }
        v.play()
        if music?.isPlaying == false { music?.play() }
    }

    func pause() {
        voice?.pause()
        music?.pause()
    }

    func stop() {
        voice?.stop()
        voice = nil
        loadedID = nil
        music?.pause()
    }
}
