import AVFoundation
import SwiftUI

/// What VoiceOver is told, in words. Results that appear on screen without a page change go through here (WCAG 4.1.3).
enum Spoken {
    /// High priority, so VoiceOver reading the button that was just pressed doesn't cut it off.
    static func announce(_ text: String) {
        var words = AttributedString(text)
        words.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(words).post()
    }

    static func verdict(_ name: String, _ ok: Bool) -> String { "\(name) \(ok ? "passes" : "fails")." }

    /// The answered part of Practice, for its progress bar.
    static func progress(_ marks: [StepMark]) -> String {
        let right = marks.filter { $0 == .right }.count, wrong = marks.filter { $0 == .wrong }.count
        return "\(right) right, \(wrong) wrong, \(marks.count - right - wrong) to go"
    }

    /// The picture in the 1.4.1 demo: the same facts a sighted person gets from it, in each simulation.
    static func dots(cvd: String, shapes: Bool) -> String {
        let looks: String
        switch cvd {
        case "deutan": looks = "With deuteranopia, all 46 look almost the same olive."
        case "protan": looks = "With protanopia, the 12 look dark olive and the other 34 a lighter olive."
        case "achro": looks = "In monochrome, all 46 are nearly the same gray."
        default: looks = "The 12 are red and the other 34 are green."
        }
        let cue = shapes ? "The 12 are triangles and the rest are circles, so shape tells them apart."
            : cvd == "none" ? "Color is the only difference."
            : cvd == "protan" ? "Only the shade is different." : "Almost nothing tells them apart."
        return "46 projects as dots. 12 are at risk. \(looks) \(cue)"
    }
}

/// Speaks out loud for the demos that promise sound, one sentence at a time. Only ever after a tap.
@MainActor
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var finished: CheckedContinuation<Void, Never>?
    private var current: ObjectIdentifier?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// Returns when the sentence has been said, or was stopped.
    func say(_ text: String) async {
        stop()
        await withCheckedContinuation { continuation in
            finished = continuation
            let utterance = AVSpeechUtterance(string: text)
            current = ObjectIdentifier(utterance)
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
            synthesizer.speak(utterance)
        }
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        end()
    }

    private func end() {
        finished?.resume()
        finished = nil
        current = nil
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        // A stopped sentence can report that it finished after the next one has started.
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in if self.current == id { self.end() } }
    }
}
