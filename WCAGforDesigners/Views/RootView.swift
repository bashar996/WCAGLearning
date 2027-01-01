import SwiftUI

/// Navigation is Apple's own on every device: a `TabView` with a `NavigationStack` in each tab. iOS puts the
/// bars where they belong: in a column at the side on a folded iPhone Duo and on an open one held sideways
/// (clock, Back, the lesson's tick, then the tabs), and along the top and bottom everywhere else.
///
/// Only the pages depend on the window: with 700 pt or more for content, every screen is a two-page spread
/// split at the middle of the window, which is the fold on an open Duo.
struct RootView: View {
    @Environment(AppStore.self) var store
    @Environment(\.scenePhase) var phase
    @State private var copyFlow = CopyFlow()

    var body: some View {
        GeometryReader { geo in
            let layout = LayoutInfo(content: geo.size, insets: geo.safeAreaInsets, mirrored: store.mirror)
            Group {
                if store.showPlacement {
                    placement
                } else {
                    TabsShell()
                }
            }
            .environment(\.layout, layout)
            .environment(\.layoutDirection, store.mirror ? .rightToLeft : .leftToRight)
        }
        .environment(\.uiScale, CGFloat(store.textScale))
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .tint(T.ink)
        .modifier(ThemeScope())
        .modifier(CopyScreens(flow: copyFlow))
        .onChange(of: phase) { _, p in
            if p == .active { store.refreshClock() }
        }
    }

    /// Placement has no tabs, but inside another app it still needs the way back to all of them.
    private var placement: some View {
        OnboardingView()
            .safeAreaInset(edge: .top, spacing: 0) { PlacementAllApps() }
            .background(PaperBackground())
    }
}

private struct PlacementAllApps: View {
    @Environment(\.allApps) var allApps

    var body: some View {
        if let allApps {
            AllAppsButton(menu: allApps)
                .padding(.horizontal, 16).padding(.vertical, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// The root view of each tab.
struct TabRoot: View {
    let tab: AppTab
    var body: some View {
        switch tab {
        case .today: TodayView()
        case .learn: LearnView()
        case .practice: PracticeView()
        case .you: YouView()
        }
    }
}

/// Screens reached by navigating.
struct Destination: View {
    let route: Route
    var body: some View {
        switch route {
        case .principle(let i): PrincipleView(index: i)
        case .criterion(let n): CriterionView(num: n)
        }
    }
}

// MARK: - Tabs

struct TabsShell: View {
    @Environment(AppStore.self) var store
    @Environment(\.allApps) var allApps
    @Environment(\.layout) var layout

    var body: some View {
        TabView(selection: Binding(get: { store.tab }, set: { store.tab = $0 })) {
            ForEach(AppTab.allCases, id: \.self) { t in
                NavigationStack(path: store.stackBinding(t)) {
                    TabRoot(tab: t)
                        .background(PaperBackground())
                        .toolbar(allApps == nil ? .hidden : .visible, for: .navigationBar)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { AllAppsToolbarItem(menu: allApps) }
                        .navigationDestination(for: Route.self) { r in
                            Destination(route: r)
                                .background(PaperBackground())
                                .navigationBarTitleDisplayMode(.inline)
                                .toolbar { AllAppsToolbarItem(menu: allApps) }
                        }
                }
                // Inside the tab, so it sits above the tab bar when that is at the bottom.
                .overlay(alignment: .bottom) {
                    if t == store.tab { ToastView(spread: layout.spread) }
                }
                .tabItem { Label(t.label, systemImage: t.symbol) }
                .tag(t)
            }
        }
    }
}

// MARK: - Toast

struct ToastView: View {
    let spread: Bool
    @Environment(AppStore.self) var store

    var body: some View {
        if let msg = store.toast {
            Text(msg)
                .face(.sansBold, 15, lineHeight: 1.4)
                .foregroundStyle(T.bg)
                .padding(.horizontal, 18).padding(.vertical, 14)
                .frame(maxWidth: spread ? CGFloat(380) : CGFloat.infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 18).fill(T.ink))
                .shadow(color: Color(rgb: 0x3C2D14, opacity: 0.2), radius: 20, y: 14)
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
                .frame(maxWidth: .infinity, alignment: spread ? .trailing : .center)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .accessibilityAddTraits(.updatesFrequently)
                .onAppear { UIAccessibility.post(notification: .announcement, argument: msg) }
        }
    }
}
