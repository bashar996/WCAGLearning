import DesignAccessiblyKit
import SwiftUI

@main
struct WCAGForDesignersApp: App {
    @State private var session = DesignAccessiblySession()
    @State private var handingOver = false

    var body: some Scene {
        WindowGroup {
            DesignAccessiblyRootView(session: session)
                .task {
                    // Quarto reads this copy once. It is kept up to date from the first launch on.
                    session.onSave = { HandOverScreen.copy() }
                    HandOverScreen.copy()
                }
                .onOpenURL { url in
                    if url.scheme == HandOver.oldAppLink.scheme { handingOver = true }
                }
                .fullScreenCover(isPresented: $handingOver) { HandOverScreen() }
        }
    }
}
