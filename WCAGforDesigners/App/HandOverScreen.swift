import DesignAccessiblyKit
import SwiftUI

/// Shown when Quarto opens this app for its progress: makes the copy, says so, and goes back.
struct HandOverScreen: View {
    private enum Outcome {
        case copied
        /// Quarto's shared folder can't be reached: the same copy as a file.
        case file(URL)
        case failed(String)
    }

    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss
    @State private var outcome: Outcome?

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    switch outcome {
                    case .copied:
                        line("Your progress is copied.")
                        button("Back to Quarto") { back() }
                    case .file(let url):
                        line("Quarto’s shared folder can’t be reached from here. Share your progress as a file instead, and choose Quarto.")
                        ShareLink(item: url) { label("Share the file") }
                            .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                        Button("Close") { dismiss() }.frame(minHeight: 44)
                    case .failed(let why):
                        line(why)
                        button("Close") { dismiss() }
                    case nil:
                        EmptyView()
                    }
                }
                .padding(28)
                .frame(maxWidth: 520, alignment: .leading)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .onAppear { outcome = Self.make() }
    }

    private func line(_ text: String) -> some View {
        Text(text).font(.title.bold()).fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.headline).frame(maxWidth: .infinity, minHeight: 36)
    }

    private func button(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { label(title) }.buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
    }

    private func back() {
        openURL(HandOver.quartoLink) { _ in dismiss() }
    }

    // MARK: The copy

    /// Puts a fresh copy where Quarto can read it. Only reads this app's own data.
    @discardableResult
    static func copy() -> Error? {
        do {
            let copy = try HandOver(reading: .standard)
            guard let folder = HandOver.sharedFolder else { throw HandOver.Problem.noSharedFolder }
            try copy.write(to: folder)
            return nil
        } catch {
            return error
        }
    }

    private static func make() -> Outcome {
        guard let error = copy() else { return .copied }
        if error as? HandOver.Problem == .unreadableState {
            return .failed("Your saved progress couldn’t be read, so nothing was copied. It is still here: keep this app.")
        }
        if let url = try? HandOver(reading: .standard).file() { return .file(url) }
        return .failed("Your progress couldn’t be copied. It is still here: keep this app.")
    }
}
