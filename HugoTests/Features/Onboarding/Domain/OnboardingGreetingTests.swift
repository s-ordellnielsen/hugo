import Foundation
import Testing

@testable import Hugo

struct OnboardingGreetingTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 12))!
    }

    private let locale = Locale(identifier: "en_US")

    @Test
    func defaultTemplateRendersTheFirstNameAndMonthAboveTheSampleNumbers() {
        let report = OnboardingGreeting.sampleReport(
            template: "",
            firstName: "Anna",
            fullName: "Anna Larsen",
            lastName: "Larsen",
            now: now,
            calendar: calendar,
            locale: locale
        )
        #expect(report == "Hi Anna!\nHere is my report for December.\n\nField Service: 10 h\nBible studies: 2")
    }

    @Test
    func customTemplateIsUsed() {
        let report = OnboardingGreeting.sampleReport(
            template: "Dear {first} {last}, {month} {year}",
            firstName: "Anna",
            fullName: "Anna Larsen",
            lastName: "Larsen",
            now: now,
            calendar: calendar,
            locale: locale
        )
        #expect(report == "Dear Anna Larsen, December 2026\n\nField Service: 10 h\nBible studies: 2")
    }

    @Test
    func emptyFirstNameFallsBackToTheFullName() {
        let report = OnboardingGreeting.sampleReport(
            template: "",
            firstName: "",
            fullName: "Anna Larsen",
            lastName: "",
            now: now,
            calendar: calendar,
            locale: locale
        )
        #expect(report == "Hi Anna Larsen!\nHere is my report for December.\n\nField Service: 10 h\nBible studies: 2")
    }
}
