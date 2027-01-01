import SwiftUI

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
