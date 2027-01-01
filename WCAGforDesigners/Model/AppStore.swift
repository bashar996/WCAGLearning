import SwiftUI
import Observation

enum AppTab: String, CaseIterable, Codable, Hashable {
    case today, learn, practice, you

    var label: String {
        switch self { case .today: return "Today"; case .learn: return "Learn"; case .practice: return "Practice"; case .you: return "You" }
    }
    var symbol: String {
        switch self { case .today: return "sun.max"; case .learn: return "book"; case .practice: return "target"; case .you: return "person" }
    }
}

enum Route: Hashable {
    case principle(Int)
    case criterion(String)
}

enum PlacementStep { case track, welcome, role, quiz, result }

enum PracticeMode: String, Codable { case review, name, role }

struct ReviewState: Codable, Equatable {
    var stage: Int
    var due: Date
}

struct PracticeProgress: Codable, Equatable {
    var index: Int = 0
    var answers: [Int] = []
}

struct Account: Codable, Equatable {
    var name: String
    var email: String
    var via: String
    var links: [String: Bool]

    init(name: String, email: String, via: String, links: [String: Bool]) {
        self.name = name
        self.email = email
        self.via = via
        self.links = links
    }

    /// Only the name is required: some versions save a name with no email or sign-in. Without this, such
    /// a save would fail to read as a whole, and the progress in it would be lost.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        email = try c.decodeIfPresent(String.self, forKey: .email) ?? ""
        via = try c.decodeIfPresent(String.self, forKey: .via) ?? "Email"
        links = try c.decodeIfPresent([String: Bool].self, forKey: .links) ?? [:]
    }

    var initials: String {
        let parts = name.trimmingCharacters(in: .whitespaces).split(whereSeparator: \.isWhitespace)
        let s = parts.prefix(2).compactMap { $0.first.map(String.init) }.joined()
        return s.isEmpty ? "?" : s.uppercased()
    }
}

/// Everything that survives a relaunch.
struct SavedState: Codable, Equatable {
    static let key = "wcagfd-state-v1"
    static let trackKey = "wcagfd-track"
    /// Where a state that can't be read is kept, untouched, before anything new is saved over it.
    static let unreadKey = "wcagfd-state-v1-unread"

    var onboarded = false
    var role = "Mid"
    var level = "Working"
    var path = "first10"
    var learned: [String: Date] = [:]
    var reviews: [String: ReviewState] = [:]
    var quick: [String: Int] = [:]
    var practiceMode: PracticeMode = .name
    var practice: [String: PracticeProgress] = [:]
    var reviewList: [String] = []
    var textScale: Double = 1
    var still = false
    var noParticles = false
    var mirror = false
    var theme: ThemeChoice = .auto
    var account: Account?

    static func decode(_ data: Data) throws -> SavedState { try JSONDecoder().decode(SavedState.self, from: data) }

    /// Learned criteria whose review date has passed, in WCAG order. On the Cognitive track, only its 23.
    func due(on track: Track, at now: Date) -> [String] { Self.due(learned: learned, reviews: reviews, on: track, at: now) }

    static func due(learned: [String: Date], reviews: [String: ReviewState], on track: Track, at now: Date) -> [String] {
        WCAG.order.filter { n in
            guard learned[n] != nil, let r = reviews[n] else { return false }
            if track == .cognitive && !Library.cognitive.contains(n) { return false }
            return r.due <= now
        }
    }

    var hasWork: Bool {
        !learned.isEmpty || !reviews.isEmpty || !quick.isEmpty || practice.values.contains { !$0.answers.isEmpty }
    }
}

extension Track {
    /// The track from its saved name; the full course when none was chosen.
    init(saved: String?) { self = Track(rawValue: saved ?? "") ?? .full }
}

@Observable
final class AppStore {
    // MARK: Persisted
    var onboarded: Bool
    var role: String
    var level: String
    var pathID: String
    var learned: [String: Date]
    var reviews: [String: ReviewState]
    var quick: [String: Int]
    var practiceMode: PracticeMode
    var practice: [String: PracticeProgress]
    var reviewList: [String]
    var textScale: Double
    var still: Bool
    var noParticles: Bool
    var mirror: Bool
    var theme: ThemeChoice
    var account: Account?
    /// Saved under its own key so the existing progress record is untouched. Defaults to the full course.
    var track: Track

    // MARK: Session
    var tab: AppTab = .today
    var stacks: [AppTab: [Route]] = [:]
    var showPlacement: Bool
    var placementStep: PlacementStep = .welcome
    var diagIndex = 0
    var diagAnswers: [Int] = []
    var depthOverride: Depth?
    var toast: String?
    var now = Date()

    // Demo state, kept per session like the prototype.
    var contrastGray = 170
    var cvd = "none"
    var shapes = false
    var targetSize: Double = 24
    var demoReduced = false

    @ObservationIgnored private let defaults: UserDefaults
    /// Called after every save, once it is stored.
    @ObservationIgnored var onSave: (() -> Void)?
    @ObservationIgnored private var toastTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let s = Self.read(defaults)
        onboarded = s.onboarded
        role = s.role
        level = s.level
        pathID = s.path
        learned = s.learned
        reviews = s.reviews
        quick = s.quick
        practiceMode = s.practiceMode
        practice = s.practice
        reviewList = s.reviewList
        textScale = s.textScale
        still = s.still
        noParticles = s.noParticles
        mirror = s.mirror
        theme = s.theme
        account = s.account
        showPlacement = !s.onboarded
        track = Track(saved: defaults.string(forKey: SavedState.trackKey))
        // New people choose a track first, then placement runs as before.
        placementStep = s.onboarded ? .welcome : .track
    }

    private static func read(_ defaults: UserDefaults) -> SavedState {
        guard let data = defaults.data(forKey: SavedState.key) else { return SavedState() }
        if let decoded = try? SavedState.decode(data) { return decoded }
        // The next save would replace it: keep it aside first.
        if defaults.data(forKey: SavedState.unreadKey) == nil { defaults.set(data, forKey: SavedState.unreadKey) }
        return SavedState()
    }

    /// Everything that is saved, as it is now.
    var saved: SavedState {
        SavedState(onboarded: onboarded, role: role, level: level, path: pathID, learned: learned, reviews: reviews,
                      quick: quick, practiceMode: practiceMode, practice: practice, reviewList: reviewList,
                      textScale: textScale, still: still, noParticles: noParticles, mirror: mirror, theme: theme,
                      account: account)
    }

    func save() {
        if let data = try? JSONEncoder().encode(saved) { defaults.set(data, forKey: SavedState.key) }
        onSave?()
    }

    // MARK: Save a copy, bring one back

    /// What counts as progress: a saved copy is out of date once any of it changes. Settings don't count.
    struct Progress: Equatable {
        var learned: [String: Date]
        var reviews: [String: ReviewState]
        var quick: [String: Int]
        var practice: [String: PracticeProgress]
    }

    private var progressNow: Progress { Progress(learned: learned, reviews: reviews, quick: quick, practice: practice) }

    /// The progress in the last copy saved since the app opened.
    private var copied: Progress?

    /// True from a real save until progress changes.
    var isCopied: Bool { copied == progressNow }

    /// A copy of what is stored, and the call to make once it is really saved somewhere.
    func makeCopy() throws -> (copy: HandOver, wasSaved: () -> Void) {
        let progress = progressNow
        return (try HandOver(reading: defaults), { [weak self] in self?.copied = progress })
    }

    /// Puts a copy in place of what is here and shows it in You. Returns false, with nothing changed, if there
    /// is progress here and `replacing` is false. Throws, with nothing changed, if the copy isn't good.
    func bringBack(_ copy: HandOver, replacing: Bool = false) throws -> Bool {
        guard case .copied = try HandOverImport.bringBack(copy, replacing: replacing, into: defaults) else { return false }
        reload()
        return true
    }

    /// Reads everything again after a copy was brought back, and starts the session afresh in You.
    private func reload() {
        let s = Self.read(defaults)
        onboarded = true // Someone who has been here before skips placement.
        role = s.role
        level = s.level
        pathID = s.path
        learned = s.learned
        reviews = s.reviews
        quick = s.quick
        practiceMode = s.practiceMode
        practice = s.practice
        reviewList = s.reviewList
        textScale = s.textScale
        still = s.still
        noParticles = s.noParticles
        mirror = s.mirror
        theme = s.theme
        account = s.account
        track = Track(saved: defaults.string(forKey: SavedState.trackKey))

        copied = nil
        depthOverride = nil
        diagIndex = 0
        diagAnswers = []
        now = Date()
        stacks = [:]
        tab = .you
        placementStep = .welcome
        showPlacement = false
        if s.onboarded { onSave?() } else { save() }
    }

    // MARK: Derived

    /// On the Cognitive track, Today's lesson and the path list follow the track. `pathID` is kept for the full course.
    var path: LearningPath { track == .cognitive ? Library.cognitive.path : WCAG.path(pathID) }
    var onCognitive: Bool { track == .cognitive }

    /// The Cognitive group a criterion belongs to, but only while the Cognitive track is on.
    func cognitiveGroup(_ num: String) -> CognitiveGroup? { onCognitive ? Library.cognitive.group(of: num) : nil }
    var learnedCount: Int { learned.count }
    func isLearned(_ num: String) -> Bool { learned[num] != nil }

    /// Learned criteria whose next review date has passed, in WCAG order.
    /// On the Cognitive track, refreshers come only from its 23 criteria; the rest keep their schedule for later.
    var due: [String] { SavedState.due(learned: learned, reviews: reviews, on: track, at: now) }

    var defaultDepth: Depth { WCAG.defaultDepth(level: level, role: role) }
    var depth: Depth { depthOverride ?? defaultDepth }
    var recommendedPathID: String { WCAG.recommendedPath(level: level, role: role) }
    var roleTask: RoleTask { Library.roleTasks[role] ?? Library.roleTasks["Mid"]! }

    /// Today's lesson: the first unlearned criterion on your path that has a full lesson, else the first unlearned one.
    var featured: Criterion {
        let list = path.list
        let n = list.first { !isLearned($0) && Library.lessons[$0] != nil } ?? list.first { !isLearned($0) } ?? list[0]
        return WCAG.criterion(n)
    }

    // MARK: Navigation

    var currentStack: [Route] { stacks[tab] ?? [] }

    func open(_ r: Route) { stacks[tab, default: []].append(r) }

    func openCriterion(_ num: String) { open(.criterion(num)) }

    /// Previous / next inside a lesson replaces the page rather than stacking up history.
    func replaceCriterion(_ num: String) {
        var s = stacks[tab] ?? []
        if case .criterion? = s.last { s.removeLast() }
        s.append(.criterion(num))
        stacks[tab] = s
    }

    func stackBinding(_ t: AppTab) -> Binding<[Route]> {
        Binding(get: { self.stacks[t] ?? [] }, set: { self.stacks[t] = $0 })
    }

    // MARK: Toast

    /// Shows a short message and says it to VoiceOver, or says `spoken` when there is more to tell.
    /// Said here, not when the message appears on screen, so a second one straight after the first is said too.
    func say(_ msg: String, spoken: String? = nil) {
        Spoken.announce(spoken ?? msg)
        toastTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { toast = msg }
        toastTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.2)) { self?.toast = nil }
        }
    }

    // MARK: Learning

    func setLearned(_ num: String, _ on: Bool) {
        if on {
            guard learned[num] == nil else { return }
            learned[num] = Date()
            // First review a day after learning, then 3, 7, 21 and 60 days.
            reviews[num] = ReviewState(stage: 0, due: Self.days(Library.reviewIntervals[0]))
        } else {
            learned[num] = nil
            reviews[num] = nil
        }
        save()
    }

    func toggleLearned(_ num: String) {
        let was = isLearned(num)
        setLearned(num, !was)
        if !was { say("\(num) lit up on your map.") }
    }

    func answerQuick(_ num: String, _ i: Int) {
        guard quick[num] == nil, let lesson = Library.lessons[num] else { return }
        quick[num] = i
        let result = Self.quickResult(lesson.quiz, num: num, picked: i)
        if i == lesson.quiz.answer {
            setLearned(num, true)
            say("Correct — \(num) is now lit on your map.", spoken: result)
        } else {
            Spoken.announce(result)
        }
        save()
    }

    /// The result of a quick check, as VoiceOver says it.
    static func quickResult(_ quiz: Quiz, num: String, picked: Int) -> String {
        picked == quiz.answer ? "Correct. \(quiz.why) \(num) is now lit on your map."
            : "Not quite. The answer is: \(quiz.options[quiz.answer]). \(quiz.why)"
    }

    static func days(_ n: Int) -> Date { Date().addingTimeInterval(Double(n) * 86_400) }

    // MARK: Placement

    func beginPlacement() { placementStep = .role }

    func skipPlacement() {
        onboarded = true
        showPlacement = false
        placementStep = .welcome
        save()
    }

    func pickRole(_ r: String) {
        role = r
        diagIndex = 0
        diagAnswers = []
        placementStep = .quiz
    }

    func answerDiag(_ i: Int) {
        diagAnswers.append(i)
        if diagAnswers.count < Library.diagnostic.count {
            diagIndex += 1
            return
        }
        let score = zip(diagAnswers, Library.diagnostic).filter { $0.0 == $0.1.answer }.count
        level = score <= 2 ? "New" : score <= 4 ? "Working" : "Fluent"
        pathID = WCAG.recommendedPath(level: level, role: role)
        depthOverride = nil
        placementStep = .result
        save()
    }

    func finishPlacement() {
        onboarded = true
        showPlacement = false
        placementStep = .welcome
        tab = .today
        save()
    }

    func retakePlacement() {
        placementStep = .welcome
        showPlacement = true
    }

    // MARK: Tracks

    /// First step of onboarding.
    func chooseTrack(_ t: Track) {
        setTrackValue(t)
        placementStep = .welcome
    }

    /// Switching later, from You. Progress is shared, so nothing is lost either way.
    func switchTrack(_ t: Track) {
        guard t != track else { return }
        setTrackValue(t)
        stacks[.today] = []
        say(t == .cognitive ? "Cognitive track is on. Today follows its 23 criteria." : "Full WCAG track is on. Today follows your path.")
    }

    private func setTrackValue(_ t: Track) {
        track = t
        defaults.set(t.rawValue, forKey: SavedState.trackKey)
        onSave?()
    }

    // MARK: Paths and scope

    func choosePath(_ id: String) {
        pathID = id
        stacks[.today] = []
        tab = .today
        // A full-course path only shows on Today on the full track, so choosing one switches back to it.
        let wasCognitive = onCognitive
        if wasCognitive { setTrackValue(.full) }
        say("\(WCAG.path(id).name) is now your path." + (wasCognitive ? " Full WCAG track is on." : ""))
        save()
    }

    func setRole(_ r: String) {
        role = r
        depthOverride = nil
        save()
    }

    // MARK: Practice

    struct PracticeItem {
        let text: String
        let options: [(num: String, title: String, tint: Tint?)]
        let answer: Int
        let why: String
        let criterion: String
    }

    var practiceKey: String { practiceMode == .role ? role : practiceMode.rawValue }

    var practiceItems: [PracticeItem] {
        func opt(_ n: String) -> (num: String, title: String, tint: Tint?) {
            let c = WCAG.criterion(n)
            return (n, c.title, c.principle.tint)
        }
        switch practiceMode {
        case .name:
            return Library.scenarios.map {
                PracticeItem(text: $0.text, options: $0.options.map(opt), answer: $0.answer, why: $0.why, criterion: $0.options[$0.answer])
            }
        case .review:
            return reviewList.map { n in
                // Same distractor recipe as the prototype: two siblings from the same principle.
                // On the Cognitive track the siblings come from the same Cognitive group instead.
                let x = WCAG.criterion(n)
                let pool: [String]
                if let g = cognitiveGroup(n) {
                    pool = g.list.filter { $0 != n }
                } else {
                    pool = WCAG.criteria(in: x.principle).map(\.num).filter { $0 != n }
                }
                let i1 = x.seed % pool.count
                var i2 = (i1 + 5) % pool.count
                if i2 == i1 { i2 = (i1 + 1) % pool.count }
                var o = [pool[i1], pool[i2]]
                let pos = x.seed % 3
                o.insert(n, at: pos)
                return PracticeItem(text: x.summary, options: o.map(opt), answer: pos, why: "", criterion: n)
            }
        case .role:
            return roleTask.questions.map { q in
                PracticeItem(text: q.text,
                             options: q.options.enumerated().map { (num: ["A", "B", "C"][$0.offset], title: $0.element, tint: Tint?.none) },
                             answer: q.answer, why: q.why, criterion: q.criterion)
            }
        }
    }

    var progress: PracticeProgress { practice[practiceKey] ?? PracticeProgress() }

    func setPracticeMode(_ m: PracticeMode) {
        if m == .review {
            let r = practice[PracticeMode.review.rawValue]
            let midway = r.map { !$0.answers.isEmpty && $0.index < reviewList.count } ?? false
            if !midway {
                reviewList = due
                practice[PracticeMode.review.rawValue] = PracticeProgress()
            }
        }
        practiceMode = m
        save()
    }

    func startReview() {
        setPracticeMode(.review)
        stacks[.practice] = []
        tab = .practice
    }

    func answerPractice(_ i: Int) {
        let items = practiceItems
        var p = progress
        guard p.index < items.count, p.answers.count == p.index else { return }
        p.answers.append(i)
        practice[practiceKey] = p
        let item = items[p.index]
        if practiceMode == .review {
            let n = item.criterion
            let stage = reviews[n]?.stage ?? 0
            if i == item.answer {
                let next = min(stage + 1, Library.reviewIntervals.count - 1)
                reviews[n] = ReviewState(stage: stage + 1, due: Self.days(Library.reviewIntervals[next]))
            } else {
                reviews[n] = ReviewState(stage: 0, due: Self.days(1))
            }
        }
        save()
    }

    func nextPractice() {
        var p = progress
        p.index += 1
        practice[practiceKey] = p
        save()
    }

    func restartPractice() {
        if practiceMode == .review {
            now = Date()
            if due.isEmpty {
                tab = .today
            } else {
                reviewList = due
                practice[PracticeMode.review.rawValue] = PracticeProgress()
            }
        } else {
            practice[practiceKey] = PracticeProgress()
        }
        save()
    }

    /// Spaced-review interval shown after a correct recall.
    func nextReviewDays(for n: String) -> Int {
        let stage = reviews[n]?.stage ?? 1
        return Library.reviewIntervals[min(max(stage, 1), Library.reviewIntervals.count - 1)]
    }

    // MARK: Settings

    func setTheme(_ t: ThemeChoice) { theme = t; save() }
    func setTextScale(_ v: Double) { textScale = v; save() }
    func toggleStill() { still.toggle(); save() }
    func toggleNoParticles() { noParticles.toggle(); save() }
    func toggleMirror() { mirror.toggle(); save() }

    // MARK: Account (local only for now)

    func signIn(name: String, email: String, via: String) {
        account = Account(name: name, email: email, via: via, links: via == "Email" ? [:] : [via: true])
        save()
    }

    func updateAccount(_ change: (inout Account) -> Void) {
        guard var a = account else { return }
        change(&a)
        account = a
        save()
    }

    func signOut() {
        account = nil
        save()
    }

    func refreshClock() { now = Date() }
}
