import Testing

@testable import Hugo

struct OnboardingGoalFigureTests {
    @Test
    func regularPioneerShowsMonthlyAndYearlyHours() {
        let status = PublisherStatus.status(for: "regular-pioneer")
        let figure = OnboardingGoalFigure(status: status)
        #expect(figure.monthlyHours == 50)
        #expect(figure.yearlyHours == 600)
    }

    @Test
    func auxiliaryPioneerShowsOnlyTheMonthlyHours() {
        let status = PublisherStatus.status(for: "auxiliary-pioneer")
        let figure = OnboardingGoalFigure(status: status)
        #expect(figure.monthlyHours == 30)
        #expect(figure.yearlyHours == nil)
    }

    @Test
    func publisherHasNoGoal() {
        let status = PublisherStatus.status(for: "publisher")
        let figure = OnboardingGoalFigure(status: status)
        #expect(figure.monthlyHours == nil)
        #expect(figure.yearlyHours == nil)
    }

    @Test
    func noStatusHasNoGoal() {
        let figure = OnboardingGoalFigure(status: nil)
        #expect(figure.monthlyHours == nil)
        #expect(figure.yearlyHours == nil)
    }

    @Test
    func noStatusIsNotChosen() {
        #expect(!OnboardingGoalFigure(status: nil).hasStatus)
    }

    @Test
    func everyRealStatusIsChosen() {
        for status in PublisherStatus.all {
            #expect(OnboardingGoalFigure(status: status).hasStatus)
        }
    }
}
