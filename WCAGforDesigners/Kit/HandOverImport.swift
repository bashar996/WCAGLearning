import Foundation

/// Takes a hand-over into Quarto, once.
public enum HandOverImport {
    /// What came over.
    public struct Summary: Codable, Equatable {
        public var learned: Int
        public var reviewsDue: Int
        public var date: Date
    }

    public enum Result: Equatable {
        case copied(Summary)
        /// A copy was already taken. Nothing changed.
        case alreadyCopied
        /// There is already work here that a copy would overwrite. Nothing changed.
        case workHere
    }

    static let doneKey = "wcagfd-copied-from-old-app"

    /// What was copied, or nil if nothing has been yet.
    public static func done(in defaults: UserDefaults = .standard) -> Summary? {
        defaults.data(forKey: doneKey).flatMap { try? JSONDecoder().decode(Summary.self, from: $0) }
    }

    /// Whether anything here would be lost by copying over it: a lit criterion, a review, an answer or
    /// practice. State that can't be read counts too.
    public static func hasWork(in defaults: UserDefaults = .standard) -> Bool {
        guard let data = defaults.data(forKey: SavedState.key) else { return false }
        guard let saved = try? SavedState.decode(data) else { return true }
        return saved.hasWork
    }

    /// Checks the copy, saves it, reads it back and compares. Only then is it marked as done. If anything
    /// is wrong it throws, and what was here before is still here.
    public static func run(_ copy: HandOver, into defaults: UserDefaults = .standard) throws -> Result {
        guard done(in: defaults) == nil else { return .alreadyCopied }
        guard !hasWork(in: defaults) else { return .workHere }
        let saved = try copy.checked()

        let before = (state: defaults.data(forKey: SavedState.key), track: defaults.string(forKey: SavedState.trackKey))
        defaults.put(copy.state, SavedState.key)
        defaults.put(copy.track, SavedState.trackKey)
        let kept = defaults.data(forKey: SavedState.key)
        guard kept == copy.state, defaults.string(forKey: SavedState.trackKey) == copy.track,
              try kept.map(SavedState.decode) ?? SavedState() == saved
        else {
            defaults.put(before.state, SavedState.key)
            defaults.put(before.track, SavedState.trackKey)
            throw HandOver.Problem.notKept
        }

        let summary = Summary(learned: copy.manifest.learned, reviewsDue: copy.manifest.reviewsDue, date: copy.manifest.date)
        defaults.set(try JSONEncoder().encode(summary), forKey: doneKey)
        return .copied(summary)
    }
}

private extension UserDefaults {
    func put(_ value: Any?, _ key: String) {
        if let value { set(value, forKey: key) } else { removeObject(forKey: key) }
    }
}
