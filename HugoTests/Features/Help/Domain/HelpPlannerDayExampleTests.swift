import Foundation
import Testing

@testable import Hugo

struct HelpPlannerDayExampleTests {
    private func makeExample(minutes: Int) -> HelpPlannerDayExample {
        HelpPlannerDayExample(
            day: CalendarDay(year: 2026, month: 12, day: 11),
            fieldServiceName: "Field Service",
            loggedFieldServiceMinutes: minutes)
    }

    @Test(arguments: [0, 30, 60, 120])
    func planBarFillsWithLoggedFieldService(minutes: Int) throws {
        let example = makeExample(minutes: minutes)
        let plan = try #require(example.planBar)
        let expectedFilled = Double(minutes) * 60
        #expect(plan.seconds == 7_200)
        #expect(plan.filledSeconds == expectedFilled)
        #expect(plan.fraction == expectedFilled / 7_200)
        #expect(plan.isFull == (minutes == 120))
    }

    @Test(arguments: [0, 60, 120])
    func dayHoldsOnlyThePlanBar(minutes: Int) {
        let day = makeExample(minutes: minutes).day
        #expect(day.bars.count == 1)
        #expect(day.bars.first?.kind == .plan)
        #expect(day.logged.main == TimeInterval(minutes * 60))
        #expect(day.logged.separate == 0)
        #expect(day.planned.main == 7_200)
        #expect(day.isToday == false)
    }

    @Test func negativeMinutesBehaveLikeZero() throws {
        let example = makeExample(minutes: -30)
        let plan = try #require(example.planBar)
        #expect(example.loggedFieldServiceSeconds == 0)
        #expect(plan.filledSeconds == 0)
        #expect(example.day.logged.main == 0)
    }
}
