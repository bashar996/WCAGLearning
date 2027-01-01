import SwiftUI

// Five demos with the same three beats: the design fails, the designer changes it, the same task works.
// Their rules and words are in Model/DemoRules.swift, their drawings in MoreDemosArt.swift.

// MARK: - Shared parts

private struct Lead: View {
    let text: String
    var body: some View {
        Text(text).face(.sans, 16, lineHeight: 1.45).foregroundStyle(T.ink).fixedSize(horizontal: false, vertical: true)
    }
}

/// Like `Chip`, with an outline that passes 3:1 and room for a number or a mark before the label.
private struct DemoChip: View {
    let label: String
    var mark = ""
    var number: Int?
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let number {
                    Text("\(number)").font(Fonts.fixed(.sansBold, 12)).foregroundStyle(T.ink)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(T.onInk))
                }
                Text(mark + label).face(on ? .sansBold : .sansMedium, 14)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(on ? T.onInk : T.ink)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(Capsule().fill(on ? T.ink : Color.clear))
            .overlay(Capsule().strokeBorder(on ? T.ink : T.muted, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
        .accessibilityValue(number.map { "Word \($0)" } ?? "")
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

private struct ChipGroup<Content: View>: View {
    let title: String
    var shown = true
    @ViewBuilder var chips: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if shown { Text(title.uppercased()).kicker(size: 12) }
            FlowLayout(spacing: 8, lineSpacing: 8) { chips }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(title)
        }
    }
}

private struct StartOver: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text("Start over").face(.sansBold, 15).underline().foregroundStyle(T.ink).frame(minHeight: 44)
        }
        .buttonStyle(PressStyle())
    }
}

/// `PassPill`, with a dashed outline while it fails.
private struct Verdict: View {
    let ok: Bool
    let text: String
    var body: some View {
        PassPill(ok: ok, text: text)
            .overlay { if !ok { RoundedRectangle(cornerRadius: 13).strokeBorder(T.muted, style: StrokeStyle(lineWidth: 1, dash: [4, 3])) } }
    }
}

/// A big number with its meaning, and the verdict beside it, or under it when they don't fit.
private struct Score: View {
    let number: Int
    let text: String
    let ok: Bool
    let verdict: String
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .bottom, spacing: 12) {
                // Long words wrap here first, so the page doesn't jump between the two forms as they change.
                count.frame(idealWidth: type.isAccessibilitySize ? 220 : 130, maxWidth: .infinity, alignment: .leading)
                Verdict(ok: ok, text: verdict).fixedSize()
            }
            VStack(alignment: .leading, spacing: 8) { count; Verdict(ok: ok, text: verdict) }
        }
    }

    private var count: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(number)").face(.serif, 54).foregroundStyle(T.ink).lineLimit(1).minimumScaleFactor(0.5)
            Text(text).face(.sans, 14).foregroundStyle(T.muted).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(number) \(text)")
    }
}

private extension View {
    func stage(_ radius: CGFloat = 22, fill: Color = T.card) -> some View {
        background(RoundedRectangle(cornerRadius: radius).fill(fill))
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(T.line, lineWidth: 1))
    }
}

/// Words that are drawn in a tight space: they get smaller before they break.
private struct Snug: View {
    let text: String
    let face: Face
    let size: CGFloat
    var lines = 1
    var body: some View {
        Text(text).face(face, size).lineLimit(lines).minimumScaleFactor(0.35)
    }
}

// MARK: - 1.1.1 What gets through

struct AltTextDemo: View {
    let tint: Tint
    @State private var rules = AltTextRules()
    @State private var speaker = Speaker()
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Lead(text: "This photo carries news. Sam can’t see it. Choose the words Sam hears.")

            HStack(alignment: .top, spacing: 10) {
                frame("ON SCREEN") {
                    ScaledArt(size: DemoArt.photoSize, draw: DemoArt.photo)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Photo: a ferry tied up at a pier in a storm. A sign on the pier says No sailings today.")
                        .accessibilityAddTraits(.isImage)
                }
                frame("WHAT SAM PICTURES") {
                    ListenerDots(targets: ListenerPicture.targets(rules), accent: tint).accessibilityHidden(true)
                }
            }

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("A SCREEN READER SAYS").kicker(size: 12)
                    Text(rules.decorative ? "Nothing. It skips the photo." : "“\(rules.text)”")
                        .face(.serif, 20, lineHeight: 1.25).foregroundStyle(T.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: hear) {
                    Image(systemName: "speaker.wave.2").font(.system(size: 18)).foregroundStyle(T.ink)
                        .frame(width: 44, height: 44)
                        .overlay(Circle().strokeBorder(T.muted, lineWidth: 1))
                        .contentShape(Circle())
                }
                .buttonStyle(PressStyle())
                .disabled(rules.decorative)
                .opacity(rules.decorative ? 0.4 : 1)
                .accessibilityLabel("Hear it")
            }

            ChipGroup(title: "Alt text, in the order you tap", shown: false) {
                ForEach(AltTextRules.Word.allCases, id: \.self) { word in
                    let place = rules.words.firstIndex(of: word)
                    DemoChip(label: word.chip, number: place.map { $0 + 1 }, on: place != nil) { change { $0.tap(word) } }
                }
                DemoChip(label: "Decorative: skip it", on: rules.decorative) { change { $0.tapDecorative() } }
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { verdict.fixedSize(); outcome.fixedSize() }
                VStack(alignment: .leading, spacing: 8) { verdict; outcome }
            }
            Para(text: rules.hint, size: 15)
            StartOver { speaker.stop(); rules = AltTextRules() }
        }
        .onDisappear { speaker.stop() }
    }

    private var verdict: some View { Verdict(ok: rules.passes, text: "1.1.1 · says what it’s for") }
    private var outcome: some View { Text(rules.outcome).face(.sansMedium, 14).foregroundStyle(T.ink) }

    private func frame(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            content().stage(18)
            Text(title).kicker(size: 12).fixedSize(horizontal: false, vertical: true)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)     // half a page wide: larger would break "pictures"
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func change(_ edit: (inout AltTextRules) -> String) {
        speaker.stop()
        Spoken.announce(edit(&rules))
    }

    /// With VoiceOver on, VoiceOver says it, so two voices never talk at once.
    private func hear() {
        if voiceOver { Spoken.announce(rules.spoken) } else { Task { await speaker.say(rules.spoken) } }
    }
}

/// The picture in the listener's head. The same dots move from one picture to the next.
private struct ListenerDots: View {
    let targets: [ListenerDot]
    let accent: Tint
    @State private var from: [ListenerDot]
    @State private var to: [ListenerDot]
    @State private var start: Date?
    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    private static let seconds = 0.7

    init(targets: [ListenerDot], accent: Tint) {
        self.targets = targets
        self.accent = accent
        _from = State(initialValue: ListenerPicture.settled(targets))
        _to = State(initialValue: targets)
    }

    var body: some View {
        TimelineView(.animation(paused: start == nil)) { time in
            ScaledArt(size: DemoArt.photoSize) { g in
                for dot in dots(at: time.date) where dot.r > 0.05 {
                    g.fill(Path(ellipseIn: CGRect(x: dot.x - dot.r, y: dot.y - dot.r, width: 2 * dot.r, height: 2 * dot.r)),
                           with: .color(tint(dot.ink).resolved(dark: scheme == .dark)))
                }
            }
        }
        .onChange(of: targets) { _, new in
            let still = store.still || reduceMotion, now = Date()
            from = still ? ListenerPicture.settled(new) : dots(at: now)
            to = new
            start = still ? nil : now
        }
        .task(id: start) {
            guard start != nil else { return }
            try? await Task.sleep(for: .seconds(Self.seconds))
            guard !Task.isCancelled else { return }
            from = ListenerPicture.moved(from, to: to, progress: 1)
            start = nil
        }
    }

    private func dots(at date: Date) -> [ListenerDot] {
        guard let start else { return from }
        return ListenerPicture.moved(from, to: to, progress: min(1, max(0, date.timeIntervalSince(start) / Self.seconds)))
    }

    private func tint(_ ink: ListenerDot.Ink) -> Tint {
        switch ink { case .accent: return accent; case .ink: return .ink; case .ochre: return .ochre; case .rust: return .rust }
    }
}

// MARK: - 1.2.2 Sound off

struct CaptionsDemo: View {
    @State private var rules = CaptionRules()
    /// Where the film is, or where it was when it last started playing.
    @State private var t = CaptionRules.stills[1]
    @State private var startedAt: Date?
    @State private var seen = false
    @State private var still = 1
    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.uiScale) private var scale

    private let black = Color(rgb: 0x14120F)
    private var reduced: Bool { store.still || reduceMotion }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Lead(text: "This film is muted. What is going on?")
            film
            lanes
            VStack(alignment: .leading, spacing: 6) {
                Text("WATCHING WITHOUT SOUND").kicker(size: 12)
                Text(rules.guess).face(.serif, 20, lineHeight: 1.25).foregroundStyle(T.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Verdict(ok: rules.passes, text: "1.2.2 · speech, speaker, sounds")
            Para(text: rules.hint, size: 15)
            StartOver {
                rules = CaptionRules()
                startedAt = nil
                seen = false
                still = 1
                t = CaptionRules.stills[1]
            }
        }
        .task(id: startedAt) {
            guard startedAt != nil else { return }
            try? await Task.sleep(for: .seconds(max(0, CaptionRules.length - t)))
            guard !Task.isCancelled else { return }
            startedAt = nil
            seen = false
            t = CaptionRules.length - 0.01
        }
        .onChange(of: reduced, initial: true) { _, now in
            guard now else { return }
            startedAt = nil
            still = 1
            t = CaptionRules.stills[1]
        }
        .onDisappear { pause() }
    }

    private func time(at date: Date) -> Double {
        guard let startedAt else { return t }
        return min(CaptionRules.length - 0.01, t + max(0, date.timeIntervalSince(startedAt)))
    }

    private func pause() {
        t = time(at: Date())
        startedAt = nil
    }

    private func playOrPause() {
        if startedAt != nil { pause(); return }
        if !seen { t = 0 }
        seen = true
        startedAt = Date()
    }

    private func step(_ by: Int) {
        still = min(3, max(0, still + by))
        t = CaptionRules.stills[still]
        Spoken.announce((["Picture \(still + 1) of 4."] + rules.lines(at: t).map(\.plain)).joined(separator: " "))
    }

    // MARK: Film

    private var film: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: startedAt == nil)) { time in
            let now = self.time(at: time.date)
            ScaledArt(size: DemoArt.filmSize) { DemoArt.film($0, at: now) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("A muted film, 9 seconds. A man in a hat waters a plant, then waves his arms and hops, then freezes on one leg.")
                .accessibilityAddTraits(.isImage)
                .overlay(alignment: .bottomLeading) { captions(rules.lines(at: now)) }
        }
        .overlay(alignment: .bottomTrailing) { controls.padding(10) }
        .stage()
    }

    private func captions(_ lines: [CaptionRules.Line]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(lines.indices, id: \.self) { i in
                caption(lines[i])
                    .padding(.vertical, 4).padding(.horizontal, 10)
                    .background(RoundedRectangle(cornerRadius: 7).fill(black))
                    .accessibilityLabel("Caption: " + lines[i].plain)
            }
        }
        .padding(10)
        .padding(.trailing, reduced ? 106 : 54)
        // The film doesn't grow with the text, so its captions stop growing here.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .minimumScaleFactor(0.6)
    }

    private func caption(_ line: CaptionRules.Line) -> some View {
        let size = type.isAccessibilitySize ? DynamicTypeSize.accessibility1 : type
        let name = Text(line.who.map { line.text == nil ? $0 : $0 + ": " } ?? "")
            .font(Fonts.font(.sansBold, 16, scale: scale, type: size)).foregroundStyle(Color(rgb: 0xF2CC8F))
        return (name + Text(line.text ?? "").foregroundStyle(Color.white)).face(.sansMedium, 16)
    }

    @ViewBuilder private var controls: some View {
        if reduced {
            HStack(spacing: 8) {
                control("chevron.left", "Previous picture") { step(-1) }.disabled(still == 0).opacity(still == 0 ? 0.5 : 1)
                control("chevron.right", "Next picture") { step(1) }.disabled(still == 3).opacity(still == 3 ? 0.5 : 1)
            }
        } else {
            control(startedAt == nil ? "play.fill" : "pause.fill", startedAt == nil ? "Play" : "Pause", playOrPause)
        }
    }

    private func control(_ symbol: String, _ name: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(black))
                .overlay(Circle().strokeBorder(Color.white, lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(name)
    }

    // MARK: What the captions carry

    private var labelWidth: CGFloat { type.isAccessibilitySize ? 140 : 92 * scale }

    private var lanes: some View {
        VStack(spacing: 6) {
            ForEach(CaptionRules.Layer.allCases, id: \.self) { lane($0) }
        }
        .overlay {
            GeometryReader { geo in
                TimelineView(.animation(minimumInterval: 1 / 30, paused: startedAt == nil)) { now in
                    Rectangle().fill(T.rust).frame(width: 2.5)
                        .offset(x: labelWidth + (geo.size.width - labelWidth - 8) * time(at: now.date) / CaptionRules.length)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("What the captions carry")
    }

    private func lane(_ layer: CaptionRules.Layer) -> some View {
        let on = rules.on.contains(layer)
        return Button { Spoken.announce(rules.toggle(layer)) } label: {
            HStack(spacing: 0) {
                Snug(text: (on ? "✓ " : "+ ") + layer.label, face: on ? .sansBold : .sansMedium, size: 14)
                    .foregroundStyle(T.ink)
                    .padding(.leading, 12).padding(.trailing, 4)
                    .frame(width: labelWidth, alignment: .leading)
                GeometryReader { geo in track(layer, on: on, width: geo.size.width) }
                    .padding(.vertical, 9).padding(.trailing, 8)
            }
            .frame(height: 44)
            .background(RoundedRectangle(cornerRadius: 12).fill(T.card))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(on ? T.ink : T.muted, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(layer.label)
        .accessibilityValue(on ? "On" : "Off")
        .accessibilityAddTraits([.isButton, .isToggle])
    }

    private func track(_ layer: CaptionRules.Layer, on: Bool, width: CGFloat) -> some View {
        let cues = layer == .sound ? CaptionRules.sounds : CaptionRules.speech
        let shape = RoundedRectangle(cornerRadius: 6)
        return ZStack(alignment: .leading) {
            Color.clear
            ForEach(cues.indices, id: \.self) { i in
                shape.fill(on ? T.ink : Color.clear)
                    .overlay { if !on { shape.strokeBorder(T.muted, style: StrokeStyle(lineWidth: 1, dash: [4, 3])) } }
                    .overlay {
                        if layer == .who && on {
                            Text(cues[i].who).font(Fonts.fixed(.sansBold, 12)).foregroundStyle(T.onInk).lineLimit(1).minimumScaleFactor(0.6)
                        }
                    }
                    .frame(width: max(0, width * (cues[i].end - cues[i].start) / CaptionRules.length - 2))
                    .offset(x: width * cues[i].start / CaptionRules.length)
            }
        }
    }
}

// MARK: - 2.5.7 A shaky drag

struct DraggingDemo: View {
    /// A drag that is going on.
    private struct Hold {
        var start: CGPoint
        var moves = 0
        var trace: [CGPoint]
        var offset = CGSize.zero
        var tilt = 0.0
        var dx: CGFloat = 0
        var moved = false
    }
    private enum Spot: Hashable { case move, place(Int), startOver }

    let tint: Tint
    @State private var rules = DraggingRules()
    @State private var hold: Hold?
    /// Where the drag that slipped began. Its finger may still be down, so nothing more happens until a new drag.
    @State private var slipped: CGPoint?
    @State private var showing: Task<Void, Never>?
    @State private var width: CGFloat = 334
    @State private var tapDots: [CGPoint] = []
    @State private var finger: (at: CGPoint, when: Date)?
    @State private var dotAdded = Date.distantPast
    @State private var middles: [Spot: CGPoint] = [:]
    @GestureState private var touching = false
    @AccessibilityFocusState private var focus: Spot?
    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var columnWidth: CGFloat { width / 3 }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Lead(text: "Get the invoice to Done. The app adds a shake to your drag, and the press slips.")
            board.zIndex(1)
            Score(number: rules.score, text: rules.scoreText, ok: rules.passes, verdict: "2.5.7 · no drag needed")
            if !rules.done {
                Button("Watch a shaky drag", action: watch).buttonStyle(PillButtonStyle())
            }
            ChipGroup(title: "Add to the card") {
                ForEach(DraggingRules.Fix.allCases, id: \.self) { fix in
                    DemoChip(label: fix.label, on: rules.fix == fix) {
                        letGo()
                        if rules.done { tapDots = [] }
                        Spoken.announce(rules.choose(fix))
                    }
                }
            }
            Para(text: rules.hint, size: 15)
            StartOver { letGo(); rules = DraggingRules(); tapDots = [] }
                .accessibilityFocused($focus, equals: .startOver)
        }
        .onChange(of: touching) { _, now in if !now { lifted() } }
        .onDisappear { letGo() }
    }

    // MARK: Board

    private var board: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(0..<3, id: \.self) { i in
                VStack(spacing: 8) {
                    Snug(text: DraggingRules.columns[i], face: .sansBold, size: 14).foregroundStyle(T.muted)
                    if rules.column == i { card.zIndex(1) }
                    if rules.armed && rules.column != i { here(i) }
                }
                .padding(.horizontal, 6).padding(.vertical, 12)
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 196, alignment: .top)
                .zIndex(rules.column == i ? 1 : 0)
                .accessibilityElement(children: .contain)
                .accessibilityLabel(DraggingRules.columns[i])
            }
        }
        .frame(maxWidth: .infinity)
        // Not `stage()`, which clips: a held card may leave the board.
        .background { lines.stage() }
        .overlay {
            Canvas { g, _ in
                for p in tapDots { g.fill(Path(ellipseIn: CGRect(x: p.x - 8, y: p.y - 8, width: 16, height: 16)), with: .color(tint.color)) }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .coordinateSpace(.named("board"))
    }

    /// The lines between the columns, and the paths of the last drags, under the card.
    private var lines: some View {
        Canvas { g, size in
            for i in 1...2 {
                let x = size.width * CGFloat(i) / 3
                g.stroke(Path { $0.move(to: CGPoint(x: x, y: 0)); $0.addLine(to: CGPoint(x: x, y: size.height)) },
                         with: .color(T.line2), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            for trace in rules.traces + (hold.map { [$0.trace] } ?? []) {
                g.stroke(Path { $0.addLines(trace) }, with: .color(T.rust.opacity(0.8)),
                         style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            }
        }
        .accessibilityHidden(true)
    }

    private var card: some View {
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                Snug(text: "Send\ninvoice", face: .sansBold, size: 15, lines: 2).multilineTextAlignment(.center).foregroundStyle(T.ink)
                    .accessibilityLabel("Send invoice")
                if rules.fix == .handle {
                    VStack(spacing: 4) { ForEach(0..<3, id: \.self) { _ in Capsule().fill(T.ink).frame(width: 36, height: 4) } }
                        .accessibilityHidden(true)
                }
                if rules.fix == .keys {
                    HStack(spacing: 6) { cap("arrow.left"); cap("arrow.right") }.accessibilityHidden(true)
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 66)
            .contentShape(Rectangle())
            .gesture(drag)
            if rules.fix == .move && !rules.done {
                boardButton(.move, name: rules.armed ? "Cancel moving Send invoice" : "Move Send invoice", action: tapMove) {
                    Snug(text: rules.armed ? "Cancel" : "Move", face: .sansBold, size: 15).foregroundStyle(T.onInk)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(RoundedRectangle(cornerRadius: 10).fill(T.ink))
                }
                .padding(4)
            }
        }
        .background(RoundedRectangle(cornerRadius: 14).fill(T.bg))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(T.ink, lineWidth: 1.5))
        .rotationEffect(.degrees(hold?.tilt ?? 0))
        .offset(hold?.offset ?? .zero)
    }

    private func cap(_ symbol: String) -> some View {
        Image(systemName: symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(T.ink)
            .frame(width: 30, height: 28)
            .background(RoundedRectangle(cornerRadius: 6).fill(T.card))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(T.muted, lineWidth: 1))
    }

    private func here(_ i: Int) -> some View {
        // "Here" comes first for the eye, and the name says where.
        boardButton(.place(i), name: "Place in \(DraggingRules.columns[i])") {
            addDot(.place(i))
            Spoken.announce(rules.place(i))
            focus = rules.done ? .startOver : .move
        } label: {
            Snug(text: "Here", face: .sansBold, size: 15).foregroundStyle(T.ink)
                .frame(maxWidth: .infinity, minHeight: 90)
                .background(RoundedRectangle(cornerRadius: 14).strokeBorder(T.ink, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
                .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .accessibilityInputLabels(["Here, \(DraggingRules.columns[i])", "Place in \(DraggingRules.columns[i])"])
    }

    private func boardButton(_ spot: Spot, name: String, action: @escaping () -> Void, @ViewBuilder label: () -> some View) -> some View {
        Button(action: action, label: label)
            .buttonStyle(PressStyle())
            .simultaneousGesture(SpatialTapGesture(coordinateSpace: .named("board")).onEnded { touched($0.location) })
            .onGeometryChange(for: CGPoint.self) { geo in
                let f = geo.frame(in: .named("board"))
                return CGPoint(x: f.midX, y: f.midY)
            } action: { middles[spot] = $0 }
            .accessibilityLabel(name)
            .accessibilityFocused($focus, equals: spot)
    }

    private func tapMove() {
        letGo()
        tapDots = []
        if let words = rules.tapMove() {
            addDot(.move)
            Spoken.announce(words)
            focus = .place(2)
        }
    }

    // A dot marks each tap where the finger was. The tap and the button report in either order.
    // VoiceOver and a keyboard have no finger, so they get the control's middle.
    private func addDot(_ spot: Spot) {
        if let finger, -finger.when.timeIntervalSinceNow < 0.3 {
            tapDots.append(finger.at)
        } else {
            tapDots.append(middles[spot] ?? .zero)
            dotAdded = Date()
        }
        finger = nil
    }

    private func touched(_ p: CGPoint) {
        if -dotAdded.timeIntervalSinceNow < 0.3, !tapDots.isEmpty {
            tapDots[tapDots.count - 1] = p
        } else {
            finger = (p, Date())
        }
    }

    // MARK: Drag

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("board"))
            .updating($touching) { _, touching, _ in touching = true }
            .onChanged { moved($0) }
    }

    private func moved(_ value: DragGesture.Value) {
        // A drag reports no movement first, so a new one counts even from exactly the same point.
        if value.translation == .zero { slipped = nil }
        guard slipped != value.startLocation, showing == nil, !rules.done else { return }
        var h = hold ?? Hold(start: value.startLocation, trace: [value.startLocation])
        h.moves += 1
        let q = DraggingRules.shake(Double(h.moves) * 0.6, seed: rules.tries + 1)
        let limit = rules.slip(columnWidth: columnWidth)
        h.dx = min(value.translation.width, limit)
        let dy = value.translation.height
        h.moved = h.moved || hypot(h.dx, dy) > 8
        h.offset = CGSize(width: h.dx + q.width, height: dy + q.height)
        h.tilt = q.width * 0.3
        h.trace.append(CGPoint(x: h.start.x + h.offset.width, y: h.start.y + h.offset.height))
        if !h.moved { h.offset = .zero; h.tilt = 0 }
        hold = h
        if h.dx >= limit {
            slipped = value.startLocation
            land()
        }
    }

    /// The finger went up, or the system took the touch away.
    private func lifted() {
        slipped = nil
        guard showing == nil, let hold else { return }
        if hold.moved { land() } else { self.hold = nil }
    }

    private func land() {
        guard let h = hold else { return }
        hold = nil
        Spoken.announce(rules.drop(h.trace, dx: h.dx, columnWidth: columnWidth))
    }

    private func letGo() {
        showing?.cancel()
        showing = nil
        hold = nil
    }

    private func watch() {
        guard showing == nil else { return }
        let path = rules.demonstration(columnWidth: columnWidth), end = rules.slip(columnWidth: columnWidth)
        if store.still || reduceMotion {
            Spoken.announce(rules.drop(path, dx: end, columnWidth: columnWidth))
            return
        }
        let start = CGPoint(x: (CGFloat(rules.column) + 0.5) * columnWidth, y: 78)
        showing = Task { @MainActor in
            for i in 1..<path.count {
                let offset = CGSize(width: path[i].x - start.x, height: path[i].y - start.y)
                hold = Hold(start: start, trace: Array(path[...i]), offset: offset, tilt: offset.height * 0.25, dx: end)
                try? await Task.sleep(for: .seconds(1.5 / Double(path.count - 1)))
                if Task.isCancelled { return }
            }
            showing = nil
            land()
        }
    }
}

// MARK: - 3.3.8 The memory test

struct SignInDemo: View {
    let tint: Tint
    @State private var rules = SignInRules()
    @AccessibilityFocusState private var onStartOver: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Lead(text: "Sign in with the code from Messages.")
            phone
            Score(number: rules.log.count, text: rules.scoreText, ok: rules.passes, verdict: "3.3.8 · no memory test")
            trail
            ChipGroup(title: "Change the sign-in") {
                ForEach(SignInRules.Fix.allCases, id: \.self) { fix in
                    DemoChip(label: fix.label, on: rules.fix == fix) { Spoken.announce(rules.choose(fix)) }
                }
            }
            Para(text: rules.hint, size: 15)
            StartOver { rules = SignInRules() }.accessibilityFocused($onStartOver)
        }
    }

    /// A filled dot for a key, an empty square for a change of app.
    private var trail: some View {
        FlowLayout(spacing: 5, lineSpacing: 5) {
            let steps = Array(rules.log.suffix(48))
            ForEach(steps.indices, id: \.self) { i in
                if steps[i] == .key {
                    Circle().fill(tint.color).frame(width: 12, height: 12)
                } else {
                    RoundedRectangle(cornerRadius: 2).strokeBorder(T.rust, lineWidth: 2).frame(width: 12, height: 12)
                }
            }
        }
        .frame(minHeight: 12, alignment: .top)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(rules.trailText)
    }

    private var phone: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) { tab(.messages, "Messages"); tab(.signIn, "Sign in") }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Open app")
                .padding(8)
            Rectangle().fill(T.line).frame(height: 1)
            screen.padding(16).frame(maxWidth: .infinity, minHeight: 308, alignment: .top)
        }
        .stage()
    }

    private func tab(_ app: SignInRules.App, _ name: String) -> some View {
        let on = rules.app == app
        return Button { if let words = rules.open(app) { Spoken.announce(words) } } label: {
            Text(name).face(on ? .sansBold : .sansMedium, 15).foregroundStyle(on ? T.onInk : T.ink)
                .lineLimit(1).minimumScaleFactor(0.5)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)     // so both names shrink alike
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 14).fill(on ? T.ink : Color.clear))
                .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    @ViewBuilder private var screen: some View {
        if rules.app == .messages {
            messages
        } else if rules.signedIn != nil {
            VStack(spacing: 10) {
                Image(systemName: "checkmark").font(.system(size: 36, weight: .semibold)).foregroundStyle(T.green).accessibilityHidden(true)
                Text("You’re in").face(.serif, 30).foregroundStyle(T.ink)
            }
            .frame(maxWidth: .infinity, minHeight: 276)
        } else if rules.fix == .passkey {
            VStack(spacing: 18) {
                Text("Welcome back").face(.serif, 30).foregroundStyle(T.ink).multilineTextAlignment(.center)
                // A drawing of a passkey. Nothing is really checked.
                Button { finish { $0.usePasskey() } } label: { Label("Sign in with Face ID", systemImage: "faceid") }
                    .buttonStyle(PillButtonStyle(fill: T.ink))
            }
            .frame(maxWidth: .infinity, minHeight: 276)
        } else {
            codeEntry
        }
    }

    private var messages: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Your sign-in code is").face(.sans, 16).foregroundStyle(T.ink)
                Text(SignInRules.shownCode).face(.serif, rules.fix == .big ? 46 : 30).foregroundStyle(T.ink)
                    .lineLimit(1).minimumScaleFactor(0.4)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 18).fill(T.bg))
            .accessibilityElement(children: .combine)
            Text(rules.fix == .paste ? "The phone can fill this in." : "Copy is off for this code.")
                .face(.sans, 14).foregroundStyle(T.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var codeEntry: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Enter the 8-digit code").face(.sansMedium, 15).foregroundStyle(T.ink)
            boxes
            if rules.fix == .paste {
                Button { finish { $0.paste() } } label: {
                    HStack(spacing: 8) {
                        Snug(text: "From Messages", face: .sans, size: 14)
                        Spacer(minLength: 0)
                        Snug(text: SignInRules.shownCode, face: .sansBold, size: 17)
                    }
                    .foregroundStyle(T.ink)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
                    .background(RoundedRectangle(cornerRadius: 12).fill(T.bg))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(T.ink, lineWidth: 1.5))
                    .contentShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(PressStyle())
            } else if rules.wrong {
                Text("✕ That code doesn’t match").face(.sansBold, 14).foregroundStyle(T.rust).accessibilityLabel("That code doesn’t match")
            }
            keypad
        }
    }

    private var boxes: some View {
        let digits = rules.typed.map(String.init)
        return HStack(spacing: 5) {
            ForEach(0..<8, id: \.self) { i in
                if i == 4 { Color.clear.frame(width: 4, height: 1) }
                Snug(text: i < digits.count ? digits[i] : " ", face: .serif, size: 24).foregroundStyle(T.ink)
                    .frame(maxWidth: .infinity).frame(height: 44)
                    .background(RoundedRectangle(cornerRadius: 8).fill(T.bg))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(i == digits.count ? T.ink : T.muted, lineWidth: i == digits.count ? 2 : 1))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Code field, \(digits.count) of 8 digits typed")
    }

    private var keypad: some View {
        VStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 6) { ForEach(1..<4, id: \.self) { key(row * 3 + $0) } }
            }
            HStack(spacing: 6) { Color.clear.frame(maxWidth: .infinity, maxHeight: 46); key(0); key(nil) }
        }
    }

    private func key(_ digit: Int?) -> some View {
        Button {
            Spoken.announce(rules.key(digit))
            if rules.signedIn != nil { onStartOver = true }
        } label: {
            // Delete is as tall as the digits beside it.
            Snug(text: "\(digit ?? 0)", face: .sansMedium, size: 20).opacity(digit == nil ? 0 : 1)
                .overlay { if digit == nil { Image(systemName: "delete.left").font(.system(size: 20)).fixedSize() } }
            .foregroundStyle(T.ink)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(RoundedRectangle(cornerRadius: 12).fill(T.bg))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(T.line2, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(digit.map(String.init) ?? "Delete")
    }

    private func finish(_ way: (inout SignInRules) -> String) {
        Spoken.announce(way(&rules))
        onStartOver = true
    }
}

// MARK: - 4.1.2 Lights out

struct NameRoleDemo: View {
    @State private var rules = NameRoleRules()
    @State private var lights = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Lead(text: "Your dog is barking on a call. Switch off the microphone.")
            stage
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { keys }
                VStack(spacing: 8) { keys }
            }
            if let outcome = rules.outcome {
                VStack(alignment: .leading, spacing: 6) {
                    Text("WHAT HAPPENED").kicker(size: 12)
                    Text(outcome).face(.sansMedium, 16).foregroundStyle(T.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
            ChipGroup(title: "Write it in the design") {
                ForEach(NameRoleRules.Note.allCases, id: \.self) { note in
                    let on = rules.notes.contains(note)
                    DemoChip(label: note.rawValue, mark: on ? "✓ " : "+ ", on: on) { Spoken.announce(rules.toggle(note)) }
                }
            }
            Verdict(ok: rules.passes, text: "4.1.2 · name, role, state")
            Para(text: rules.hint, size: 15)
            StartOver { rules = NameRoleRules(); lights = false }
        }
    }

    // MARK: Stage

    private var stage: some View {
        VStack(alignment: .leading, spacing: 12) {
            if lights { lit } else { dark }
            Spacer(minLength: 0)
            HStack {
                if !lights, let i = rules.index { Text("\(i + 1) of 4").face(.sans, 14).foregroundStyle(Color(rgb: 0xCFC8BA)) }
                Spacer(minLength: 0)
                lamp
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 212, alignment: .topLeading)
        .stage(fill: lights ? T.card : Color(rgb: 0x0B0A09))
    }

    private var dark: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("A SCREEN READER SAYS").kicker(Color(rgb: 0xCFC8BA), size: 12)
            Text(rules.said).face(.serif, 34).foregroundStyle(Color.white).fixedSize(horizontal: false, vertical: true)
                // Already large: any bigger and "microphone" breaks in the middle.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
        .accessibilityElement(children: .combine)
    }

    private var lit: some View {
        VStack(spacing: 12) {
            ScaledArt(size: DemoArt.callSize) { DemoArt.call($0, smiling: !rules.microphone) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Three people on a call, \(rules.microphone ? "frowning at the noise" : "smiling")")
                .accessibilityAddTraits(.isImage)
            let all = NameRoleRules.Control.allCases
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 2) { ForEach(all, id: \.self) { control($0) } }
                VStack(spacing: 10) {
                    HStack(alignment: .top, spacing: 2) { control(all[0]); control(all[1]) }
                    HStack(alignment: .top, spacing: 2) { control(all[2]); control(all[3]) }
                }
            }
        }
    }

    private func control(_ c: NameRoleRules.Control) -> some View {
        let off = c.isSwitch && !rules.isOn(c)
        let name = rules.notes.contains(.name), role = rules.notes.contains(.role), state = rules.notes.contains(.state)
        return VStack(spacing: 4) {
            Image(systemName: symbol(c)).font(.system(size: 20, weight: .medium))
                .foregroundStyle(c == .leave ? Color.white : off ? T.onInk : T.ink)
                .frame(width: 48, height: 48)
                .background(Circle().fill(c == .leave ? Color(rgb: 0xB23A22) : off ? T.ink : T.bg))
                .overlay(Circle().strokeBorder(c == .leave ? Color.clear : T.muted, lineWidth: 1))
                .padding(4)
                .overlay { if rules.current == c { Circle().strokeBorder(T.ink, lineWidth: 2.5) } }
            Group {
                Text(name ? c.name.replacingOccurrences(of: " ", with: "\n") : "no name")
                    .face(name ? .sansBold : .sans, 12).foregroundStyle(name ? T.ink : T.rust)
                Text((role ? c.role : "Button").lowercased()).face(.sans, 12).foregroundStyle(T.ink)
                if c.isSwitch {
                    Text(state ? (rules.isOn(c) ? "on" : "off") : "no state").face(.sans, 12).foregroundStyle(state ? T.ink : T.rust)
                }
            }
            .multilineTextAlignment(.center)
            .fixedSize()
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)     // two across: larger would cut off "Microphone"
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func symbol(_ c: NameRoleRules.Control) -> String {
        switch c {
        case .share: return "square.and.arrow.up"
        case .leave: return "phone.down.fill"
        case .camera: return rules.camera ? "video" : "video.slash"
        case .microphone: return rules.microphone ? "mic" : "mic.slash"
        }
    }

    private var lamp: some View {
        Button { lights.toggle() } label: {
            HStack(spacing: 6) {
                Image(systemName: lights ? "lightbulb.fill" : "lightbulb").accessibilityHidden(true)
                Text("Lights").face(.sansBold, 14)
            }
            .foregroundStyle(lights ? T.ink : Color.white)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .overlay(Capsule().strokeBorder(lights ? T.muted : Color.white, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Lights")
        .accessibilityValue(lights ? "On" : "Off")
        .accessibilityAddTraits([.isButton, .isToggle])
    }

    // MARK: Keys

    @ViewBuilder private var keys: some View {
        key("Previous", before: "chevron.left") { Spoken.announce(rules.move(-1)) }
        key("Press", solid: true) { Spoken.announce(rules.press()) }
            .disabled(rules.index == nil)
            .opacity(rules.index == nil ? 0.4 : 1)
        key("Next", after: "chevron.right") { Spoken.announce(rules.move(1)) }
    }

    private func key(_ name: String, before: String? = nil, after: String? = nil, solid: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let before { Image(systemName: before).accessibilityHidden(true) }
                Text(name).face(.sansBold, 15).fixedSize()
                if let after { Image(systemName: after).accessibilityHidden(true) }
            }
            .foregroundStyle(solid ? T.onInk : T.ink)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(RoundedRectangle(cornerRadius: 16).fill(solid ? T.ink : T.card))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(solid ? T.ink : T.muted, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(name)
    }
}
