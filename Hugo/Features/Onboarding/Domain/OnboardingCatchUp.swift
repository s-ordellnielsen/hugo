import Foundation

/// Whether the onboarding page should tell the user how to add earlier months.
/// A yearly goal counts hours from September, so a user who starts later sees
/// themselves behind. The note shows for those statuses outside September.
nonisolated enum OnboardingCatchUp {
    static func isNeeded(for status: PublisherStatus?, now: Date, calendar: Calendar) -> Bool {
        guard status?.yearlyGoalRule != nil else { return false }
        let firstMonth = TheocraticYear.containing(now, calendar: calendar).months[0]
        return now.yearMonth(using: calendar) != firstMonth
    }
}
