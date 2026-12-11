import Foundation

/// The numbers in the year total card: September's 50 hours 40 minutes submitted under one
/// rounding rule, October's 48 hours not submitted yet, and what each adds to the year total.
/// September uses `HelpRoundingExample`, so it follows `ReportingLineCalculator`. A submitted
/// month adds its reported hours and a month not submitted adds its logged time, carried-in
/// entries included, as `ServiceMonth.contribution` does.
nonisolated struct HelpYearTotalExample: Equatable, Sendable {
    /// 50 hours 40 minutes, in minutes.
    static let septemberLoggedMinutes = 3_040
    static let septemberLoggedSeconds: TimeInterval = 182_400
    /// 48 hours, before any carried-in time.
    static let octoberLoggedSeconds: TimeInterval = 172_800

    let rule: RoundingRule
    /// September and October of the given theocratic year.
    let september: YearMonth
    let october: YearMonth
    /// What September's report says, after the rounding rule.
    let septemberReportedSeconds: TimeInterval
    /// September's remainder that Transfer carried into October; 0 for the other rules.
    let octoberCarriedInSeconds: TimeInterval

    init(rule: RoundingRule, year: TheocraticYear) {
        let rounding = HelpRoundingExample(rule: rule, minutes: Self.septemberLoggedMinutes)
        self.rule = rule
        self.september = year.months[0]
        self.october = year.months[1]
        self.septemberReportedSeconds = rounding.submittedSeconds
        self.octoberCarriedInSeconds = rounding.transferredSeconds ?? 0
    }

    /// October's logged time including the carried-in entry.
    var octoberCountedSeconds: TimeInterval { Self.octoberLoggedSeconds + octoberCarriedInSeconds }
    var yearTotalSeconds: TimeInterval { septemberReportedSeconds + octoberCountedSeconds }
}
