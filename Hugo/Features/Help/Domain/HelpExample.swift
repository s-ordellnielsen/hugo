/// A custom block an article asks for with a Markdown directive.
nonisolated enum HelpExample: Sendable, Equatable {
    /// `@RoundingExample(rule: up, minutes: 90)`
    case rounding(rule: RoundingRule, minutes: Int)
    /// `@CreditLimitExample`
    case creditLimit
    /// `@ReportMessageExample`
    case reportMessage
    /// `@PlannerDayExample`
    case plannerDay
    /// `@YearTotalExample`
    case yearTotal
}
