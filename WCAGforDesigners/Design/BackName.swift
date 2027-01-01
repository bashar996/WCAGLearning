import SwiftUI
import UIKit

extension View {
    /// Gives the system's Back button its name on a folded iPhone Duo and on an open one held sideways. There, iOS 27.2
    /// draws the button in the column at the side and leaves its name empty, whatever title the page before has.
    /// `pose` is anything that changes when the bars move, because iOS then makes a new button.
    func namesBackButton(pose: some Equatable) -> some View {
        background(BackName(pose: AnyHashable(String(describing: pose))).frame(width: 0, height: 0).accessibilityHidden(true))
    }
}

private struct BackName: UIViewControllerRepresentable {
    let pose: AnyHashable

    func makeUIViewController(context: Context) -> Namer { Namer() }
    func updateUIViewController(_ namer: Namer, context: Context) { namer.start() }
    static func dismantleUIViewController(_ namer: Namer, coordinator: ()) { namer.stop() }

    final class Namer: UIViewController {
        private var tries: Task<Void, Never>?

        override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); start() }
        override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); stop() }

        /// The button comes a moment after the page or the new pose, and can be replaced while the bars settle.
        func start() {
            tries?.cancel()
            tries = Task { @MainActor [weak self] in
                for wait in [0, 100, 300, 600, 1000] {
                    try? await Task.sleep(for: .milliseconds(wait))
                    guard !Task.isCancelled, let window = self?.view.window else { continue }
                    Self.name(in: window)
                }
            }
        }

        func stop() { tries?.cancel() }

        /// Only an empty name is filled in, so a name from iOS always wins.
        private static func name(in view: UIView) {
            if view.accessibilityIdentifier == "BackButton" {
                if (view.accessibilityLabel ?? "").isEmpty { view.accessibilityLabel = "Back" }
                return
            }
            view.subviews.forEach(name)
        }
    }
}
