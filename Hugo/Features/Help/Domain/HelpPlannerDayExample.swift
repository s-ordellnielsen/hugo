import Foundation

/// One Planner day for the help card: a 2 hour Field Service plan and some logged Field Service
/// time. The bar comes from the real `PlanMatcher`, so the card matches the Planner.
nonisolated struct HelpPlannerDayExample: Equatable, Sendable {
    static let plannedSeconds: TimeInterval = 7_200

    let loggedFieldServiceSeconds: TimeInterval
    let day: PlannerDay

    /// `fieldServiceName` is the plan's category name; the caller passes the localized Field Service name.
    init(day calendarDay: CalendarDay, fieldServiceName: String, loggedFieldServiceMinutes: Int) {
        let logged = TimeInterval(max(loggedFieldServiceMinutes, 0) * 60)
        let plan = PlannedItem(
            id: "help-plan", day: calendarDay, duration: Self.plannedSeconds, startMinute: nil,
            categoryName: fieldServiceName, categoryIconName: CategoryKindFact.systemImage(for: .main),
            categoryType: .main, trackerID: nil, color: nil)
        let loggedTime =
            logged > 0
            ? [
                LoggedCategoryTime(
                    key: plan.categoryKey, name: fieldServiceName, iconName: plan.categoryIconName,
                    type: .main, color: nil, seconds: logged)
            ] : []

        self.loggedFieldServiceSeconds = logged
        self.day = PlannerDay(
            id: calendarDay,
            logged: TimeSplit(main: logged, separate: 0),
            planned: TimeSplit(main: Self.plannedSeconds, separate: 0),
            bars: PlanMatcher.bars(plans: [plan], logged: loggedTime),
            isToday: false, isPast: false)
    }

    /// The Field Service plan's bar. Always present.
    var planBar: PlannerBar? { day.bars.first { $0.kind == .plan } }
}
