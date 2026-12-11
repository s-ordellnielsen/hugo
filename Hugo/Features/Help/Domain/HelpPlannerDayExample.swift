import Foundation

/// One Planner day for the help card: a 2 hour Field Service plan, some logged Field Service
/// time, and 1 hour logged in a Credit category that has no plan. The bars come from the
/// real `PlanMatcher`, so the card matches the Planner.
nonisolated struct HelpPlannerDayExample: Equatable, Sendable {
    static let plannedSeconds: TimeInterval = 7_200
    static let unplannedSeconds: TimeInterval = 3_600

    let loggedFieldServiceSeconds: TimeInterval
    let day: PlannerDay

    /// `fieldServiceName` and `creditName` are the names shown on the rows; the caller
    /// passes the localized Field Service name and "LDC".
    init(day calendarDay: CalendarDay, fieldServiceName: String, creditName: String, loggedFieldServiceMinutes: Int) {
        let logged = TimeInterval(max(loggedFieldServiceMinutes, 0) * 60)
        let plan = PlannedItem(
            id: "help-plan", day: calendarDay, duration: Self.plannedSeconds, startMinute: nil,
            categoryName: fieldServiceName, categoryIconName: CategoryKindFact.systemImage(for: .main),
            categoryType: .main, trackerID: nil, color: nil)
        let creditKey =
            "stored:\(creditName)|\(CategoryKindFact.systemImage(for: .separate))|\(TrackerType.separate.rawValue)"

        var loggedTime: [LoggedCategoryTime] = [
            LoggedCategoryTime(
                key: creditKey, name: creditName, iconName: CategoryKindFact.systemImage(for: .separate),
                type: .separate, color: nil, seconds: Self.unplannedSeconds)
        ]
        if logged > 0 {
            loggedTime.append(
                LoggedCategoryTime(
                    key: plan.categoryKey, name: fieldServiceName, iconName: plan.categoryIconName,
                    type: .main, color: nil, seconds: logged))
        }

        self.loggedFieldServiceSeconds = logged
        self.day = PlannerDay(
            id: calendarDay,
            logged: TimeSplit(main: logged, separate: Self.unplannedSeconds),
            planned: TimeSplit(main: Self.plannedSeconds, separate: 0),
            bars: PlanMatcher.bars(plans: [plan], logged: loggedTime),
            isToday: false, isPast: false)
    }

    /// The Field Service plan's bar. Always present.
    var planBar: PlannerBar? { day.bars.first { $0.kind == .plan } }
    /// The Credit category's bar for time with no plan. Always present.
    var unplannedBar: PlannerBar? { day.bars.first { $0.kind == .unplanned } }
}
