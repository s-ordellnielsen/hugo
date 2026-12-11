import Foundation
import Testing

@testable import Hugo

struct HelpPlannerDayExampleTests {
    private func makeExample(minutes: Int) -> HelpPlannerDayExample {
        HelpPlannerDayExample(
            day: CalendarDay(year: 2026, month: 12, day: 11),
            fieldServiceName: "Field Service",
            creditName: "LDC",
            loggedFieldServiceMinutes: minutes)
    }

    @Test(arguments: [0, 60, 120, 180])
    func planBarFollowsLoggedFieldService(minutes: Int) throws {
        let example = makeExample(minutes: minutes)
        let plan = try #require(example.planBar)
        let expectedFilled: Double = Double(minutes) * 60
        let expectedFraction: Double = min(expectedFilled / 7_200, 1)
        #expect(plan.seconds == 7_200)
        #expect(plan.filledSeconds == expectedFilled)
        #expect(plan.fraction == expectedFraction)
        #expect(plan.remainingSeconds == max(7_200 - expectedFilled, 0))
        #expect(plan.isFull == (minutes >= 120))
    }

    @Test(arguments: [0, 60, 120, 180])
    func daySplitsAndBarOrderAreFixed(minutes: Int) throws {
        let example = makeExample(minutes: minutes)
        let day = example.day
        #expect(day.bars.count == 2)
        #expect(day.bars[0].kind == .plan)
        #expect(day.bars[1].kind == .unplanned)
        #expect(day.logged.main == TimeInterval(minutes * 60))
        #expect(day.logged.separate == 3_600)
        #expect(day.planned.main == 7_200)
        #expect(day.planned.separate == 0)
        #expect(day.isToday == false)
    }

    @Test(arguments: [0, 60, 120, 180])
    func unplannedBarIsTheCreditTime(minutes: Int) throws {
        let unplanned = try #require(makeExample(minutes: minutes).unplannedBar)
        #expect(unplanned.seconds == 3_600)
        #expect(unplanned.filledSeconds == 3_600)
        #expect(unplanned.fraction == 1)
        #expect(unplanned.categoryName == "LDC")
    }

    @Test func negativeMinutesBehaveLikeZero() throws {
        let example = makeExample(minutes: -30)
        let plan = try #require(example.planBar)
        #expect(example.loggedFieldServiceSeconds == 0)
        #expect(plan.filledSeconds == 0)
        #expect(example.day.logged.main == 0)
    }
}
