import Foundation

/// Which months the earlier months editor lists, which are locked, and which lines it shows.
nonisolated enum EarlierMonthsPlan {
    /// 31 days times 24 hours.
    static let maximumHours = 744

    /// The months of `year` before the current month. A past year lists all twelve, a future year none.
    static func months(in year: TheocraticYear, now: Date, calendar: Calendar) -> [YearMonth] {
        let current = now.yearMonth(using: calendar)
        return year.months.filter { $0 < current }
    }

    /// The reason a month cannot be typed, or nil when it is editable.
    static func lock(for month: YearMonth, source: EarlierMonthsSource) -> EarlierMonthLock? {
        if source.sentMonths.contains(month) { return .sent }
        if source.monthsWithEntries.contains(month) { return .hasEntries }
        return nil
    }

    /// The Field Service line, then the Credit lines, then any line id a hand-entered report
    /// holds that no Credit category has now (a deleted or renamed category), so editing never drops hours.
    static func lines(source: EarlierMonthsSource) -> [EarlierMonthsLine] {
        let fieldService = EarlierMonthsLine(id: "", type: .main, name: "", iconName: "figure.walk")
        var lines = [fieldService] + source.creditLines
        let known = Set(lines.map(\.id))
        let orphanIDs = Set(source.handEntered.values.flatMap(\.keys)).subtracting(known)
        for id in orphanIDs.sorted() {
            lines.append(EarlierMonthsLine(id: id, type: .separate, name: id, iconName: "tag.fill"))
        }
        return lines
    }
}
