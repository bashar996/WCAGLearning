import SwiftUI
import UIKit

/// All apps: tap for the shelf, hold for a menu of the apps. A 48 pt circle in the app's accent.
struct AllAppsButton: View {
    let menu: AllAppsMenu

    var body: some View {
        Menu {
            AllAppsItems(menu: menu)
        } label: {
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(T.bg)
                .frame(width: 48, height: 48)
                .background(Circle().fill(T.accent))
                .contentShape(Circle())
        } primaryAction: {
            menu.open()
        }
        .menuOrder(.fixed)
        .buttonStyle(PressStyle())
        .accessibilityLabel(menu.title)
    }
}

/// The same button in a navigation bar, drawn by the system as Slipbox's is.
struct AllAppsToolbarItem: ToolbarContent {
    let menu: AllAppsMenu?

    var body: some ToolbarContent {
        if let menu {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    AllAppsItems(menu: menu)
                } label: {
                    Label(menu.title, systemImage: "square.grid.2x2")
                } primaryAction: {
                    menu.open()
                }
                .menuOrder(.fixed)
            }
        }
    }
}

private struct AllAppsItems: View {
    let menu: AllAppsMenu

    var body: some View {
        ForEach(menu.items) { item in
            Button {
                if !item.isHere { item.open() }
            } label: {
                if item.isHere { Image(systemName: "checkmark") }
                Text(verbatim: item.title)
                Text(verbatim: item.detail)
            }
            .accessibilityAddTraits(item.isHere ? .isSelected : [])
        }
    }
}

/// Finds where controls may start at the right edge, below the clock, battery and camera. The system reports
/// that area as a reserved region (iPhone Duo: 174 pt folded, 124 pt open, 82 pt open and upright), and its own
/// first button starts at the same height, so All apps sits in one place in every app.
struct StatusStripReader: UIViewRepresentable {
    @Binding var top: CGFloat

    func makeUIView(context: Context) -> Reader { Reader() }

    func updateUIView(_ view: Reader, context: Context) {
        view.found = { value in if top != value { top = value } }
        view.setNeedsLayout()
    }

    final class Reader: UIView {
        var found: ((CGFloat) -> Void)?

        override func layoutSubviews() {
            super.layoutSubviews()
            guard let window else { return }
            var value = window.safeAreaInsets.top + 12
            if #available(iOS 27.1, *) {
                let strip = CGRect(x: window.bounds.maxX - RootView.stripWidth, y: 0,
                                   width: RootView.stripWidth, height: window.bounds.height / 2)
                value = window.reservedRegions(kind: .occlusion)
                    .filter { $0.isActive && $0.frame.intersects(strip) && $0.frame.minY < strip.midY }
                    .map(\.frame.maxY).max() ?? value
            }
            DispatchQueue.main.async { [found] in found?(value) }
        }

        override func safeAreaInsetsDidChange() {
            super.safeAreaInsetsDidChange()
            setNeedsLayout()
        }
    }
}
