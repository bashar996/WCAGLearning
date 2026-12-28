import DesignAccessiblyKit
import SwiftUI

@main
struct WCAGForDesignersApp: App {
    @State private var session = DesignAccessiblySession()

    var body: some Scene {
        WindowGroup {
            DesignAccessiblyRootView(session: session)
        }
    }
}
