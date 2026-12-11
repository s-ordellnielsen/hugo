import Foundation
import Testing

@testable import Hugo

struct HelpReportMessageExampleTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 12))!
    }

    @Test func englishMessageUsesTheDefaultGreeting() {
        let body = HelpReportMessageExample.body(
            now: now, calendar: calendar, locale: Locale(identifier: "en_US"))
        #expect(
            body == "Hi John!\nHere is my report for December.\n\nField Service: 45 h\nLDC: 3 h\nBible studies: 3")
    }

    @Test func danishMessageFollowsTheLocale() {
        let body = HelpReportMessageExample.body(
            now: now, calendar: calendar, locale: Locale(identifier: "da_DK"))
        #expect(
            body == "Hej Jens!\nHer er min rapport for december.\n\nTimer: 45 t\nLDC: 3 t\nBibelstudier: 3")
    }
}
