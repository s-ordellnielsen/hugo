import Foundation

/// The message in the report example card, built by `ReportComposer` from fixed sample
/// numbers so the lines and labels match what the overseer receives. It uses the default
/// greeting and the placeholder first name, so every reader sees the same card.
nonisolated enum HelpReportMessageExample {
    /// 45 hours 40 minutes of Field Service, so the card shows a rounded line (Round down gives 45).
    static let fieldServiceSeconds: TimeInterval = 164_400
    /// One Credit category line, a whole number of hours.
    static let creditSeconds: TimeInterval = 10_800
    static let creditName = "LDC"
    static let bibleStudies = 3

    static func body(now: Date, calendar: Calendar, locale: Locale) -> String {
        let fieldService = ReportingLine(
            id: "", type: .main, name: "", iconName: "figure.walk",
            actualSeconds: fieldServiceSeconds, carriedInSeconds: 0, carriedInFrom: [])
        let credit = ReportingLine(
            id: creditName, type: .separate, name: creditName, iconName: "hammer",
            actualSeconds: creditSeconds, carriedInSeconds: 0, carriedInFrom: [])
        return ReportComposer.message(
            month: now.yearMonth(using: calendar),
            results: [
                ReportingLineCalculator.compute(fieldService, rule: .down),
                ReportingLineCalculator.compute(credit, rule: nil),
            ],
            bibleStudies: bibleStudies,
            template: String(localized: LocalizedStringResource("report.greeting.default", locale: locale)),
            firstName: String(localized: LocalizedStringResource("report.greeting.placeholder-first", locale: locale)),
            lastName: "",
            locale: locale,
            calendar: calendar
        ).body
    }
}
