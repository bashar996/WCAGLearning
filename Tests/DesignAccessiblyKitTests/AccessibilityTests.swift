import XCTest
@testable import DesignAccessiblyKit

/// The words VoiceOver is given, and the contrast of the shared colors, in both appearances.
@MainActor
final class AccessibilityTests: XCTestCase {
    /// The paper at the middle of its peach corner, the strongest tint any text sits on.
    private let peach = Tint(light: 0xF3D0B2, dark: 0x40372E)

    private func ratios(_ a: Tint, _ b: Tint) -> [Double] {
        [ContrastMath.ratio(a.light, b.light), ContrastMath.ratio(a.dark, b.dark)]
    }

    func testMutedTextIsReadableEverywhere() {
        for surface in [Tint.bg, .card, .chip, peach] {
            for r in ratios(.muted, surface) { XCTAssertGreaterThanOrEqual(r, 4.5) }
        }
    }

    func testMapDotsAndOutlinesStandOut() {
        for surface in [Tint.bg, .card] {
            for r in ratios(.mute2, surface) { XCTAssertGreaterThanOrEqual(r, 3) }
        }
        for tint in [Tint.perceivable, .operable, .understandable, .robust] {
            for r in ratios(tint, .card) { XCTAssertGreaterThanOrEqual(r, 3) }
        }
    }

    func testPracticeProgressInWords() {
        XCTAssertEqual(Spoken.progress([.right, .wrong, .right, .right, .wrong, .current, .upcoming, .upcoming]),
                       "3 right, 2 wrong, 3 to go")
    }

    func testQuickCheckResultInWords() {
        let quiz = Quiz(question: "Q", options: ["One", "Two", "Three"], answer: 1, why: "Because.")
        XCTAssertEqual(AppStore.quickResult(quiz, num: "1.4.3", picked: 1), "Correct. Because. 1.4.3 is now lit on your map.")
        XCTAssertEqual(AppStore.quickResult(quiz, num: "1.4.3", picked: 0), "Not quite. The answer is: Two. Because.")
    }

    func testTheDotsAreDescribed() {
        XCTAssertEqual(Spoken.dots(cvd: "none", shapes: false),
                       "46 projects as dots. 12 are at risk. The 12 are red and the other 34 are green. Color is the only difference.")
        XCTAssertTrue(Spoken.dots(cvd: "achro", shapes: false).hasSuffix("Nothing tells them apart."))
        for cvd in ["none", "deutan", "protan", "achro"] {
            XCTAssertTrue(Spoken.dots(cvd: cvd, shapes: true).hasSuffix("so shape tells them apart."))
        }
    }
}
