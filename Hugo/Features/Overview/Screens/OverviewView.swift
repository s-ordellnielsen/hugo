import Combine
import SwiftData
import SwiftUI
import UIKit

struct OverviewView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var today = Calendar.current.startOfDay(for: .now)

    var body: some View {
        OverviewDayView(today: today)
            .id(today)
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refreshToday() }
            }
            .onReceive(
                NotificationCenter.default
                    .publisher(for: UIApplication.significantTimeChangeNotification)
                    .receive(on: RunLoop.main)
            ) { _ in
                refreshToday()
            }
    }

    private func refreshToday() {
        let start = Calendar.current.startOfDay(for: .now)
        if start != today { today = start }
    }
}

private struct OverviewDayView: View {
    let today: Date

    @Query private var entries: [Entry]
    @Query private var plans: [Plan]
    @Query private var trackers: [Tracker]
    @Query private var submissions: [SubmittedReport]

    @AppStorage(UserDefaultsKeys.publisherStatus) private var statusID = ""
    @AppStorage(UserDefaultsKeys.plannerExtraHours) private var extraHours = 0
    @AppStorage(UserDefaultsKeys.bufferInOverview) private var includeBuffer = false
    @AppStorage(UserDefaultsKeys.dismissedReportReminder) private var dismissedReminder = ""

    @State private var showingAddEntry = false
    @State private var showingPlanPace = false

    init(today: Date) {
        self.today = today
        let range = today.yearMonth(using: .current).dateRange(calendar: .current)
        let start = range.lowerBound
        let end = range.upperBound
        _entries = Query(
            filter: #Predicate<Entry> { $0.date >= start && $0.date < end }, sort: \Entry.date, order: .reverse)
        _plans = Query(filter: #Predicate<Plan> { $0.date >= start && $0.date < end })
    }

    private var metrics: OverviewMetrics {
        OverviewMetrics.make(
            entries: entries, status: PublisherStatus.status(for: statusID),
            bufferHours: includeBuffer ? extraHours : 0, now: .now, calendar: .current)
    }

    /// The current month in Planner terms: its plans and logged time per day.
    private var plannerMonth: PlannerMonth {
        PlannerMonth.make(
            month: today.yearMonth(using: .current),
            items: plans.map { PlannedItem($0, trackers: trackers) },
            entries: entries, trackers: trackers, now: .now, calendar: .current)
    }

    /// The month whose report reminder should show, if any. See
    /// `ReportReminderSchedule.reminderMonth(now:submissions:calendar:)`.
    private var reminderMonth: YearMonth? {
        guard
            let month = ReportReminderSchedule.reminderMonth(
                now: .now, submissions: submissions, calendar: .current),
            ReportReminderSchedule.dismissalKey(for: month) != dismissedReminder
        else { return nil }
        return month
    }

    var body: some View {
        let month = plannerMonth
        let pace = PlanPace.make(month: month)
        let metrics = self.metrics
        let reminderMonth = self.reminderMonth
        let fill = MonthlyCircleFill.make(
            monthlyGoalHours: metrics.monthlyGoal, loggedSeconds: metrics.progress * 3_600,
            plannedSeconds: month.planned.total, hasOwnEntries: metrics.hasOwnEntries)
        ScrollView {
            AdaptiveTwoColumnStack(
                leadingWidth: HugoLayout.Size.overviewProgressColumnWidth, capsAtReadableWidth: true,
                inset: HugoLayout.Spacing.spacious
            ) {
                VStack {
                    MonthlyProgressCard(
                        month: today, value: metrics.progress, fill: fill,
                        planStatus: pace.map(MonthlyProgressStatus.make(pace:)),
                        isAddingEntry: $showingAddEntry,
                        onShowPlanPace: { showingPlanPace = true })
                    Spacer(minLength: HugoLayout.Spacing.section)
                    if let reminderMonth {
                        ReportReminderCard(month: reminderMonth) {
                            dismissedReminder = ReportReminderSchedule.dismissalKey(for: reminderMonth)
                        }
                        .transition(.opacity)
                        Spacer(minLength: HugoLayout.Spacing.section)
                    }
                }
            } trailing: {
                OverviewListView(entries: entries)
            }
            .motion(Motion.presence, value: reminderMonth)
        }
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem {
                TabMenu(helpArticles: HelpArticle.overview)
            }
        }
        .sheet(isPresented: $showingPlanPace) {
            if let pace {
                PlanPaceSheet(pace: pace)
                    .sheetHeightFitsContent()
                    .presentationDragIndicator(.visible)
            }
        }
        .onChange(of: pace == nil) { _, hasNoPlans in
            if hasNoPlans { showingPlanPace = false }
        }
    }
}

#Preview {
    NavigationStack {
        OverviewView()
    }
}
