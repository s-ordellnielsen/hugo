import Foundation
import Testing

@testable import Hugo

struct TheocraticYearReportBuilderTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()
    private let locale = Locale(identifier: "en_US_POSIX")

    @Test
    func emptyEntriesProduceTwelveEmptyMonthsAndZeroTotals() {
        let report = makeReport(entries: [])
        #expect(report.months.count == 12)
        #expect(!report.hasEntries)
        #expect(report.totalSeconds == 0)
        #expect(report.totalBibleStudies == 0)
        #expect(report.mainDuration == 0)
        #expect(report.separateDuration == 0)
    }

    @Test
    func excludesEntriesOutsideRequestedYear() {
        let report = makeReport(entries: [Entry(date: date(2026, 8, 31), duration: 3_600, tracker: nil)])
        #expect(!report.hasEntries)
        #expect(report.totalSeconds == 0)
    }

    @Test
    func addsSummaryOnlyForMonthsWithEntries() throws {
        let report = makeReport(entries: [Entry(date: date(2026, 9, 1), duration: 3_600, tracker: nil)])
        let september = try #require(report.months.first)
        #expect(september.summary?.totalSeconds == 3_600)
        #expect(report.months.dropFirst().allSatisfy { $0.summary == nil })
    }

    @Test
    func aggregatesTotalsAcrossMonthsAndCategoryTypes() {
        let main = Tracker(name: "Field Service", type: .main, iconName: "figure.walk")
        let separate = Tracker(name: "Bethel", type: .separate, iconName: "building")
        let report = makeReport(entries: [
            Entry(date: date(2026, 9, 1), duration: 3_600, tracker: main, bibleStudies: 1),
            Entry(date: date(2027, 1, 1), duration: 1_800, tracker: separate, bibleStudies: 2),
        ])
        #expect(report.totalSeconds == 5_400)
        #expect(report.totalBibleStudies == 3)
        #expect(report.mainDuration == 3_600)
        #expect(report.separateDuration == 1_800)
    }

    @Test
    func ordersMonthsFromSeptemberThroughAugust() {
        let year = TheocraticYear(startYear: 2026)
        let report = makeReport(for: year, entries: [])
        #expect(report.months.map(\.id) == year.months)
    }

    @Test
    func marksOnlyMonthsAfterNowAsFuture() {
        let report = makeReport(entries: [], now: date(2026, 10, 15))
        #expect(report.months[0].isFuture == false)
        #expect(report.months[1].isFuture == false)
        #expect(report.months[2].isFuture == true)
    }

    @Test
    func monthsWithoutSubmissionsAreNotSubmitted() throws {
        let report = makeReport(entries: [Entry(date: date(2026, 9, 1), duration: 3_600, tracker: nil)])
        let september = try #require(report.months.first)

        #expect(september.submittedReport == nil)
        #expect(!september.isSubmitted)
        // Never submitted, so there is nothing to compare against.
        #expect(september.unreportedChange == nil)
    }

    @Test
    func submittedTransferAndReceivingMonthCountTransferredTimeOnce() {
        let main = Tracker(name: "Field Service", type: .main, iconName: "figure.walk")
        let submission = SubmittedReport(
            year: 2026,
            month: 9,
            submittedAt: date(2026, 10, 1),
            totalBibleStudies: 2,
            reportingLines: [
                .init(
                    typeRaw: TrackerType.main.rawValue,
                    submittedHours: 12,
                    roundingRaw: RoundingRule.transfer.rawValue
                )
            ]
        )
        let report = makeReport(
            entries: [
                Entry(date: date(2026, 9, 1), duration: 12 * 3_600 + 40 * 60, tracker: main),
                Entry(date: date(2026, 10, 1), duration: 5 * 3_600 - 40 * 60, tracker: main),
                Entry(date: date(2026, 10, 2), duration: 40 * 60, tracker: main),
            ],
            submissions: [submission]
        )

        #expect(report.totalSeconds == 17 * 3_600)
        #expect(report.totalBibleStudies == 2)
    }

    @Test
    func submittedRoundedUpLineContributesSubmittedHours() {
        let submission = SubmittedReport(
            year: 2026,
            month: 9,
            submittedAt: date(2026, 10, 1),
            totalBibleStudies: 1,
            reportingLines: [
                .init(
                    typeRaw: TrackerType.main.rawValue,
                    submittedHours: 13,
                    roundingRaw: RoundingRule.up.rawValue
                )
            ]
        )
        let report = makeReport(
            entries: [Entry(date: date(2026, 9, 1), duration: 12 * 3_600 + 40 * 60, tracker: nil)],
            submissions: [submission]
        )

        #expect(report.totalSeconds == 13 * 3_600)
    }

    @Test
    func sentinelSubmissionFallsBackToEntryTotals() {
        let sentinel = SubmittedReport(year: 2026, month: 9, submittedHours: 99)
        let report = makeReport(
            entries: [Entry(date: date(2026, 9, 1), duration: 3_600, tracker: nil)],
            submissions: [sentinel]
        )

        #expect(report.totalSeconds == 3_600)
    }

    @Test
    func legacyRealSubmissionWithoutReportingLinesUsesSubmittedHoursAsMain() {
        let submission = SubmittedReport(
            year: 2026,
            month: 9,
            submittedAt: date(2026, 10, 1),
            submittedHours: 7,
            totalBibleStudies: 3
        )
        let report = makeReport(
            entries: [Entry(date: date(2026, 9, 1), duration: 8 * 3_600, tracker: nil)],
            submissions: [submission]
        )

        #expect(report.totalSeconds == 7 * 3_600)
        #expect(report.mainDuration == 7 * 3_600)
        #expect(report.separateDuration == 0)
        #expect(report.totalBibleStudies == 3)
    }

    @Test
    func submittedHoursSplitByReportingLineType() {
        let submission = SubmittedReport(
            year: 2026,
            month: 9,
            submittedAt: date(2026, 10, 1),
            totalBibleStudies: 4,
            reportingLines: [
                .init(typeRaw: TrackerType.main.rawValue, submittedHours: 4),
                .init(typeRaw: TrackerType.separate.rawValue, typeName: "Bethel", submittedHours: 2),
            ]
        )
        let report = makeReport(
            entries: [Entry(date: date(2026, 9, 1), duration: 7 * 3_600, tracker: nil)],
            submissions: [submission]
        )

        #expect(report.totalSeconds == 6 * 3_600)
        #expect(report.mainDuration == 4 * 3_600)
        #expect(report.separateDuration == 2 * 3_600)
    }

    @Test
    func sentinelSubmissionsAreNotTreatedAsSubmitted() throws {
        let sentinel = SubmittedReport(
            year: 2026,
            month: 9,
            entriesClosedAt: date(2026, 9, 30)
        )
        let report = makeReport(
            entries: [Entry(date: date(2026, 9, 1), duration: 3_600, tracker: nil)],
            submissions: [sentinel]
        )
        let september = try #require(report.months.first)

        #expect(september.submittedReport != nil)
        #expect(!september.isSubmitted)
        // The backfill sentinel must never surface "added after submission"
        // warnings for pre-existing entries.
        #expect(september.unreportedChange == nil)
    }

    @Test
    func realSubmissionMarksTheMonthAsSubmittedWithoutWarnings() throws {
        let entry = Entry(date: date(2026, 9, 1), duration: 3_600, tracker: nil)
        entry.createdAt = date(2026, 9, 1)
        let submission = SubmittedReport(
            year: 2026,
            month: 9,
            firstSubmittedAt: date(2026, 10, 1),
            submittedAt: date(2026, 10, 1),
            entriesClosedAt: date(2026, 9, 30)
        )
        let report = makeReport(entries: [entry], submissions: [submission])
        let september = try #require(report.months.first)

        #expect(september.isSubmitted)
        #expect(september.unreportedChange == nil)
    }

    @Test
    func entriesCreatedAfterSubmissionTriggerTheWarning() throws {
        let entry = Entry(date: date(2026, 9, 5), duration: 3_600, tracker: nil)
        entry.createdAt = date(2026, 10, 2)
        let submission = SubmittedReport(
            year: 2026,
            month: 9,
            firstSubmittedAt: date(2026, 10, 1),
            submittedAt: date(2026, 10, 1),
            entriesClosedAt: date(2026, 10, 1)
        )
        let report = makeReport(entries: [entry], submissions: [submission])
        let september = try #require(report.months.first)

        #expect(september.isSubmitted)
        #expect(september.unreportedChange == .newEntries)
    }

    @Test
    func submissionsAttachToTheirMatchingMonthOnly() throws {
        let submission = SubmittedReport(
            year: 2027,
            month: 1,
            firstSubmittedAt: date(2027, 2, 1),
            submittedAt: date(2027, 2, 1)
        )
        let report = makeReport(entries: [], submissions: [submission])

        #expect(report.months.first { $0.id == YearMonth(year: 2027, month: 1) }?.isSubmitted == true)
        #expect(report.months.filter { $0.isSubmitted }.count == 1)
    }

    @Test
    func duplicateSubmissionsDoNotCrashAndLatestRealSubmissionWins() throws {
        let sentinel = SubmittedReport(
            year: 2026,
            month: 9,
            entriesClosedAt: date(2026, 9, 30)
        )

        let olderSubmission = SubmittedReport(
            year: 2026,
            month: 9,
            firstSubmittedAt: date(2026, 10, 1),
            submittedAt: date(2026, 10, 1),
            entriesClosedAt: date(2026, 9, 30)
        )

        let latestSubmission = SubmittedReport(
            year: 2026,
            month: 9,
            firstSubmittedAt: date(2026, 10, 1),
            submittedAt: date(2026, 10, 3),
            entriesClosedAt: date(2026, 10, 2)
        )

        let report = makeReport(
            entries: [],
            submissions: [
                sentinel,
                olderSubmission,
                latestSubmission,
            ]
        )

        let september = try #require(report.months.first)

        #expect(september.submittedReport === latestSubmission)
        #expect(september.isSubmitted)
    }

    @Test
    func duplicateSentinelsPreferTheOneWithLatestEntriesClosedAt() throws {
        let olderSentinel = SubmittedReport(
            year: 2026,
            month: 9,
            entriesClosedAt: date(2026, 9, 20)
        )

        let latestSentinel = SubmittedReport(
            year: 2026,
            month: 9,
            entriesClosedAt: date(2026, 9, 30)
        )

        let report = makeReport(
            entries: [],
            submissions: [
                olderSentinel,
                latestSentinel,
            ]
        )

        let september = try #require(report.months.first)

        #expect(september.submittedReport === latestSentinel)
        #expect(!september.isSubmitted)
    }

    @Test
    func invalidOptionalSubmissionIsIgnored() throws {
        let invalidSubmission = SubmittedReport(
            year: 2026,
            month: 9
        )

        invalidSubmission.year = nil

        let report = makeReport(
            entries: [],
            submissions: [invalidSubmission]
        )

        let september = try #require(report.months.first)

        #expect(september.submittedReport == nil)
    }

    @Test
    func theLastDayOfAugustIsInTheYearAndSeptemberFirstIsNot() throws {
        let report = makeReport(entries: [
            Entry(date: date(2027, 8, 31), duration: 3_600, tracker: nil),
            Entry(date: date(2027, 9, 1), duration: 7_200, tracker: nil),
        ])
        let august = try #require(report.months.last)

        #expect(august.id == YearMonth(year: 2027, month: 8))
        #expect(august.summary?.totalSeconds == 3_600)
        #expect(report.totalSeconds == 3_600)
    }

    @Test
    func aYearOfOnlySubmittedMonthsTotalsTheReportedHoursWithoutEntries() {
        func submission(month: Int, year: Int, hours: Int) -> SubmittedReport {
            SubmittedReport(
                year: year,
                month: month,
                submittedAt: date(year, month + 1, 1),
                reportingLines: [
                    .init(typeRaw: TrackerType.main.rawValue, submittedHours: hours, roundingRaw: "")
                ]
            )
        }
        let report = makeReport(
            entries: [],
            submissions: [
                submission(month: 9, year: 2026, hours: 13),
                submission(month: 10, year: 2026, hours: 7),
            ]
        )

        #expect(report.months.filter(\.isSubmitted).count == 2)
        #expect(!report.hasEntries)
        #expect(report.mainDuration == 20 * 3_600)
        #expect(report.totalSeconds == 20 * 3_600)
    }

    @Test
    func groupsEntriesByMonthAtYearBoundaries() throws {
        let report = makeReport(entries: [
            Entry(date: date(2026, 8, 31), duration: 900, tracker: nil),
            Entry(date: date(2026, 9, 1), duration: 3_600, tracker: nil),
            Entry(date: date(2027, 8, 31), duration: 1_800, tracker: nil),
            Entry(date: date(2027, 9, 1), duration: 7_200, tracker: nil),
        ])
        let september = try #require(report.months.first)
        let august = try #require(report.months.last)

        #expect(september.id == YearMonth(year: 2026, month: 9))
        #expect(september.summary?.totalSeconds == 3_600)
        #expect(august.id == YearMonth(year: 2027, month: 8))
        #expect(august.summary?.totalSeconds == 1_800)
        #expect(report.months.dropFirst().dropLast().allSatisfy { $0.summary == nil })
        #expect(report.totalSeconds == 5_400)
    }

    @Test
    func categoryTotalsSumTheYearLongestFirst() {
        let field = Tracker(name: "Field Service", type: .main, iconName: "figure.walk")
        let bethel = Tracker(name: "Bethel", type: .separate, iconName: "building")
        let report = makeReport(entries: [
            Entry(date: date(2026, 9, 1), duration: 3_600, tracker: field),
            Entry(date: date(2026, 9, 2), duration: 7_200, tracker: bethel),
            Entry(date: date(2026, 10, 3), duration: 7_200, tracker: field),
        ])
        let totals = report.categoryTotals
        #expect(totals.map(\.name) == ["Field Service", "Bethel"])
        #expect(totals.map(\.duration) == [10_800, 7_200])
    }

    @Test
    func categoryTotalsAreEmptyForAnEmptyYear() {
        #expect(makeReport(entries: []).categoryTotals.isEmpty)
    }

    private func makeReport(entries: [Entry]) -> TheocraticYearReport {
        makeReport(for: TheocraticYear(startYear: 2026), entries: entries, now: date(2026, 10, 15))
    }

    private func makeReport(entries: [Entry], submissions: [SubmittedReport]) -> TheocraticYearReport {
        TheocraticYearReportBuilder.report(
            for: TheocraticYear(startYear: 2026),
            entries: entries,
            submissions: submissions,
            now: date(2026, 10, 15),
            calendar: calendar,
            locale: locale
        )
    }

    private func makeReport(entries: [Entry], now: Date) -> TheocraticYearReport {
        makeReport(for: TheocraticYear(startYear: 2026), entries: entries, now: now)
    }

    private func makeReport(for year: TheocraticYear, entries: [Entry]) -> TheocraticYearReport {
        makeReport(for: year, entries: entries, now: date(2026, 10, 15))
    }

    private func makeReport(for year: TheocraticYear, entries: [Entry], now: Date) -> TheocraticYearReport {
        TheocraticYearReportBuilder.report(
            for: year,
            entries: entries,
            now: now,
            calendar: calendar,
            locale: locale
        )
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }
}
