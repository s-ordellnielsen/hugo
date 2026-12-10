import Foundation

/// One finished or running month on the year details screen: the time it counts
/// toward the yearly goal, and what it adds to the year total.
nonisolated struct YearDetailMonthLine: Identifiable {
    let month: ServiceMonth
    /// Counted time with a yearly goal, the month's total without one.
    let countedSeconds: TimeInterval
    let totalSeconds: TimeInterval

    var id: YearMonth { month.id }

    /// The total is shown under the counted time only when the two differ. Without a yearly goal they are equal.
    var showsTotal: Bool {
        abs(totalSeconds - countedSeconds) >= YearlyGoalProgress.differenceThreshold
    }

    /// One line per month that has started, oldest first.
    static func lines(report: TheocraticYearReport, progress: YearlyGoalProgress?) -> [YearDetailMonthLine] {
        let counted = Dictionary(
            uniqueKeysWithValues: (progress?.months ?? []).map { ($0.id, $0.creditedSeconds) })
        return report.months
            .filter { !$0.isFuture }
            .map { month in
                let total = month.contribution.total
                return YearDetailMonthLine(
                    month: month,
                    countedSeconds: counted[month.id] ?? total,
                    totalSeconds: total)
            }
    }
}
