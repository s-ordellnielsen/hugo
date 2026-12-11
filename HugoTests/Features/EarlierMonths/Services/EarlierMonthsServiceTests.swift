import Foundation
import SwiftData
import Testing

@testable import Hugo

@MainActor
struct EarlierMonthsServiceTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()
    private let now = Date(timeIntervalSince1970: 1_796_000_000)
    private let later = Date(timeIntervalSince1970: 1_796_100_000)

    private let september = YearMonth(year: 2026, month: 9)
    private let october = YearMonth(year: 2026, month: 10)
    private let fieldService = EarlierMonthsLine(id: "", type: .main, name: "", iconName: "figure.walk")
    private let bible = EarlierMonthsLine(
        id: "Bible school", type: .separate, name: "Bible school", iconName: "tag.fill")

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func makeService() throws -> (ModelContainer, EarlierMonthsService) {
        let container = try InMemoryModelContainer.make()
        return (container, EarlierMonthsService(context: container.mainContext, calendar: calendar))
    }

    private func reports(_ context: ModelContext) throws -> [SubmittedReport] {
        try context.fetch(FetchDescriptor<SubmittedReport>())
    }

    @Test
    func saveCreatesAHandEnteredReportWithTheTypedHours() throws {
        let (container, service) = try makeService()
        let context = container.mainContext

        try service.save(
            [september: ["": 40, "Bible school": 10]], lines: [fieldService, bible], months: [september], now: now)

        let report = try #require(try reports(context).first)
        #expect(try reports(context).count == 1)
        #expect(report.origin == .handEntered)
        #expect(report.isSubmitted)
        #expect(report.submittedAt == now)
        #expect(report.firstSubmittedAt == now)
        #expect(report.entriesClosedAt == now)
        #expect(report.reportingLines.count == 2)
        #expect(report.reportingLines.map(\.durationInSeconds) == [40 * 3_600, 10 * 3_600])
        #expect(report.reportingLines.first?.roundingRaw == "")
        #expect(report.submittedHours == 50)
        #expect(report.schoolCreditHours == nil)
        #expect(report.totalBibleStudies == 0)
        #expect((report.generatedEntries ?? []).isEmpty)
    }

    @Test
    func monthWithAllZerosCreatesNothing() throws {
        let (container, service) = try makeService()

        try service.save([september: ["": 0]], lines: [fieldService], months: [september], now: now)

        #expect(try reports(container.mainContext).isEmpty)
    }

    @Test
    func savingAgainWithChangedHoursUpdatesTheSameRow() throws {
        let (container, service) = try makeService()
        let context = container.mainContext
        try service.save([september: ["": 40]], lines: [fieldService], months: [september], now: now)

        try service.save([september: ["": 42]], lines: [fieldService], months: [september], now: later)

        let all = try reports(context)
        #expect(all.count == 1)
        #expect(all.first?.submittedHours == 42)
        #expect(all.first?.firstSubmittedAt == now)
        #expect(all.first?.submittedAt == later)
    }

    @Test
    func savingIdenticalHoursLeavesTheSubmissionDateUnchanged() throws {
        let (container, service) = try makeService()
        let context = container.mainContext
        try service.save([september: ["": 40]], lines: [fieldService], months: [september], now: now)

        try service.save([september: ["": 40]], lines: [fieldService], months: [september], now: later)

        #expect(try reports(context).first?.submittedAt == now)
    }

    @Test
    func savingAllZerosDeletesAnExistingHandEnteredReport() throws {
        let (container, service) = try makeService()
        let context = container.mainContext
        try service.save([september: ["": 40]], lines: [fieldService], months: [september], now: now)

        try service.save([september: ["": 0]], lines: [fieldService], months: [september], now: later)

        #expect(try reports(context).isEmpty)
    }

    @Test
    func anExistingSentReportIsNeverChanged() throws {
        let (container, service) = try makeService()
        let context = container.mainContext
        let sent = SubmittedReport(
            year: 2026, month: 9, firstSubmittedAt: now, submittedAt: now, entriesClosedAt: now, submittedHours: 12)
        sent.originRaw = ReportOrigin.sent.rawValue
        context.insert(sent)
        try context.save()

        try service.save([september: ["": 40]], lines: [fieldService], months: [september], now: later)

        let all = try reports(context)
        #expect(all.count == 1)
        #expect(all.first?.submittedHours == 12)
        #expect(all.first?.origin == .sent)
    }

    @Test
    func aMonthWithEntriesIsNeverWritten() throws {
        let (container, service) = try makeService()
        let context = container.mainContext
        let entry = Entry(date: date(2026, 9, 5), duration: 3_600, tracker: nil)
        context.insert(entry)
        try context.save()

        try service.save([september: ["": 40]], lines: [fieldService], months: [september], now: now)

        #expect(try reports(context).isEmpty)
    }

    @Test
    func anExistingPlaceholderIsReusedNotDuplicated() throws {
        let (container, service) = try makeService()
        let context = container.mainContext
        context.insert(SubmittedReport(year: 2026, month: 9))
        try context.save()

        try service.save([september: ["": 40]], lines: [fieldService], months: [september], now: now)

        let all = try reports(context)
        #expect(all.count == 1)
        #expect(all.first?.origin == .handEntered)
        #expect(all.first?.submittedHours == 40)
    }

    @Test
    func aMonthOutsideTheListIsNeverWritten() throws {
        let (container, service) = try makeService()

        try service.save([october: ["": 40]], lines: [fieldService], months: [september], now: now)

        #expect(try reports(container.mainContext).isEmpty)
    }

    @Test
    func loadReportsEntriesSentReportsHandEnteredReportsAndCreditLines() throws {
        let (container, service) = try makeService()
        let context = container.mainContext
        let tracker = Tracker(name: "Bible school", type: .separate, isDefault: false, iconName: "book.fill")
        context.insert(tracker)
        context.insert(Entry(date: date(2026, 9, 5), duration: 3_600, tracker: nil))
        let sent = SubmittedReport(year: 2026, month: 10, firstSubmittedAt: now, submittedAt: now, entriesClosedAt: now)
        sent.originRaw = ReportOrigin.sent.rawValue
        context.insert(sent)
        try context.save()
        let november = YearMonth(year: 2026, month: 11)
        try service.save([november: ["": 30]], lines: [fieldService], months: [november], now: now)

        let source = try service.load(year: TheocraticYear(startYear: 2026))

        #expect(source.monthsWithEntries == [september])
        #expect(source.sentMonths == [october])
        #expect(source.handEntered[november] == ["": 30])
        let bookLine = EarlierMonthsLine(
            id: "Bible school", type: .separate, name: "Bible school", iconName: "book.fill")
        #expect(source.creditLines == [bookLine])
    }
}
