import Foundation

/// The greeting the report will start with, rendered the same way the report
/// renders it, so the overseer page previews the real text.
nonisolated enum OnboardingGreeting {
    static func render(
        template: String,
        firstName: String,
        fullName: String,
        lastName: String,
        now: Date,
        calendar: Calendar,
        locale: Locale
    ) -> String {
        let resolvedTemplate =
            template.isEmpty
            ? String(localized: LocalizedStringResource("report.greeting.default", locale: locale))
            : template
        let month = now.yearMonth(using: calendar)
        return ReportComposer.render(
            template: resolvedTemplate,
            firstName: firstName.isEmpty ? fullName : firstName,
            lastName: lastName,
            month: month.monthName(locale: locale, calendar: calendar),
            year: String(month.year)
        )
    }
}
