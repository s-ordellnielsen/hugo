import Foundation
import Testing

@testable import Hugo

@MainActor
struct ServiceMonthHandEnteredTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    private let september = YearMonth(year: 2026, month: 9)
    private let now = Date(timeIntervalSince1970: 1_796_000_000)

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    /// A September report typed in by hand: 40 h Field Service and 10 h of one Credit line.
    private func handEnteredSeptember() -> SubmittedReport {
        let sentAt = date(2026, 10, 1)
        let report = SubmittedReport(
            year: 2026, month: 9,
            firstSubmittedAt: sentAt, submittedAt: sentAt, entriesClosedAt: sentAt,
            actualTotalSeconds: 50 * 3_600,
            submittedHours: 50,
            totalBibleStudies: 0,
            reportingLines: [
                .init(
                    typeRaw: TrackerType.main.rawValue, typeName: "", durationInSeconds: 40 * 3_600,
                    submittedHours: 40),
                .init(
                    typeRaw: TrackerType.separate.rawValue, typeName: "Bible school",
                    durationInSeconds: 10 * 3_600, submittedHours: 10),
            ]
        )
        report.originRaw = ReportOrigin.handEntered.rawValue
        return report
    }

    /// The same shape as a hand-entered report, but built from entries and sent.
    private func sentSeptember() -> SubmittedReport {
        let report = handEnteredSeptember()
        report.originRaw = ReportOrigin.sent.rawValue
        return report
    }

    private func septemberEntry(createdAt: Date) -> Entry {
        let entry = Entry(date: date(2026, 9, 5), duration: 3_600, tracker: nil)
        entry.createdAt = createdAt
        return entry
    }

    private func september(
        _ entries: [Entry], _ submissions: [SubmittedReport], schoolCredits: [SchoolCredit] = []
    ) -> ServiceMonth {
        ServiceMonth.make(
            september, entries: entries, submissions: submissions, schoolCredits: schoolCredits,
            now: now, calendar: calendar)
    }

    @Test
    func handEnteredMonthIsSubmittedWithoutEntriesAndNeverOutOfDate() {
        let month = september([], [handEnteredSeptember()])

        #expect(month.isSubmitted)
        #expect(month.isHandEntered)
        #expect(month.unreportedChange == nil)
        #expect(month.adjustments == nil)
        #expect(!month.canSubmitFromEntries)
        #expect(month.contribution.total == 50 * 3_600)
        #expect(month.contribution.main == 40 * 3_600)
        #expect(month.contribution.separate == 10 * 3_600)
    }

    @Test
    func entryAddedAfterTheHandEnteredReportIsNotCounted() {
        let entry = septemberEntry(createdAt: date(2026, 11, 1))
        let month = september([entry], [handEnteredSeptember()])

        #expect(month.unreportedChange == nil)
        #expect(!month.isUnreported(entry))
        #expect(month.contribution.total == 50 * 3_600)
    }

    @Test
    func schoolCreditInAHandEnteredMonthAddsToTheTotal() {
        let credit = SchoolCredit(schoolID: "pioneer-service-school", month: september, hours: 5)
        let month = september([], [handEnteredSeptember()], schoolCredits: [credit])

        #expect(month.contribution.total == 55 * 3_600)
        #expect(month.contribution.schoolCredit == 5 * 3_600)
    }

    @Test
    func sentReportKeepsTodaysBehaviourForLaterEntries() {
        let entry = septemberEntry(createdAt: date(2026, 11, 1))
        let month = september([entry], [sentSeptember()])

        #expect(!month.isHandEntered)
        #expect(month.canSubmitFromEntries)
        #expect(month.unreportedChange == .newEntries)
        #expect(month.isUnreported(entry))
    }

    @Test
    func theYearTotalAddsHandEnteredMonthsWithoutEntries() {
        let october = SubmittedReport(
            year: 2026, month: 10,
            firstSubmittedAt: date(2026, 11, 1), submittedAt: date(2026, 11, 1),
            entriesClosedAt: date(2026, 11, 1),
            submittedHours: 30,
            reportingLines: [
                .init(
                    typeRaw: TrackerType.main.rawValue, typeName: "", durationInSeconds: 30 * 3_600,
                    submittedHours: 30)
            ]
        )
        october.originRaw = ReportOrigin.handEntered.rawValue

        let report = TheocraticYearReportBuilder.report(
            for: TheocraticYear.containing(date(2026, 9, 15), calendar: calendar),
            entries: [],
            submissions: [handEnteredSeptember(), october],
            now: now,
            calendar: calendar
        )

        #expect(report.totalSeconds == (50 + 30) * 3_600)
    }
}
