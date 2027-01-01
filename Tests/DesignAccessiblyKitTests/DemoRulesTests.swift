import SwiftUI
import XCTest
@testable import DesignAccessiblyKit

final class DemoRulesTests: XCTestCase {
    // MARK: 1.1.1

    func testAltText() {
        var s = AltTextRules()
        XCTAssertEqual(s.text, "IMG_2041.jpg")
        XCTAssertEqual(s.spoken, "I M G 2041 dot J P G. Image.")
        XCTAssertFalse(s.passes)

        XCTAssertEqual(s.tap(.ferry), "Ferry tied up at the pier. Image.")
        XCTAssertEqual(s.tap(.news), "Ferry tied up at the pier, no sailings today. Image. Passes.")
        XCTAssertEqual(s.hint, "It does the job. Put the news first and Sam hears it at once.")

        _ = s.tap(.ferry)
        XCTAssertEqual(s.words, [.news])
        XCTAssertTrue(s.passes)

        XCTAssertEqual(s.tapDecorative(), "Nothing is read out.")
        XCTAssertFalse(s.passes)
        XCTAssertEqual(s.spoken, "")
        XCTAssertTrue(s.words.isEmpty)
    }

    func testListenerPicture() {
        var s = AltTextRules()
        _ = s.tap(.ferry)
        XCTAssertTrue(ListenerPicture.targets(s).contains { $0.ink == .ochre }, "a ferry alone gets a sun")
        _ = s.tap(.storm)
        XCTAssertFalse(ListenerPicture.targets(s).contains { $0.ink == .ochre })
        _ = s.tap(.news)
        let all = ListenerPicture.targets(s)
        XCTAssertLessThanOrEqual(all.count, ListenerPicture.count)
        XCTAssertEqual(all.filter { $0.ink == .rust }.count, 39, "the sign is whole, even with every shape on")

        let from = ListenerPicture.settled([])
        XCTAssertEqual(ListenerPicture.moved(from, to: all, progress: 0), from)
        XCTAssertEqual(Array(ListenerPicture.moved(from, to: all, progress: 1).prefix(all.count)), all)
    }

    // MARK: 1.2.2

    func testCaptions() {
        var s = CaptionRules()
        XCTAssertTrue(s.lines(at: 3.2).isEmpty)
        _ = s.toggle(.speech)
        XCTAssertEqual(s.toggle(.sound), "There’s a wasp. But who said it’s on whose hat?")
        XCTAssertFalse(s.passes)
        _ = s.toggle(.who)
        XCTAssertTrue(s.passes)
        XCTAssertEqual(s.lines(at: 3.2).map(\.plain), ["[wasp buzzing]", "Leila: Don’t move!"])
        _ = s.toggle(.speech)
        XCTAssertEqual(s.lines(at: 3.2).map(\.plain), ["[wasp buzzing]", "Leila"])
    }

    // MARK: 2.5.7

    func testNoDragReachesDone() {
        for dx in stride(from: -2000.0, through: 2000, by: 7) {
            var s = DraggingRules()
            _ = s.drop([], dx: dx, columnWidth: 111)
            XCTAssertLessThan(s.column, 2)
            _ = s.drop([], dx: dx, columnWidth: 111)
            XCTAssertLessThan(s.column, 2)
        }
    }

    func testDragBackAndTwoTaps() {
        var s = DraggingRules()
        XCTAssertEqual(s.drop([], dx: 130, columnWidth: 111), "The press slipped. Send invoice is now in Doing.")
        XCTAssertEqual(s.scoreText, "drag, and it’s stuck in Doing")
        XCTAssertEqual(s.drop([], dx: -100, columnWidth: 111), "The press slipped. Send invoice is now in To do.")
        _ = s.choose(.keys)
        XCTAssertFalse(s.passes, "keyboard support does not count")
        _ = s.choose(.move)
        XCTAssertEqual(s.tapMove(), "Choose a column.")
        XCTAssertEqual(s.place(2), "Moved to Done.")
        XCTAssertTrue(s.passes && s.done)
        XCTAssertEqual("\(s.score) \(s.scoreText)", "2 taps, and it’s in Done")

        // A new design starts again, or the card would be stuck in Done.
        _ = s.choose(.handle)
        XCTAssertTrue(s.column == 0 && s.fix == .handle && s.traces.isEmpty)
        XCTAssertEqual("\(s.score) \(s.scoreText)", "0 drags, so far")
    }

    // MARK: 3.3.8

    func testSignIn() {
        var s = SignInRules()
        for d in [1, 1, 1, 1, 1, 1, 1] { _ = s.key(d) }
        XCTAssertEqual(s.key(1), "That code doesn’t match.")
        XCTAssertTrue(s.wrong && s.typed.isEmpty)

        XCTAssertEqual(s.key(4), "1 of 8")
        XCTAssertEqual(s.key(nil), "0 of 8")
        XCTAssertEqual(s.open(.messages), "Your sign-in code is 4 8 1 9 2 6 0 3")
        XCTAssertNil(s.open(.signIn))
        for d in [4, 8, 1, 9, 2, 6, 0] { _ = s.key(d) }
        XCTAssertEqual(s.key(3), "You’re in.")
        XCTAssertEqual(s.signedIn, .typed)
        XCTAssertFalse(s.passes, "copying the code is still a memory test")
        XCTAssertEqual(s.trailText, "18 key taps, 2 app switches")

        var one = SignInRules()
        _ = one.key(4)
        XCTAssertEqual(one.trailText, "1 key tap, 0 app switches")

        _ = s.choose(.big)
        XCTAssertTrue(s.app == .messages && !s.passes && s.log.isEmpty)
        _ = s.choose(.paste)
        _ = s.paste()
        XCTAssertEqual(s.log.count, 1)
        XCTAssertTrue(s.passes)
    }

    // MARK: 4.1.2

    func testWhatIsSaidForTheMicrophone() {
        let all: [(Set<NameRoleRules.Note>, String, String)] = [
            ([], "Button.", "Button."),
            ([.name], "Microphone, button.", "Microphone, button."),
            ([.role], "Switch.", "Switch."),
            ([.state], "Button, on.", "Off."),
            ([.name, .role], "Microphone, switch.", "Microphone, switch."),
            ([.name, .state], "Microphone, button, on.", "Off."),
            ([.role, .state], "Switch, on.", "Off."),
            ([.name, .role, .state], "Microphone, switch, on.", "Off."),
        ]
        for (notes, before, after) in all {
            var s = NameRoleRules()
            for n in notes { _ = s.toggle(n) }
            XCTAssertEqual(s.said, "Four controls. Find the microphone.")
            XCTAssertEqual(s.move(-1), before)
            XCTAssertEqual(s.press(), after)
            XCTAssertFalse(s.microphone)
            XCTAssertEqual(s.passes, notes.count == 3)
        }
    }

    // MARK: Drawings

    func testPathsFromSVG() {
        XCTAssertEqual(Path(svg: "M10 10h20v10H10z").boundingRect, CGRect(x: 10, y: 10, width: 20, height: 10))
        let arch = Path(svg: "M0 10a10 10 0 0 1 20 0").boundingRect
        XCTAssertEqual(arch.minY, 0, accuracy: 0.1, "the arc bends up")
        XCTAssertEqual(arch.maxX, 20, accuracy: 0.1)
        let wave = Path(svg: "M0 0q10-9 20 0t20 0").boundingRect
        XCTAssertEqual(wave.minY, -4.5, accuracy: 0.1)
        XCTAssertEqual(wave.maxY, 4.5, accuracy: 0.1)
    }

    /// The five lessons show the demo their file names.
    @MainActor func testLessonsHaveTheirDemos() {
        let want: [(String, DemoKind)] = [("1.1.1", .altText), ("1.2.2", .captions), ("2.5.7", .dragging), ("3.3.8", .signIn), ("4.1.2", .nameRole)]
        for (num, kind) in want { XCTAssertEqual(WCAG.criterion(num).lesson?.demo, kind) }
    }
}
