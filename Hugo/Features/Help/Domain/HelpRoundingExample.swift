import Foundation

/// The numbers in a rounding example, computed by the same calculator the
/// Submit Report screen uses so the article cannot drift from the app.
nonisolated struct HelpRoundingExample: Equatable, Sendable {
    let rule: RoundingRule
    let loggedSeconds: TimeInterval
    /// The whole hours submitted on the Field Service line.
    let submittedHours: Int
    /// The remainder moved to next month; nil unless the rule is transfer and there is a remainder.
    let transferredSeconds: TimeInterval?

    init(rule: RoundingRule, minutes: Int) {
        let line = ReportingLine(
            id: "", type: .main, name: "", iconName: "figure.walk",
            actualSeconds: TimeInterval(minutes * 60), carriedInSeconds: 0, carriedInFrom: [])
        let result = ReportingLineCalculator.compute(line, rule: rule)
        self.rule = rule
        self.loggedSeconds = line.actualSeconds
        self.submittedHours = result.submittedHours
        if case .transferred(let seconds) = result.disposition {
            self.transferredSeconds = seconds
        } else {
            self.transferredSeconds = nil
        }
    }

    var submittedSeconds: TimeInterval { TimeInterval(submittedHours) * 3_600 }
}
