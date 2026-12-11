import Foundation
import Observation

/// Holds the typed hours of the earlier months editor for one theocratic year.
@MainActor
@Observable
final class EarlierMonthsFormModel {
    let year: TheocraticYear
    private let now: Date
    private let calendar: Calendar

    private(set) var months: [YearMonth] = []
    private(set) var lines: [EarlierMonthsLine] = []
    private(set) var hasLoaded = false
    /// Typed hours per month, then per line id. Only positive values are kept.
    private(set) var typedHours: [YearMonth: [String: Int]] = [:]
    private var source = EarlierMonthsSource()

    init(year: TheocraticYear? = nil, now: Date = .now, calendar: Calendar = .current) {
        self.year = year ?? TheocraticYear.containing(now, calendar: calendar)
        self.now = now
        self.calendar = calendar
    }

    /// Reloads the year's months, lines and locks. The first load fills in the hand-entered
    /// hours of unlocked months; later loads keep what the user typed.
    func load(using service: EarlierMonthsService) throws {
        source = try service.load(year: year)
        months = EarlierMonthsPlan.months(in: year, now: now, calendar: calendar)
        lines = EarlierMonthsPlan.lines(source: source)
        if !hasLoaded {
            for (month, monthHours) in source.handEntered where lock(for: month) == nil {
                typedHours[month] = monthHours.filter { $0.value > 0 }
            }
            hasLoaded = true
        }
    }

    func hours(for month: YearMonth, line: EarlierMonthsLine) -> Int? {
        typedHours[month]?[line.id]
    }

    /// Sets one field. Nil or a value at or below 0 clears it; a value above the maximum is clamped.
    /// A locked month is never changed.
    func setHours(_ value: Int?, for month: YearMonth, line: EarlierMonthsLine) {
        guard lock(for: month) == nil else { return }
        var monthHours = typedHours[month] ?? [:]
        if let value, value > 0 {
            monthHours[line.id] = min(value, EarlierMonthsPlan.maximumHours)
        } else {
            monthHours[line.id] = nil
        }
        typedHours[month] = monthHours.isEmpty ? nil : monthHours
    }

    func lock(for month: YearMonth) -> EarlierMonthLock? {
        EarlierMonthsPlan.lock(for: month, source: source)
    }

    var hasAnyHours: Bool {
        typedHours.values.contains { $0.values.contains { $0 > 0 } }
    }

    /// Writes the hours of the unlocked months through the service.
    func save(using service: EarlierMonthsService) throws {
        try service.save(
            typedHours, lines: lines, months: months.filter { lock(for: $0) == nil }, now: now)
    }
}
