import Foundation
import Testing

@testable import Hugo

@MainActor
struct EarlierMonthsPlanTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()
    private let now = Date(timeIntervalSince1970: 1_796_000_000)

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private let september = YearMonth(year: 2026, month: 9)
    private let october = YearMonth(year: 2026, month: 10)
    private let november = YearMonth(year: 2026, month: 11)
    private let fieldService = EarlierMonthsLine(id: "", type: .main, name: "", iconName: "figure.walk")

    @Test
    func currentYearListsOnlyMonthsBeforeThisMonth() {
        let year = TheocraticYear(startYear: 2026)
        let listed = EarlierMonthsPlan.months(in: year, now: date(2026, 12, 11), calendar: calendar)

        #expect(listed == [september, october, november])
    }

    @Test
    func currentYearInSeptemberListsNoMonths() {
        let year = TheocraticYear(startYear: 2026)
        let listed = EarlierMonthsPlan.months(in: year, now: date(2026, 9, 15), calendar: calendar)

        #expect(listed.isEmpty)
    }

    @Test
    func pastYearListsAllTwelveMonths() {
        let year = TheocraticYear(startYear: 2025)
        let listed = EarlierMonthsPlan.months(in: year, now: date(2026, 12, 11), calendar: calendar)

        #expect(listed.count == 12)
        #expect(listed.first == YearMonth(year: 2025, month: 9))
    }

    @Test
    func futureYearListsNoMonths() {
        let year = TheocraticYear(startYear: 2027)
        let listed = EarlierMonthsPlan.months(in: year, now: date(2026, 12, 11), calendar: calendar)

        #expect(listed.isEmpty)
    }

    @Test
    func lockedMonthsAreStillListed() {
        let year = TheocraticYear(startYear: 2026)
        let listed = EarlierMonthsPlan.months(in: year, now: date(2026, 12, 11), calendar: calendar)

        #expect(listed.contains(september))
        #expect(listed.contains(october))
    }

    @Test
    func unlockedMonthHasNoLock() {
        #expect(EarlierMonthsPlan.lock(for: september, source: EarlierMonthsSource()) == nil)
    }

    @Test
    func monthWithEntriesIsLockedByEntries() {
        var source = EarlierMonthsSource()
        source.monthsWithEntries = [september]

        #expect(EarlierMonthsPlan.lock(for: september, source: source) == .hasEntries)
    }

    @Test
    func monthWithSentReportIsLockedBySent() {
        var source = EarlierMonthsSource()
        source.sentMonths = [september]

        #expect(EarlierMonthsPlan.lock(for: september, source: source) == .sent)
    }

    @Test
    func sentReportTakesPrecedenceOverEntries() {
        var source = EarlierMonthsSource()
        source.sentMonths = [september]
        source.monthsWithEntries = [september]

        #expect(EarlierMonthsPlan.lock(for: september, source: source) == .sent)
    }

    @Test
    func handEnteredMonthWithoutEntriesStaysEditable() {
        var source = EarlierMonthsSource()
        source.handEntered = [september: ["": 40]]

        #expect(EarlierMonthsPlan.lock(for: september, source: source) == nil)
    }

    @Test
    func handEnteredMonthWithEntriesIsLockedByEntries() {
        var source = EarlierMonthsSource()
        source.handEntered = [september: ["": 40]]
        source.monthsWithEntries = [september]

        #expect(EarlierMonthsPlan.lock(for: september, source: source) == .hasEntries)
    }

    @Test
    func fieldServiceComesFirstThenCreditLines() {
        let bible = EarlierMonthsLine(id: "Bible school", type: .separate, name: "Bible school", iconName: "tag.fill")
        var source = EarlierMonthsSource()
        source.creditLines = [bible]

        #expect(EarlierMonthsPlan.lines(source: source) == [fieldService, bible])
    }

    @Test
    func orphanLineFromAHandEnteredReportIsAppended() {
        var source = EarlierMonthsSource()
        source.handEntered = [october: ["": 30, "Deleted category": 4]]

        let lines = EarlierMonthsPlan.lines(source: source)

        #expect(lines.count == 2)
        #expect(lines.first == fieldService)
        let deleted = EarlierMonthsLine(
            id: "Deleted category", type: .separate, name: "Deleted category", iconName: "tag.fill")
        #expect(lines.last == deleted)
    }
}
