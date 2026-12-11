/// The hours a publisher status asks for, as shown on its onboarding page.
/// A status with a yearly goal shows the monthly figure large and the yearly
/// figure below it; a status with a monthly goal shows only the monthly figure.
nonisolated struct OnboardingGoalFigure: Equatable {
    /// Nil when the status has no goal or no status is chosen.
    let monthlyHours: Int?
    /// Nil unless the status has a yearly goal.
    let yearlyHours: Int?
    /// False when no status is chosen yet, so the page can ask for one.
    let hasStatus: Bool

    init(status: PublisherStatus?) {
        hasStatus = status != nil
        guard let status, status.goal > 0 else {
            monthlyHours = nil
            yearlyHours = nil
            return
        }
        monthlyHours = status.monthlyGoal
        yearlyHours = status.goalPeriod == .yearly ? status.goal : nil
    }
}
