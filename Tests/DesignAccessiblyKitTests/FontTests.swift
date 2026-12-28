import CoreText
import SwiftUI
import XCTest
@testable import DesignAccessiblyKit

/// The package reads its fonts from its own files instead of registering them by name. Text must come out
/// exactly as it did before, at every text size.
@MainActor
final class FontTests: XCTestCase {
    private let faces: [Face] = [.serif, .serifItalic, .sans, .sansMedium, .sansBold, .mono, .monoSemibold]
    private let sizes: [CGFloat] = [12, 13, 14, 15, 16, 17, 18, 20, 24, 28, 32, 40, 44, 46, 50, 52, 96]

    func testFontsAreInThePackage() {
        for face in faces {
            XCTAssertNotNil(Bundle.module.url(forResource: face.postScriptName, withExtension: "ttf", subdirectory: "Fonts"),
                            face.postScriptName)
        }
    }

    func testTextIsTheSameSizeAsWithTheRegisteredFonts() {
        for face in faces {
            let url = Bundle.module.url(forResource: face.postScriptName, withExtension: "ttf", subdirectory: "Fonts")!
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        var wrong: [String] = []
        for type in DynamicTypeSize.allCases where type <= .accessibility3 {
            for face in faces {
                for size in sizes {
                    for scale in [1, 1.15, 1.3] as [CGFloat] {
                        let before = width(Font.custom(face.postScriptName, size: size * scale, relativeTo: style(size)), type)
                        let after = width(Fonts.font(face, size, scale: scale, type: type), type)
                        if abs(before - after) > 0.01 { wrong.append("\(face) \(size)×\(scale) \(type): \(before) \(after)") }
                    }
                }
            }
        }
        XCTAssertTrue(wrong.isEmpty, "\(wrong.count) differ, such as \(wrong.prefix(12).joined(separator: "\n"))")
    }

    /// Bold words inside a sentence, which took their face from the registered family.
    func testBoldWordsAreTheSameAsWithTheRegisteredFonts() {
        for face in faces {
            let url = Bundle.module.url(forResource: face.postScriptName, withExtension: "ttf", subdirectory: "Fonts")!
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        for type in [DynamicTypeSize.xSmall, .large, .xxxLarge, .accessibility3] {
            let regular = Font.custom("HankenGrotesk-Regular", size: 16, relativeTo: .body)
            let before = Text("Red ones are at risk. **How many are there?**").font(regular)
            let after = (Text("Red ones are at risk. ") + Text("How many are there?").font(Fonts.font(.sansBold, 16, scale: 1, type: type)))
                .font(Fonts.font(.sans, 16, scale: 1, type: type))
            XCTAssertEqual(width(before, type), width(after, type), accuracy: 0.01, "\(type)")
        }
    }

    private func width(_ text: some View, _ type: DynamicTypeSize) -> CGFloat {
        UIHostingController(rootView: text.fixedSize().dynamicTypeSize(type))
            .sizeThatFits(in: CGSize(width: 10_000, height: 10_000)).width
    }

    private func style(_ size: CGFloat) -> Font.TextStyle {
        switch size {
        case 34...: return .largeTitle
        case 26..<34: return .title
        case 20..<26: return .title3
        case 16..<20: return .body
        case 14..<16: return .subheadline
        default: return .footnote
        }
    }

    private func width(_ font: Font, _ type: DynamicTypeSize) -> CGFloat {
        let view = Text(verbatim: "Contrast Minimum 1.4.3 Hamburgefonstiv").font(font).fixedSize().dynamicTypeSize(type)
        return UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: 10_000, height: 10_000)).width
    }
}
