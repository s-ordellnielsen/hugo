import CloudKit
import Combine
import CoreData
import SwiftData
import SwiftUI
import UIKit
import WidgetKit

struct AppRootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(UserDefaultsKeys.isOnboarding) private var needsOnboarding = true
    /// Read so the whole tree redraws when AKS mode changes `Color.hugoAccent`.
    @AppStorage(UserDefaultsKeys.usesSecretAccent) private var usesSecretAccent = false

    @State private var bootstrapper = AppBootstrapper()
    @State private var selectedTab: AppTab = .overview
    @State private var yearResetToken = UUID()
    @State private var plannerResetToken = UUID()
    @State private var bootstrapErrorMessage: String?
    @State private var syncMonitor = CloudSyncMonitor()
    @State private var deduplication = SyncDeduplicationScheduler()
    /// Mirrors the widget settings and reloads the widget. `nil` in the unit-test host, so tests never write the App Group suite or call WidgetKit.
    @State private var widgetRefresh: WidgetRefreshScheduler?
    @State private var isAddingEntry = false
    @State private var isShowingSettingsSheet = false

    /// Copies the synced settings to and from iCloud. `nil` in the unit-test
    /// host, so tests never touch the real iCloud store.
    private let settingsSync: SettingsSyncService?

    init(settingsSync: SettingsSyncService? = nil) {
        self.settingsSync = settingsSync
    }

    private var isCompact: Bool { horizontalSizeClass == .compact }

    private var visibleTabs: [AppTab] {
        AppTab.allCases.filter { $0.placement.isVisible(compact: isCompact) }
    }

    /// The plus tab is a button, not a page: put the previous tab back without the
    /// tab bar's switch animation, then open the Add Entry sheet. The sheet waits
    /// until animations are back on; presented without them it stuck at the bottom edge.
    private func handleAddEntryTab(previous: AppTab) {
        UITabBar.setAnimationsEnabled(false)
        selectedTab = previous
        Task {
            UITabBar.setAnimationsEnabled(true)
            if !needsOnboarding { isAddingEntry = true }
        }
    }

    private func select(_ tab: AppTab) {
        if tab == .year && selectedTab == .year {
            yearResetToken = UUID()
        }
        if tab == .planner && selectedTab == .planner {
            plannerResetToken = UUID()
        }
        selectedTab = tab
    }

    private var commandActions: AppCommandActions {
        AppCommandActions(
            selectedTab: selectedTab,
            addEntry: { if !needsOnboarding { isAddingEntry = true } },
            select: { select($0) },
            showToday: showToday,
            showSettings: showSettings
        )
    }

    /// Scrolls the Planner or the Service Year back to now, like selecting its tab again.
    private func showToday() {
        switch selectedTab {
        case .planner: plannerResetToken = UUID()
        case .year: yearResetToken = UUID()
        case .overview, .settings, .addEntry: break
        }
    }

    /// The Settings tab when the sidebar lists it, otherwise the same sheet as the
    /// toolbar's settings button.
    private func showSettings() {
        if AppTab.settings.placement.isVisible(compact: isCompact) {
            select(.settings)
        } else {
            isShowingSettingsSheet = true
        }
    }

    private var tabSelection: Binding<AppTab> {
        Binding(
            get: { selectedTab },
            set: { select($0) }
        )
    }

    var body: some View {
        tabs
            .id(usesSecretAccent)
            .focusedSceneValue(\.appCommands, commandActions)
            .environment(syncMonitor)
            .task {
                if settingsSync != nil, widgetRefresh == nil {
                    widgetRefresh = WidgetRefreshScheduler(
                        mirror: WidgetSettingsMirror(suite: WidgetSettingsMirror.appGroupSuite()),
                        reload: { WidgetCenter.shared.reloadAllTimelines() })
                }
                settingsSync?.start()
                syncMonitor.startWatchingNetwork()
                await bootstrapper.start(context: context)
                deduplication.request(context: context)
                widgetRefresh?.request()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { deduplication.request(context: context) }
                widgetRefresh?.request()
            }
            .onReceive(
                NotificationCenter.default
                    .publisher(for: ModelContext.didSave)
                    .receive(on: RunLoop.main)
            ) { _ in
                widgetRefresh?.request()
            }
            .onReceive(
                NotificationCenter.default
                    .publisher(for: NSPersistentCloudKitContainer.eventChangedNotification)
                    .receive(on: RunLoop.main)
            ) { notification in
                guard
                    let event = notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                        as? NSPersistentCloudKitContainer.Event
                else { return }
                syncMonitor.record(
                    id: event.identifier,
                    endDate: event.endDate,
                    succeeded: event.succeeded,
                    errorCode: (event.error as? CKError)?.code.rawValue
                )
                guard event.type == .import, event.endDate != nil else { return }
                deduplication.request(context: context)
                widgetRefresh?.request()
            }
            .onReceive(
                NotificationCenter.default
                    .publisher(for: NSUbiquitousKeyValueStore.didChangeExternallyNotification)
                    .receive(on: RunLoop.main)
            ) { _ in
                settingsSync?.pullFromCloud()
            }
            .onReceive(
                NotificationCenter.default
                    .publisher(for: UserDefaults.didChangeNotification)
                    .receive(on: RunLoop.main)
            ) { _ in
                settingsSync?.pushToCloud()
                widgetRefresh?.request()
            }
            .fullScreenCover(isPresented: $needsOnboarding) { OnboardingView { needsOnboarding = false } }
            .sheet(isPresented: $isAddingEntry) { AddEntryView() }
            .sheet(isPresented: $isShowingSettingsSheet) {
                NavigationStack {
                    SettingsView(showDismiss: true)
                }
                .presentationDetents([.large])
            }
            .onChange(of: bootstrapper.errorMessage) { _, newValue in bootstrapErrorMessage = newValue }
            .errorAlert(message: $bootstrapErrorMessage, retry: { Task { await bootstrapper.retry(context: context) } })
    }

    private var tabs: some View {
        TabView(selection: tabSelection) {
            ForEach(visibleTabs) { tab in
                Tab(value: tab, role: tab.role) {
                    NavigationStack {
                        tabDestination(for: tab, yearResetToken: yearResetToken, plannerResetToken: plannerResetToken)
                    }
                    // The tab view's tint is for the sidebar selection only; content stays monochrome.
                    .tint(.primary)
                } label: {
                    Label(tab.titleKey, systemImage: tab.systemImage)
                }
                .defaultVisibility(tab.placement.showsInTabBar ? .automatic : .hidden, for: .tabBar)
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        // Mint sidebar tint: the sidebar fills the selected row with it (white label) and draws the other rows' icons in it; primary (white in dark mode) hid the selected label. Screens inside the tabs reset to primary. Compact width keeps the iPhone tab bar as it was.
        .tint(isCompact ? Color.primary : Color.hugoAccent)
        .onChange(of: selectedTab) { previous, tab in
            if tab == .addEntry { handleAddEntryTab(previous: previous) }
        }
        .onChange(of: isCompact) { _, compact in
            if compact && !selectedTab.placement.isVisible(compact: true) {
                selectedTab = .overview
            }
        }
    }
}

@ViewBuilder
func tabDestination(for tab: AppTab, yearResetToken: UUID, plannerResetToken: UUID) -> some View {
    switch tab {
    case .overview: OverviewView()
    case .year: ServiceYearView(resetToken: yearResetToken)
    case .planner: PlannerView(resetToken: plannerResetToken)
    case .settings: SettingsView()
    // Never shown: selecting the tab opens the Add Entry sheet instead.
    case .addEntry: EmptyView()
    }
}

enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case overview
    case planner
    case year
    case settings
    /// The plus button set apart in the iPhone tab bar. Selecting it opens Add Entry.
    case addEntry

    var id: String { rawValue }

    var titleKey: LocalizedStringKey {
        switch self {
        case .overview: return "tab.overview"
        case .year: return "tab.year"
        case .planner: return "tab.planner"
        case .settings: return "tab.settings"
        case .addEntry: return "entry.add.label"
        }
    }

    var systemImage: String {
        switch self {
        case .overview: "house"
        case .year: "tray.full.fill"
        case .planner: "calendar"
        case .settings: "switch.2"
        case .addEntry: "plus"
        }
    }

    var placement: TabPlacement {
        switch self {
        case .overview: .all
        case .year: .all
        case .planner: .all
        case .settings: .sidebarOnly
        case .addEntry: .tabBarOnly
        }
    }

    /// The plus tab sits apart from the others: the prominent role on iOS 27,
    /// and on iOS 26 the search role, the only role that separates a tab there.
    var role: TabRole? {
        guard self == .addEntry else { return nil }
        if #available(iOS 27, *) { return .prominent }
        return .search
    }

    /// The digit for ⌘1, ⌘2 and ⌘3, in tab bar order. Settings uses ⌘, instead.
    var commandDigit: Character? {
        switch self {
        case .overview: "1"
        case .planner: "2"
        case .year: "3"
        case .settings, .addEntry: nil
        }
    }

    /// Whether Go to Today does something on this tab.
    var showsTodayCommand: Bool {
        switch self {
        case .planner, .year: true
        case .overview, .settings, .addEntry: false
        }
    }
}

enum TabPlacement {
    case sidebarOnly
    /// In the compact tab bar only. The sidebar layout has ⌘N and toolbar buttons instead.
    case tabBarOnly
    case all

    /// Whether the tab gets an item in the tab bar. A sidebar-only tab is listed
    /// in the sidebar and reached from a toolbar button on a compact screen.
    var showsInTabBar: Bool {
        switch self {
        case .sidebarOnly: false
        case .tabBarOnly, .all: true
        }
    }

    func isVisible(compact: Bool) -> Bool {
        switch self {
        case .sidebarOnly: !compact
        case .tabBarOnly: compact
        case .all: true
        }
    }
}
