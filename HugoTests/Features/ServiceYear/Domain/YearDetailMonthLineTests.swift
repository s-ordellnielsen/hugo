import Foundation
import Testing

@testable import Hugo

struct YearDetailMonthLineTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()
    private let locale = Locale(identifier: "en_US_POSIX")
    private let main = Tracker(name: "Field Service", type: .main, iconName: "figure.walk")
    private let separate = Tracker(name: "Bethel", type: .separate, iconName: "building")

    @Test
    func listsOnlyMonthsThatHaveStarted() {
        let now = date(2026, 11, 15)
        let lines = YearDetailMonthLine.lines(report: report(entries: [], now: now), progress: nil)
        #expect(
            lines.map(\.id) == [
                YearMonth(year: 2026, month: 9), YearMonth(year: 2026, month: 10), YearMonth(year: 2026, month: 11),
            ])
    }

    @Test
    func withoutAGoalTheCountedTimeIsTheMonthTotal() throws {
        let entries = [
            Entry(date: date(2026, 9, 1), duration: 40 * 3_600, tracker: main),
            Entry(date: date(2026, 9, 2), duration: 20 * 3_600, tracker: separate),
        ]
        let line = try #require(
            YearDetailMonthLine.lines(report: report(entries: entries, now: date(2026, 10, 15)), progress: nil).first)
        #expect(line.countedSeconds == 60 * 3_600)
        #expect(line.totalSeconds == 60 * 3_600)
        #expect(!line.showsTotal)
    }

    @Test
    func withAGoalTheCountedTimeIsTheCreditAndTheTotalShowsWhenItDiffers() throws {
        let entries = [
            Entry(date: date(2026, 9, 1), duration: 40 * 3_600, tracker: main),
            Entry(date: date(2026, 9, 2), duration: 20 * 3_600, tracker: separate),
        ]
        let now = date(2026, 10, 15)
        let report = report(entries: entries, now: now)
        let progress = YearlyGoalProgress.make(
            report: report, status: PublisherStatus.status(for: "regular-pioneer")!, now: now, calendar: calendar)
        let line = try #require(YearDetailMonthLine.lines(report: report, progress: progress).first)
        #expect(line.countedSeconds == 55 * 3_600)
        #expect(line.totalSeconds == 60 * 3_600)
        #expect(line.showsTotal)
    }

    private func report(entries: [Entry], now: Date) -> TheocraticYearReport {
        TheocraticYearReportBuilder.report(
            for: TheocraticYear(startYear: 2026), entries: entries, now: now, calendar: calendar, locale: locale)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }
}
