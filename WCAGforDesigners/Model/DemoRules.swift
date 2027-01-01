import CoreGraphics
import Foundation

// The rules behind the demos in MoreDemos.swift, with no views in them, so they can be tested.
// A function that changes something returns the words VoiceOver says about it.

// MARK: - 1.1.1 Alt text

struct AltTextRules {
    enum Word: String, CaseIterable {
        case news, ferry, storm, credit

        var chip: String {
            switch self {
            case .news: return "No sailings today"
            case .ferry: return "Ferry at the pier"
            case .storm: return "Stormy sea"
            case .credit: return "Photo by J. Reyes"
            }
        }

        var said: String {
            switch self {
            case .news: return "no sailings today"
            case .ferry: return "ferry tied up at the pier"
            case .storm: return "stormy sea"
            case .credit: return "photo by J. Reyes"
            }
        }
    }

    /// In the order they were tapped.
    private(set) var words: [Word] = []
    private(set) var decorative = false

    var text: String {
        if decorative { return "" }
        if words.isEmpty { return "IMG_2041.jpg" }
        let all = words.map(\.said).joined(separator: ", ")
        return all.prefix(1).uppercased() + all.dropFirst() + "."
    }

    var spoken: String {
        if decorative { return "" }
        return words.isEmpty ? "I M G 2041 dot J P G. Image." : text + " Image."
    }

    var passes: Bool { !decorative && words.contains(.news) }
    var outcome: String { passes ? "Sam stays home, dry." : "Sam sets off for the pier." }

    var hint: String {
        let news = words.contains(.news), ferry = words.contains(.ferry), storm = words.contains(.storm)
        if decorative { return "Skipped. That is right for a pattern or a flourish. This photo carries news." }
        if words.isEmpty { return "That is the file name. It is often what ships when nobody writes the alt text." }
        if news && words.contains(.credit) { return "It does the job. The credit belongs in the caption, not here." }
        if news && words.first != .news { return "It does the job. Put the news first and Sam hears it at once." }
        if news { return "Same news, same moment as everyone else. That is an equivalent." }
        if storm && ferry { return "A true description. It still leaves out what the photo is there to say." }
        if storm { return "Sam knows about the weather, not about the boats." }
        if ferry { return "True, and no help. Sam pictures a calm day out." }
        return "Who took it is not what it says."
    }

    mutating func tap(_ word: Word) -> String {
        decorative = false
        if let i = words.firstIndex(of: word) { words.remove(at: i) } else { words.append(word) }
        return spoken + (passes ? " Passes." : "")
    }

    mutating func tapDecorative() -> String {
        decorative.toggle()
        words = []
        return decorative ? "Nothing is read out." : spoken
    }
}

/// The picture a listener builds from the alt text, as dots in a 162 x 142 space.
struct ListenerDot: Equatable {
    enum Ink { case accent, ink, ochre, rust }
    var x: Double, y: Double, r: Double
    var ink: Ink
}

enum ListenerPicture {
    static let count = 330

    /// Where the dots go for these words. A ferry with no storm gets a calm sea and a sun: the listener fills the gap.
    static func targets(_ rules: AltTextRules) -> [ListenerDot] {
        let words = rules.words
        if rules.decorative { return [] }
        if words.isEmpty || words == [.credit] { return dots(ask, 2.6, .accent) }
        var all: [ListenerDot] = []
        if words.contains(.storm) {
            all += dots(rough, 2.1, .accent) + dots(cloud, 2.3, .ink) + dots(rain, 1.3, .accent)
        } else if words.contains(.ferry) {
            all += dots(calm, 1.8, .accent) + dots(sun, 2.4, .ochre)
        }
        if words.contains(.ferry) { all += dots(ferry, 2.4, .ink) }
        if words.contains(.ferry) || words.contains(.news) { all += dots(pier, 2, .ink) }
        if words.contains(.news) { all += dots(news, 2.6, .rust) }
        return Array(all.prefix(count))
    }

    /// Every dot, part of the way (0 to 1) from where it was. Dots without a target shrink away in place.
    static func moved(_ from: [ListenerDot], to targets: [ListenerDot], progress: Double) -> [ListenerDot] {
        from.enumerated().map { i, a in
            let b = i < targets.count ? targets[i] : ListenerDot(x: a.x, y: a.y, r: 0, ink: a.ink)
            let part = min(1, max(0, progress * 1.5 - Double(i % 25) / 50))
            if part == 1 { return b }
            let eased = 1 - pow(1 - part, 3)
            return ListenerDot(x: a.x + (b.x - a.x) * eased, y: a.y + (b.y - a.y) * eased,
                               r: a.r + (b.r - a.r) * eased, ink: eased > 0.3 ? b.ink : a.ink)
        }
    }

    static func settled(_ targets: [ListenerDot]) -> [ListenerDot] {
        moved(Array(repeating: ListenerDot(x: 80, y: 70, r: 0, ink: .ink), count: count), to: targets, progress: 1)
    }

    private typealias Spot = (x: Double, y: Double)

    private static func dots(_ spots: [Spot], _ r: Double, _ ink: ListenerDot.Ink) -> [ListenerDot] {
        spots.map { ListenerDot(x: $0.x, y: $0.y, r: r, ink: ink) }
    }

    private static func fill(_ inside: (Double, Double) -> Bool) -> [Spot] {
        stride(from: 4.0, through: 138, by: 5.6).flatMap { y in
            stride(from: 4.0, through: 158, by: 5.6).filter { inside($0, y) }.map { Spot($0, y) }
        }
    }

    private static func disc(_ x: Double, _ y: Double, _ cx: Double, _ cy: Double, _ r: Double) -> Bool {
        (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r
    }

    private static let sun = fill { disc($0, $1, 30, 28, 15) }
    private static let cloud = fill { disc($0, $1, 24, 26, 12) || disc($0, $1, 42, 20, 15) || disc($0, $1, 62, 27, 12) }
    private static let calm: [Spot] = [104.0, 115, 126].flatMap { y in (0..<26).map { Spot(6 + Double($0) * 6, y) } }
    private static let rough: [Spot] = [109.0, 124].flatMap { y in
        (0..<38).map { Spot(3 + Double($0) * 4.2, y + 6 * sin(Double($0) * 0.62)) }
    }
    private static let rain: [Spot] = (0..<3).flatMap { r in
        (0..<6).map { i -> Spot in
            let x = 18 + i * 10 - r * 3, y = 48 + r * 8 + (i % 2) * 3
            return Spot(Double(x), Double(y))
        }
    }
    private static let ferry = fill { x, y in
        let hull = y >= 82 && y <= 98 && x >= 18 + (y - 82) * 0.7 && x <= 100 - (y - 82) * 0.5
        let cabin = x >= 34 && x <= 78 && y >= 65 && y < 82
        let funnel = x >= 46 && x <= 57 && y >= 48 && y < 65
        return hull || cabin || funnel
    }
    private static let pier: [Spot] = {
        let deck: [Spot] = [92.0, 97].flatMap { y in (0..<9).map { Spot(108 + Double($0) * 5.8, y) } }
        let legs: [Spot] = [114.0, 137].flatMap { x in [103.0, 109, 115].map { Spot(x, $0) } }
        return deck + legs
    }()
    /// A "no entry" sign on a post.
    private static let news: [Spot] = {
        let ring: [Spot] = (0..<26).map { i in
            let a = Double(i) / 26 * 6.283
            return Spot(130 + 21 * cos(a), 48 + 21 * sin(a))
        }
        let bar: [Spot] = [44.5, 50.5].flatMap { y in (0..<5).map { Spot(119 + Double($0) * 5.5, y) } }
        let post: [Spot] = [75.0, 81, 87].map { Spot(130, $0) }
        return ring + bar + post
    }()
    /// A question mark.
    private static let ask: [Spot] = {
        let hook: [Spot] = (0..<17).map { i in
            let a = -3.05 + Double(i) / 16 * 4.4
            return Spot(80 + 23 * cos(a), 50 + 23 * sin(a))
        }
        let rest: [Spot] = [(80, 78), (80, 85), (80, 92), (80, 108), (77, 105), (83, 105), (77, 111), (83, 111)]
        return hook + rest
    }()
}

// MARK: - 1.2.2 Captions

struct CaptionRules {
    enum Layer: String, CaseIterable {
        case speech, who, sound
        var label: String { self == .sound ? "Sounds" : self == .who ? "Who" : "Speech" }
    }

    struct Cue {
        let start: Double, end: Double
        let text: String
        var who = ""
    }

    struct Line: Equatable {
        var who: String?
        var text: String?
        var plain: String { [who.map { text == nil ? $0 : $0 + ":" }, text].compactMap { $0 }.joined(separator: " ") }
    }

    static let length = 9.0
    /// The moments shown one at a time when motion is reduced.
    static let stills = [0.8, 3.4, 5.6, 8.2]
    static let sounds = [Cue(start: 1.4, end: 7, text: "[wasp buzzing]"), Cue(start: 7, end: 9, text: "[buzzing stops]")]
    static let speech = [Cue(start: 2.6, end: 4.4, text: "Don’t move!", who: "Leila"),
                         Cue(start: 4.9, end: 6.5, text: "Is it gone?", who: "Omar"),
                         Cue(start: 7.3, end: 9, text: "It’s on your hat.", who: "Leila")]

    private(set) var on: Set<Layer> = []

    var passes: Bool { on.count == Layer.allCases.count }

    mutating func toggle(_ layer: Layer) -> String {
        if on.remove(layer) == nil { on.insert(layer) }
        return guess
    }

    func lines(at t: Double) -> [Line] {
        func cue(_ list: [Cue]) -> Cue? { list.first { t >= $0.start && t < $0.end } }
        var out: [Line] = []
        if on.contains(.sound), let c = cue(Self.sounds) { out.append(Line(text: c.text)) }
        if let c = cue(Self.speech), on.contains(.speech) || on.contains(.who) {
            out.append(Line(who: on.contains(.who) ? c.who : nil, text: on.contains(.speech) ? c.text : nil))
        }
        return out
    }

    var guess: String { story.guess }
    var hint: String { story.hint }

    private var story: (guess: String, hint: String) {
        switch (on.contains(.speech), on.contains(.who), on.contains(.sound)) {
        case (true, true, true): return ("There’s a wasp on Omar’s hat, and Leila saw it.", "Now the muted film tells the whole story.")
        case (true, false, true): return ("There’s a wasp. But who said it’s on whose hat?", "Leila is out of shot. Nobody can tell that she is talking.")
        case (true, true, false): return ("Leila has something to say about Omar’s hat.", "Every word is there. The buzzing is not, and it is the reason for all of it.")
        case (false, _, true): return ("A wasp! Is he talking to it?", "His mouth moves, and the words are missing.")
        case (true, false, false): return ("He’s talking to himself about a hat.", "Dialogue alone is subtitles. Captions also carry who speaks and the sounds that matter.")
        case (false, true, false): return ("Leila and Omar take turns. At what?", "Names without the words don’t say much.")
        case (false, false, false): return ("That man loves to dance.", "Play it, then switch on what the captions carry.")
        }
    }
}

// MARK: - 2.5.7 Dragging

struct DraggingRules {
    enum Fix: String, CaseIterable {
        case handle, keys, move
        var label: String { self == .handle ? "Bigger handle" : self == .keys ? "Arrow keys" : "Move button" }
    }

    static let columns = ["To do", "Doing", "Done"]

    private(set) var column = 0
    private(set) var fix: Fix?
    private(set) var tries = 0
    private(set) var traces: [[CGPoint]] = []
    private(set) var taps = 0
    private(set) var armed = false

    var done: Bool { column == 2 }
    var passes: Bool { fix == .move }

    static func shake(_ i: Double, seed: Int) -> CGSize {
        let s = Double(seed)
        return CGSize(width: 11 * sin(i * 1.9 + s) + 6 * sin(i * 4.3 + s * 2), height: 10 * cos(i * 2.3 + s) + 6 * sin(i * 3.7 + s))
    }

    /// How far to the side the card gets before the press slips.
    func slip(columnWidth: CGFloat) -> CGFloat { columnWidth * (column == 0 ? 1.3 : 0.45) }

    /// The nearest column, and never Done.
    func landing(_ dx: CGFloat, columnWidth: CGFloat) -> Int {
        min(1, max(0, Int((CGFloat(column) + dx / columnWidth).rounded())))
    }

    /// One drag, ended by the finger or by the slip.
    mutating func drop(_ trace: [CGPoint], dx: CGFloat, columnWidth: CGFloat) -> String {
        let was = column
        tries += 1
        traces = Array((traces + [trace]).suffix(6))
        column = landing(min(dx, slip(columnWidth: columnWidth)), columnWidth: columnWidth)
        return "The press slipped. Send invoice is \(column == was ? "still" : "now") in \(Self.columns[column])."
    }

    /// The path "Watch a shaky drag" draws.
    func demonstration(columnWidth w: CGFloat) -> [CGPoint] {
        let x0 = (CGFloat(column) + 0.5) * w, end = slip(columnWidth: w)
        return (0...34).map { i in
            let q = Self.shake(Double(i), seed: tries + 1)
            return CGPoint(x: x0 + end * CGFloat(i) / 34 + q.width * 0.8, y: 78 + 14 * sin(Double(i) / 7) + q.height)
        }
    }

    /// A card that is already in Done can't be dragged or moved, so a new design starts again from To do.
    mutating func choose(_ new: Fix) -> String {
        let next = fix == new ? nil : new
        if done { self = DraggingRules() }
        fix = next
        armed = false
        return hint
    }

    /// Move, or Cancel when a place is being chosen.
    mutating func tapMove() -> String? {
        armed.toggle()
        taps = armed ? 1 : 0
        if armed { traces = [] }
        return armed ? "Choose a column." : nil
    }

    mutating func place(_ i: Int) -> String {
        column = i
        armed = false
        taps += 1
        return "Moved to \(Self.columns[i])."
    }

    private var countsTaps: Bool { fix == .move && taps > 0 }
    var score: Int { countsTaps ? taps : tries }
    var scoreText: String {
        let unit = countsTaps ? "tap" : "drag"
        let rest = done ? "and it’s in Done" : countsTaps ? "so far" : column == 1 ? "and it’s stuck in Doing"
            : tries > 0 ? "and it’s back in To do" : "so far"
        return "\(unit)\(score == 1 ? "" : "s"), \(rest)"
    }

    var hint: String {
        switch fix {
        case .move: return done ? "Two taps. Keep the drag as well: it is quick for people who can use it."
            : armed ? "Now tap where it goes." : "Same shaky hand. Tap Move, then a column."
        case .handle: return "Easier to grab. It is still a drag, so try it."
        case .keys: return "Good for 2.1.1, Keyboard. A touch screen has no arrow keys, and 2.5.7 asks for a way by pointer."
        case nil: return tries > 0 ? "This hand can tap. The card only listens to a drag." : "Drag it yourself, or watch one."
        }
    }
}

// MARK: - 3.3.8 Sign in

struct SignInRules {
    enum App { case messages, signIn }
    enum Step { case key, look }
    enum Fix: String, CaseIterable {
        case big, paste, passkey
        var label: String { self == .big ? "Bigger digits" : self == .paste ? "Paste and autofill" : "Passkey" }
    }
    enum Way { case typed, paste, passkey }

    /// Made up.
    static let code = "48192603"
    static let shownCode = "4819 2603"

    private(set) var app = App.signIn
    private(set) var typed = ""
    private(set) var log: [Step] = []
    private(set) var fix: Fix?
    private(set) var signedIn: Way?
    private(set) var wrong = false

    var passes: Bool { fix == .paste || fix == .passkey }

    mutating func open(_ new: App) -> String? {
        guard app != new else { return nil }
        app = new
        if signedIn == nil { log.append(.look) }
        return new == .messages ? "Your sign-in code is \(Self.code.map(String.init).joined(separator: " "))" : nil
    }

    /// A digit, or nil for Delete. Eight digits check themselves.
    mutating func key(_ digit: Int?) -> String {
        wrong = false
        log.append(.key)
        if let digit { typed += String(digit) } else { typed = String(typed.dropLast()) }
        guard typed.count == 8 else { return "\(typed.count) of 8" }
        if typed == Self.code {
            signedIn = .typed
            return "You’re in."
        }
        wrong = true
        typed = ""
        return "That code doesn’t match."
    }

    /// Changing the design starts the attempt again.
    mutating func choose(_ new: Fix) -> String {
        let next = fix == new ? nil : new
        self = SignInRules()
        fix = next
        if next == .big { app = .messages }
        return hint
    }

    mutating func paste() -> String {
        typed = Self.code
        log = [.key]
        signedIn = .paste
        return "Code filled in. You’re in."
    }

    mutating func usePasskey() -> String {
        log = [.key]
        signedIn = .passkey
        return "You’re in."
    }

    var scoreText: String { (log.count == 1 ? "step" : "steps") + (signedIn == nil ? " so far" : " to sign in") }
    var trailText: String {
        let keys = log.filter { $0 == .key }.count
        let looks = log.count - keys
        return "\(keys) key \(keys == 1 ? "tap" : "taps"), \(looks) app \(looks == 1 ? "switch" : "switches")"
    }

    var hint: String {
        switch signedIn {
        case .typed: return "That took \(log.count) steps. This rule counts copying a code by hand as a memory test, even when you manage it."
        case .paste: return "One tap. The field lets the phone fill it in, so there is nothing to carry."
        case .passkey: return "Nothing to remember, copy or solve."
        case nil: break
        }
        switch fix {
        case .paste: return "Now tap the code above the keys."
        case .passkey: return "Now sign in."
        case .big: return "Easier to read. You still carry it over in your head."
        case nil: break
        }
        if wrong { return "That code doesn’t match. Look again, or change the design." }
        return log.isEmpty ? "The code is in Messages. Paste is off." : "Look back as often as you need. Nothing expires here."
    }
}

// MARK: - 4.1.2 Name, role, state

struct NameRoleRules {
    enum Control: CaseIterable {
        case share, leave, camera, microphone
        var name: String {
            switch self {
            case .share: return "Share screen"
            case .leave: return "Leave call"
            case .camera: return "Camera"
            case .microphone: return "Microphone"
            }
        }
        var isSwitch: Bool { self == .camera || self == .microphone }
        var role: String { isSwitch ? "Switch" : "Button" }
    }
    enum Note: String, CaseIterable { case name = "Name", role = "Role", state = "State" }

    private(set) var index: Int?
    private(set) var notes: Set<Note> = []
    private(set) var microphone = true
    private(set) var camera = true
    private(set) var outcome: String?
    private var answer: String?
    private var pressedWrong = false

    var current: Control? { index.map { Control.allCases[$0] } }
    var passes: Bool { notes.count == Note.allCases.count }
    /// The words on the stage.
    var said: String { answer ?? description }

    func isOn(_ c: Control) -> Bool { c == .camera ? camera : microphone }

    private var description: String {
        guard let c = current else { return "Four controls. Find the microphone." }
        var parts = notes.contains(.name) ? [c.name] : []
        parts.append(notes.contains(.role) ? c.role : "Button")
        if notes.contains(.state) && c.isSwitch { parts.append(isOn(c) ? "on" : "off") }
        return ([parts[0]] + parts.dropFirst().map { $0.lowercased() }).joined(separator: ", ") + "."
    }

    mutating func move(_ by: Int) -> String {
        index = index.map { ($0 + by + 4) % 4 } ?? (by > 0 ? 0 : 3)
        answer = nil
        outcome = nil
        return said
    }

    mutating func press() -> String {
        guard let c = current else { return said }
        switch c {
        case .camera: camera.toggle()
        case .microphone: microphone.toggle()
        default: pressedWrong = true
        }
        if c == .camera { pressedWrong = true }
        // Without the state, a switch repeats itself: nothing tells you it worked.
        answer = c.isSwitch && notes.contains(.state) ? (isOn(c) ? "On." : "Off.") : description
        let bark = microphone ? " The dog is still barking." : ""
        switch c {
        case .microphone: outcome = microphone ? "You turned the microphone back on. Woof." : "The microphone is off. Quiet at last."
        case .camera: outcome = "Your camera is \(camera ? "back on" : "off").\(bark)"
        case .leave: outcome = "You left the call, and got pulled back in.\(bark)"
        case .share: outcome = "You shared your screen with everyone.\(bark)"
        }
        return said
    }

    /// Writes a note in the design, or takes it out, and starts the call again.
    mutating func toggle(_ note: Note) -> String {
        if notes.remove(note) == nil { notes.insert(note) }
        microphone = true
        camera = true
        index = nil
        answer = nil
        outcome = nil
        return hint
    }

    var hint: String {
        if !microphone && passes { return "Found, understood, confirmed. Not one pixel of the drawing changed." }
        if !microphone && !notes.contains(.state) { return "You did it. Did anything tell you so? Add the state." }
        if !microphone { return "It’s off, and it said so. Now add what’s missing and try again." }
        if passes { return "Three small notes in the design file. Try the call again." }
        if notes.contains(.name) && !notes.contains(.state) { return "Now you can find it. Is it on or off? Add the state." }
        if pressedWrong { return "The drawing was clear. The code said “button” four times." }
        return "Use the three keys above, the way a screen reader moves."
    }
}
