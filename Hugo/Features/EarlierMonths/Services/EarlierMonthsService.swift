import Foundation
import SwiftData

/// Reads and writes the hand-entered reports of the earlier months editor.
@MainActor
struct EarlierMonthsService {
    private let context: ModelContext
    private let calendar: Calendar

    init(context: ModelContext, calendar: Calendar = .current) {
        self.context = context
        self.calendar = calendar
    }

    /// Reads what the editor needs for `year`.
    func load(year: TheocraticYear) throws -> EarlierMonthsSource {
        let range = year.dateRange(calendar: calendar)
        let start = range.lowerBound
        let end = range.upperBound
        let entries = try context.fetch(
            FetchDescriptor<Entry>(predicate: #Predicate { $0.date >= start && $0.date < end }))

        var source = EarlierMonthsSource()
        source.monthsWithEntries = Set(entries.map { $0.date.yearMonth(using: calendar) })

        let reports = try context.fetch(FetchDescriptor<SubmittedReport>())
        let canonical = SubmittedReportSelection.canonicalByMonth(reports)
        for month in year.months {
            guard let report = canonical[month], report.isSubmitted else { continue }
            if report.isHandEntered {
                source.handEntered[month] = report.reportingLines.reduce(into: [String: Int]()) {
                    $0[$1.id, default: 0] += $1.submittedHours
                }
            } else {
                source.sentMonths.insert(month)
            }
        }

        let trackers = try context.fetch(FetchDescriptor<Tracker>())
        let creditTrackers = trackers.filter { $0.type == .separate }
        let byName = creditTrackers.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        source.creditLines = byName.map {
            EarlierMonthsLine(id: $0.name, type: .separate, name: $0.name, iconName: $0.iconName)
        }
        return source
    }

    /// Writes the typed hours for `months` only. A month with entries, or with a sent report,
    /// is never written. A month whose lines are all 0 loses its hand-entered report.
    func save(
        _ hours: [YearMonth: [String: Int]],
        lines: [EarlierMonthsLine],
        months: [YearMonth],
        now: Date
    ) throws {
        let entries = try context.fetch(FetchDescriptor<Entry>())
        let monthsWithEntries = Set(entries.map { $0.date.yearMonth(using: calendar) })
        let reports = try context.fetch(FetchDescriptor<SubmittedReport>())
        let canonical = SubmittedReportSelection.canonicalByMonth(reports)

        for month in months where !monthsWithEntries.contains(month) {
            let existing = canonical[month]
            if let existing, existing.isSubmitted, !existing.isHandEntered { continue }

            let monthHours = hours[month] ?? [:]
            let typed = lines.filter { (monthHours[$0.id] ?? 0) > 0 }
            guard !typed.isEmpty else {
                if let existing, existing.isHandEntered { context.delete(existing) }
                continue
            }

            let typedHours = Dictionary(uniqueKeysWithValues: typed.map { ($0.id, monthHours[$0.id] ?? 0) })
            if let existing, existing.isHandEntered, storedHours(of: existing) == typedHours { continue }

            let reportingLines = typed.map { line in
                let lineHours = monthHours[line.id] ?? 0
                return SubmittedReport.SubmittedReportingLine(
                    typeRaw: line.type.rawValue,
                    typeName: line.id,
                    durationInSeconds: Double(lineHours) * 3_600,
                    submittedHours: lineHours,
                    roundingRaw: ""
                )
            }

            let report: SubmittedReport
            if let existing {
                report = existing
            } else {
                report = SubmittedReport(year: month.year, month: month.month)
                context.insert(report)
            }
            if report.firstSubmittedDate == nil { report.firstSubmittedAt = now }
            report.originRaw = ReportOrigin.handEntered.rawValue
            report.submittedAt = now
            report.entriesClosedAt = now
            report.actualTotalSeconds = reportingLines.reduce(0) { $0 + $1.durationInSeconds }
            report.submittedHours = reportingLines.reduce(0) { $0 + $1.submittedHours }
            report.totalBibleStudies = 0
            report.schoolCreditHours = nil
            report.reportingLines = reportingLines
        }
        try context.save()
    }

    private func storedHours(of report: SubmittedReport) -> [String: Int] {
        report.reportingLines.reduce(into: [String: Int]()) { $0[$1.id, default: 0] += $1.submittedHours }
    }
}
