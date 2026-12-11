import Foundation
import Testing

@testable import Hugo

struct OnboardingCatchUpTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private var regularPioneer: PublisherStatus? { PublisherStatus.status(for: "regular-pioneer") }

    @Test
    func regularPioneerInSeptemberNeedsNoCatchUp() {
        #expect(!OnboardingCatchUp.isNeeded(for: regularPioneer, now: date(2026, 9, 15), calendar: calendar))
    }

    @Test
    func regularPioneerAfterSeptemberNeedsCatchUp() {
        #expect(OnboardingCatchUp.isNeeded(for: regularPioneer, now: date(2026, 10, 1), calendar: calendar))
        #expect(OnboardingCatchUp.isNeeded(for: regularPioneer, now: date(2027, 8, 31), calendar: calendar))
    }

    @Test
    func statusesWithoutYearlyGoalNeedNoCatchUp() {
        let auxiliary = PublisherStatus.status(for: "auxiliary-pioneer")
        let publisher = PublisherStatus.status(for: "publisher")
        #expect(!OnboardingCatchUp.isNeeded(for: auxiliary, now: date(2026, 2, 10), calendar: calendar))
        #expect(!OnboardingCatchUp.isNeeded(for: publisher, now: date(2026, 2, 10), calendar: calendar))
        #expect(!OnboardingCatchUp.isNeeded(for: nil, now: date(2026, 2, 10), calendar: calendar))
    }
}
