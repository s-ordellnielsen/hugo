import Foundation

/// The example report the overseer page shows: the greeting rendered the way
/// the report renders it, followed by sample numbers.
nonisolated enum OnboardingGreeting {
    /// Sample numbers, so the example reads like a real report.
    private static let sampleFieldServiceHours = 10
    private static let sampleBibleStudies = 2

    /// The whole message with sample numbers, built by `ReportComposer.message`
    /// so the lines and labels match what the overseer receives.
    static func sampleReport(
        template: String,
        firstName: String,
        fullName: String,
        lastName: String,
        now: Date,
        calendar: Calendar,
        locale: Locale
    ) -> String {
        let line = ReportingLine(
            id: "",
            type: .main,
            name: "",
            iconName: "",
            actualSeconds: TimeInterval(sampleFieldServiceHours) * 3_600,
            carriedInSeconds: 0,
            carriedInFrom: []
        )
        let resolvedTemplate =
            template.isEmpty
            ? String(localized: LocalizedStringResource("report.greeting.default", locale: locale))
            : template
        return ReportComposer.message(
            month: now.yearMonth(using: calendar),
            results: [ReportingLineCalculator.compute(line, rule: nil)],
            bibleStudies: sampleBibleStudies,
            template: resolvedTemplate,
            firstName: firstName.isEmpty ? fullName : firstName,
            lastName: lastName,
            locale: locale,
            calendar: calendar
        ).body
    }
}
