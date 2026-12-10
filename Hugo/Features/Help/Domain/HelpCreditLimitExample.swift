import Foundation

/// The arithmetic of the "Try it" card: what counts toward the goal for one
/// month of Field Service and Credit-category hours. The rule comes from the
/// regular pioneer status, so no number is written here.
nonisolated struct HelpCreditLimitExample: Equatable, Sendable {
    var rule: YearlyGoalRule
    var fieldServiceHours: Int
    var creditHours: Int

    /// The rule for a regular pioneer (50 hours plus a 5 hour Credit allowance); nil if the status table lost it.
    static var regularPioneerRule: YearlyGoalRule? {
        PublisherStatus.status(for: "regular-pioneer")?.yearlyGoalRule
    }

    var fieldServiceSeconds: TimeInterval { TimeInterval(fieldServiceHours) * 3_600 }
    var creditSeconds: TimeInterval { TimeInterval(creditHours) * 3_600 }
    /// Everything sent on the report.
    var sentSeconds: TimeInterval { fieldServiceSeconds + creditSeconds }
    /// Counted toward the yearly goal.
    var countedSeconds: TimeInterval { rule.creditedSeconds(main: fieldServiceSeconds, separate: creditSeconds) }
    /// Sent on the report but not counted.
    var onlyReportedSeconds: TimeInterval { sentSeconds - countedSeconds }
    /// Where counting stops: the monthly goal plus the Credit allowance.
    var limitSeconds: TimeInterval { rule.monthlyGoalSeconds + rule.separateAllowanceSeconds }
    /// The bar's full width: the larger of sent time and the limit, plus 10 percent.
    var scaleSeconds: TimeInterval { max(sentSeconds, limitSeconds) * 1.1 }

    var countedFraction: Double { fraction(countedSeconds) }
    var sentFraction: Double { fraction(sentSeconds) }
    var limitFraction: Double { fraction(limitSeconds) }

    private func fraction(_ seconds: TimeInterval) -> Double {
        scaleSeconds > 0 ? seconds / scaleSeconds : 0
    }
}
