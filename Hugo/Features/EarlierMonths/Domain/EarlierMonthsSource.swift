import Foundation

/// What the earlier months editor needs to know about a theocratic year's stored data.
nonisolated struct EarlierMonthsSource: Sendable {
    /// Months with at least one entry.
    var monthsWithEntries: Set<YearMonth> = []
    /// Months whose canonical report was sent from entries.
    var sentMonths: Set<YearMonth> = []
    /// Typed hours per line id for each month whose canonical report is hand-entered.
    var handEntered: [YearMonth: [String: Int]] = [:]
    /// One line per Credit category, sorted by name.
    var creditLines: [EarlierMonthsLine] = []
}
