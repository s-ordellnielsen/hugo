import Foundation
import SwiftData
import Testing

@testable import Hugo

@MainActor
struct EarlierMonthsFormModelTests {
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

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func makeModel(now: Date) -> EarlierMonthsFormModel {
        EarlierMonthsFormModel(year: TheocraticYear(startYear: 2026), now: now, calendar: calendar)
    }

    @Test
    func setHoursClampsToTheMaximumAndRemovesZeroNilAndNegative() {
        let model = makeModel(now: date(2026, 12, 11))

        model.setHours(900, for: september, line: fieldService)
        #expect(model.hours(for: september, line: fieldService) == EarlierMonthsPlan.maximumHours)

        model.setHours(0, for: september, line: fieldService)
        #expect(model.hours(for: september, line: fieldService) == nil)

        model.setHours(5, for: september, line: fieldService)
        model.setHours(-3, for: september, line: fieldService)
        #expect(model.hours(for: september, line: fieldService) == nil)

        model.setHours(5, for: september, line: fieldService)
        model.setHours(nil, for: september, line: fieldService)
        #expect(model.hours(for: september, line: fieldService) == nil)
        #expect(!model.hasAnyHours)
    }

    @Test
    func firstLoadPrefillsFromHandEnteredReports() throws {
        let container = try InMemoryModelContainer.make()
        let service = EarlierMonthsService(context: container.mainContext, calendar: calendar)
        try service.save([september: ["": 40]], lines: [fieldService], months: [september], now: now)
        let model = makeModel(now: date(2026, 12, 11))

        try model.load(using: service)

        #expect(model.hours(for: september, line: fieldService) == 40)
        #expect(model.hasLoaded)
    }

    @Test
    func secondLoadKeepsTypedHours() throws {
        let container = try InMemoryModelContainer.make()
        let service = EarlierMonthsService(context: container.mainContext, calendar: calendar)
        let model = makeModel(now: date(2026, 12, 11))
        try model.load(using: service)
        model.setHours(12, for: october, line: fieldService)

        try model.load(using: service)

        #expect(model.hours(for: october, line: fieldService) == 12)
    }

    @Test
    func saveWritesOnlyUnlockedMonths() throws {
        let container = try InMemoryModelContainer.make()
        let context = container.mainContext
        let service = EarlierMonthsService(context: context, calendar: calendar)
        context.insert(Entry(date: date(2026, 9, 5), duration: 3_600, tracker: nil))
        try context.save()
        let model = makeModel(now: date(2026, 12, 11))
        try model.load(using: service)
        model.setHours(40, for: september, line: fieldService)
        model.setHours(30, for: october, line: fieldService)

        try model.save(using: service)

        let reports = try context.fetch(FetchDescriptor<SubmittedReport>())
        #expect(reports.count == 1)
        #expect(reports.first?.yearMonth == october)
    }

    @Test
    func lockIsHasEntriesForAPastMonthWithEntries() throws {
        let container = try InMemoryModelContainer.make()
        let context = container.mainContext
        let service = EarlierMonthsService(context: context, calendar: calendar)
        context.insert(Entry(date: date(2026, 9, 5), duration: 3_600, tracker: nil))
        try context.save()
        let model = makeModel(now: date(2026, 12, 11))

        try model.load(using: service)

        #expect(model.lock(for: september) == .hasEntries)
        #expect(model.lock(for: october) == nil)
    }

    @Test
    func settingHoursOnALockedMonthChangesNothing() throws {
        let container = try InMemoryModelContainer.make()
        let context = container.mainContext
        let service = EarlierMonthsService(context: context, calendar: calendar)
        context.insert(Entry(date: date(2026, 9, 5), duration: 3_600, tracker: nil))
        try context.save()
        let model = makeModel(now: date(2026, 12, 11))
        try model.load(using: service)

        model.setHours(40, for: september, line: fieldService)

        #expect(model.hours(for: september, line: fieldService) == nil)
        #expect(!model.hasAnyHours)
    }
}
