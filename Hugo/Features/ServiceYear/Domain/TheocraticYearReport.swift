import Foundation

nonisolated struct TheocraticYearReport {
    let year: TheocraticYear
    let months: [ServiceMonth]
    let totalSeconds: TimeInterval
    let totalBibleStudies: Int
    let mainDuration: TimeInterval
    let separateDuration: TimeInterval
    let schoolCreditSeconds: TimeInterval

    var hasEntries: Bool { months.contains { $0.summary != nil } }

    /// Logged time per category over the whole year, longest first. Categories
    /// without time are left out.
    var categoryTotals: [MonthlyCategorySummary] {
        var totals: [String: MonthlyCategorySummary] = [:]
        for category in months.flatMap({ $0.summary?.categories ?? [] }) {
            let sum = (totals[category.id]?.duration ?? 0) + category.duration
            totals[category.id] = MonthlyCategorySummary(
                id: category.id, name: category.name, iconName: category.iconName,
                type: category.type, duration: sum)
        }
        return totals.values
            .filter { $0.duration > 0 }
            .sorted { ($1.duration, $0.name) < ($0.duration, $1.name) }
    }
}
