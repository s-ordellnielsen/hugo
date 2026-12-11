import Foundation

/// One month together with its entries and its canonical report. Every screen
/// that shows a month reads submitted state, unreported changes and the year
/// contribution from here.
nonisolated struct ServiceMonth: Identifiable {
    /// How a submitted month differs from the report that was sent.
    enum UnreportedChange: Equatable, Sendable {
        /// At least one entry was created after the report was sent. Those
        /// entries answer true to `isUnreported(_:)`.
        case newEntries
        /// No entry is newer than the report, but the month's line totals, Bible
        /// studies or school credit no longer match it.
        case changedTotals
    }

    let id: YearMonth
    let displayName: String
    let summary: MonthlyReportSummary?
    let isFuture: Bool
    /// The canonical stored report. It can be a placeholder; use `isSubmitted`.
    let submittedReport: SubmittedReport?
    /// Nil when the month was never submitted or still matches its report.
    let unreportedChange: UnreportedChange?
    /// Whole hours of school credit the month has now, summed over its
    /// school credits. A submitted month counts its report's
    /// `schoolCreditHours` instead; a difference is an unreported change.
    let schoolCreditHours: Int

    var isSubmitted: Bool {
        submittedReport?.isSubmitted ?? false
    }

    /// True when the month's report was typed in by hand, with no entries behind it.
    var isHandEntered: Bool {
        submittedReport?.isHandEntered ?? false
    }

    /// False for a hand-entered month: it is never built from entries, because
    /// that would replace the typed hours with the month's entries.
    var canSubmitFromEntries: Bool {
        !isHandEntered
    }

    /// The title of the action that sends this month's report: submit it,
    /// submit an updated report after changes, or submit it again.
    var submitActionTitle: LocalizedStringResource {
        guard isSubmitted else { return "report.submit.button" }
        return unreportedChange == nil ? "report.submit.again.button" : "report.submit.updated.button"
    }

    /// True when the month was submitted and `entry` was created after the report was sent.
    func isUnreported(_ entry: Entry) -> Bool {
        guard isSubmitted, !isHandEntered, let submittedReport else { return false }
        return entry.createdAt > submittedReport.entriesCutoff
    }

    /// What this month adds to the year total: reported hours and reported school
    /// credit when submitted, logged time and current school credit otherwise.
    var contribution: MonthContribution {
        if let submission = submittedReport, submission.isSubmitted {
            let studies = submission.totalBibleStudies ?? 0
            // A hand-entered report stores no school credit, so the month's live credit counts.
            let credit =
                isHandEntered
                ? TimeInterval(schoolCreditHours) * 3_600
                : TimeInterval(submission.schoolCreditHours ?? 0) * 3_600

            guard !submission.reportingLines.isEmpty else {
                let main = TimeInterval(submission.submittedHours ?? 0) * 3_600
                return MonthContribution(
                    total: main + credit, main: main, separate: 0, bibleStudies: studies, schoolCredit: credit)
            }

            let main = submission.reportingLines
                .filter { $0.type == .main }
                .reduce(0) { $0 + TimeInterval($1.submittedHours) * 3_600 }
            let separate = submission.reportingLines
                .filter { $0.type == .separate }
                .reduce(0) { $0 + TimeInterval($1.submittedHours) * 3_600 }
            return MonthContribution(
                total: main + separate + credit, main: main, separate: separate, bibleStudies: studies,
                schoolCredit: credit)
        }

        let credit = TimeInterval(schoolCreditHours) * 3_600
        guard let summary else {
            return MonthContribution(total: credit, main: 0, separate: 0, bibleStudies: 0, schoolCredit: credit)
        }

        return MonthContribution(
            total: summary.totalSeconds + credit,
            main: summary.mainDuration,
            separate: summary.separateDuration,
            bibleStudies: summary.totalBibleStudies,
            schoolCredit: credit
        )
    }

    /// What rounding did to the month's submitted report, or nil when the
    /// month isn't submitted, its report has no saved lines, or nothing was
    /// rounded or transferred.
    var adjustments: ReportAdjustments? {
        guard isSubmitted, !isHandEntered, let report = submittedReport, !report.reportingLines.isEmpty else {
            return nil
        }
        let adjustments = ReportAdjustments(lines: report.reportingLines)
        return adjustments.isEmpty ? nil : adjustments
    }

    /// The month's carried-in time, or nil when it has none.
    var carriedIn: CarriedInTime? {
        CarriedInTime(entries: summary?.entries ?? [])
    }

    static func make(
        _ month: YearMonth,
        entries: [Entry],
        submissions: [SubmittedReport],
        trackers: [Tracker] = [],
        schoolCredits: [SchoolCredit] = [],
        now: Date = .now,
        calendar: Calendar = .current,
        locale: Locale = .current,
        userDefaults: UserDefaults = .standard
    ) -> ServiceMonth {
        let monthEntries = entries.filter { $0.date.yearMonth(using: calendar) == month }
        let summary = MonthlyReportBuilder.summaries(
            from: monthEntries, calendar: calendar, locale: locale, trackers: trackers,
            defaultCategoryID: userDefaults.string(forKey: UserDefaultsKeys.defaultCategoryID)
        ).first
        let report = SubmittedReportSelection.canonical(for: month, in: submissions)
        let schoolCreditHours = SchoolCreditLine.totalHours(
            SchoolCreditLine.lines(from: schoolCredits, in: month))
        return ServiceMonth(
            id: month,
            displayName: summary?.displayName ?? month.monthYearString(locale: locale, calendar: calendar),
            summary: summary,
            isFuture: month > now.yearMonth(using: calendar),
            submittedReport: report,
            unreportedChange: unreportedChange(
                report: report, monthEntries: monthEntries, schoolCreditHours: schoolCreditHours, calendar: calendar),
            schoolCreditHours: schoolCreditHours
        )
    }

    /// How the month differs from its submitted report, or nil when it was
    /// never submitted (no report, or a V8 to V9 placeholder) or still matches.
    /// `.newEntries` means an entry was created after the submission's
    /// `entriesClosedAt` cutoff. `.changedTotals` means no entry is newer, but
    /// the month's current per-line totals or Bible studies differ from what was
    /// submitted. The comparison applies only to reports whose stored lines add
    /// up to their `actualTotalSeconds`; reports migrated from V10 may not, and
    /// keep the creation-time rule alone. A hand-entered report has no entries
    /// to compare with, so it is never out of date.
    private static func unreportedChange(
        report: SubmittedReport?, monthEntries: [Entry], schoolCreditHours: Int, calendar: Calendar
    ) -> UnreportedChange? {
        guard let report, report.isSubmitted else { return nil }
        // A hand-entered report has no entries to compare with, so it is never out of date.
        if report.isHandEntered { return nil }
        let cutoff = report.entriesCutoff
        if monthEntries.contains(where: { $0.createdAt > cutoff }) { return .newEntries }
        if (report.schoolCreditHours ?? 0) != schoolCreditHours { return .changedTotals }
        guard isComparable(report), hasChangedTotals(report: report, monthEntries: monthEntries, calendar: calendar)
        else { return nil }
        return .changedTotals
    }

    private static let toleranceSeconds: TimeInterval = 1

    private static func isComparable(_ report: SubmittedReport) -> Bool {
        guard !report.reportingLines.isEmpty, let actual = report.actualTotalSeconds else { return false }
        let storedTotal = report.reportingLines.reduce(0) { $0 + $1.durationInSeconds }
        return abs(storedTotal - actual) < toleranceSeconds
    }

    private static func hasChangedTotals(report: SubmittedReport, monthEntries: [Entry], calendar: Calendar) -> Bool {
        let bibleStudies = monthEntries.reduce(0) { $0 + $1.bibleStudies }
        if bibleStudies != (report.totalBibleStudies ?? 0) { return true }

        let stored = Dictionary(report.reportingLines.map { ($0.id, $0.durationInSeconds) }, uniquingKeysWith: +)
        let current = Dictionary(
            ReportingLineCalculator.lines(from: monthEntries, calendar: calendar).map { ($0.id, $0.actualSeconds) },
            uniquingKeysWith: +)
        let ids = Set(stored.keys).union(current.keys)
        return ids.contains { abs((stored[$0] ?? 0) - (current[$0] ?? 0)) >= toleranceSeconds }
    }
}
