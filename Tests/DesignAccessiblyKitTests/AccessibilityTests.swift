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

    /// The demo's red and green, worked out by hand from the published matrices.
    func testTheSimulationMatchesThePublishedModel() {
        let red: UInt32 = 0xE0533D, green: UInt32 = 0x3FA42A
        let expected: [(String, UInt32, UInt32)] = [("none", red, green), ("deutan", 0x9D8E38, 0x9C8D37),
                                                    ("protan", 0x7A6F3A, 0xA89513), ("achro", 0x828282, 0x909090)]
        for (mode, risk, ok) in expected {
            XCTAssertEqual(VisionSimulation.apply(red, mode: mode), risk, mode)
            XCTAssertEqual(VisionSimulation.apply(green, mode: mode), ok, mode)
        }
        // White, black and gray stay as they are.
        for gray: UInt32 in [0xFFFFFF, 0x000000, 0x808080] {
            for mode in ["deutan", "protan", "achro"] { XCTAssertEqual(VisionSimulation.apply(gray, mode: mode), gray, mode) }
        }
        // The point of the demo: with deuteranopia, neither lightness nor hue gives the red ones away.
        XCTAssertLessThan(ContrastMath.ratio(0x9D8E38, 0x9C8D37), 1.05)
    }

    func testTheDotsAreDescribed() {
        XCTAssertEqual(Spoken.dots(cvd: "none", shapes: false),
                       "46 projects as dots. 12 are at risk. The 12 are red and the other 34 are green. Color is the only difference.")
        XCTAssertTrue(Spoken.dots(cvd: "deutan", shapes: false).hasSuffix("Almost nothing tells them apart."))
        XCTAssertTrue(Spoken.dots(cvd: "achro", shapes: false).hasSuffix("Almost nothing tells them apart."))
        XCTAssertTrue(Spoken.dots(cvd: "protan", shapes: false).hasSuffix("Only the shade is different."))
        for cvd in ["none", "deutan", "protan", "achro"] {
            XCTAssertTrue(Spoken.dots(cvd: cvd, shapes: true).hasSuffix("so shape tells them apart."))
        }
    }
}
