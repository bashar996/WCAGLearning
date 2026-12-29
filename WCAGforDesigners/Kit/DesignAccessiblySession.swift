import SwiftUI

/// Design Accessibly as a module: what an app needs to host it. One session per process; it owns the
/// saved progress (UserDefaults, the same two keys as always).
///
/// Make it only once any copy from the old app is in place: with nothing saved it starts at the welcome.
@MainActor
public final class DesignAccessiblySession {
    let store: AppStore

    public init(defaults: UserDefaults = .standard) {
        store = AppStore(defaults: defaults)
    }

    /// Called after every save, with what is stored already up to date.
    public var onSave: (() -> Void)? {
        get { store.onSave }
        set { store.onSave = newValue }
    }

    // MARK: What a shelf shows

    public var learnedCount: Int { store.learnedCount }
    public var total: Int { WCAG.total }
    public var reviewsDue: Int { store.due.count }

    /// One of the 86 criteria, in WCAG order.
    public struct Dot: Identifiable, Equatable {
        public let id: String
        /// 1 Perceivable, 2 Operable, 3 Understandable, 4 Robust.
        public let principle: Int
        public let isLit: Bool
        public let isToday: Bool
    }

    public var dots: [Dot] {
        let today = store.featured.num
        return WCAG.order.map {
            Dot(id: $0, principle: WCAG.criterion($0).principle.n, isLit: store.isLearned($0), isToday: $0 == today)
        }
    }

    /// Today's lesson.
    public var lesson: (number: String, title: String) { (store.featured.num, store.featured.title) }

    /// Opens today's lesson. Before placement is finished, the app opens there instead.
    public func beginLesson() {
        guard !store.showPlacement else { return }
        store.tab = .today
        store.stacks[.today] = [.criterion(store.featured.num)]
    }

    /// Looks at the clock again, so reviews that came due are counted.
    public func refresh() { store.refreshClock() }
}

/// The host's other apps: a button that goes to all of them, and a menu when it is held.
public struct AllAppsMenu {
    public struct Item: Identifiable {
        public let id: Int
        public let title: String
        public let detail: String
        /// The app you are in.
        public let isHere: Bool
        public let open: () -> Void

        public init(id: Int, title: String, detail: String, isHere: Bool, open: @escaping () -> Void) {
            self.id = id
            self.title = title
            self.detail = detail
            self.isHere = isHere
            self.open = open
        }
    }

    public let title: String
    public let items: [Item]
    public let open: () -> Void

    public init(title: String, items: [Item], open: @escaping () -> Void) {
        self.title = title
        self.items = items
        self.open = open
    }
}

/// Design Accessibly's whole interface. With `allApps` it is inside another app: it shows the All apps
/// button and keeps its light or dark setting to itself, applied only while `isFront`.
public struct DesignAccessiblyRootView: View {
    private let session: DesignAccessiblySession
    private let isFront: Bool
    private let allApps: AllAppsMenu?

    public init(session: DesignAccessiblySession, isFront: Bool = true, allApps: AllAppsMenu? = nil) {
        self.session = session
        self.isFront = isFront
        self.allApps = allApps
    }

    public var body: some View {
        RootView()
            .environment(session.store)
            .environment(\.allApps, allApps)
            .environment(\.isFront, isFront)
            // English only, whatever language the host is in.
            .transformEnvironment(\.locale) { if allApps != nil { $0 = Locale(identifier: "en") } }
    }
}

private struct AllAppsKey: EnvironmentKey { static let defaultValue: AllAppsMenu? = nil }
private struct IsFrontKey: EnvironmentKey { static let defaultValue = true }

extension EnvironmentValues {
    /// Set only inside another app.
    var allApps: AllAppsMenu? {
        get { self[AllAppsKey.self] }
        set { self[AllAppsKey.self] = newValue }
    }
    /// False while another app or the shelf covers this one.
    var isFront: Bool {
        get { self[IsFrontKey.self] }
        set { self[IsFrontKey.self] = newValue }
    }
}
