import Foundation
import Testing

@testable import Hugo

struct HelpYearTotalExampleTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private var year: TheocraticYear {
        let date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 12))!
        return TheocraticYear.containing(date, calendar: calendar)
    }

    @Test func monthsAreSeptemberAndOctober() {
        let example = HelpYearTotalExample(rule: .down, year: year)
        #expect(example.september == YearMonth(year: 2026, month: 9))
        #expect(example.october == YearMonth(year: 2026, month: 10))
    }

    @Test(arguments: RoundingRule.allCases)
    func septemberReportedAndOctoberCountedFollowTheRule(rule: RoundingRule) {
        let example = HelpYearTotalExample(rule: rule, year: year)
        switch rule {
        case .up:
            #expect(example.septemberReportedSeconds == 183_600)
            #expect(example.octoberCarriedInSeconds == 0)
            #expect(example.octoberCountedSeconds == 172_800)
            #expect(example.yearTotalSeconds == 356_400)
        case .down:
            #expect(example.septemberReportedSeconds == 180_000)
            #expect(example.octoberCarriedInSeconds == 0)
            #expect(example.octoberCountedSeconds == 172_800)
            #expect(example.yearTotalSeconds == 352_800)
        case .transfer:
            #expect(example.septemberReportedSeconds == 180_000)
            #expect(example.octoberCarriedInSeconds == 2_400)
            #expect(example.octoberCountedSeconds == 175_200)
            #expect(example.yearTotalSeconds == 355_200)
        }
    }
}
