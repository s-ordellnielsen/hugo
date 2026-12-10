import Foundation
import Testing

@testable import Hugo

struct HelpRoundingExampleTests {
    @Test func ninetyMinutesFollowsEachRule() {
        let up = HelpRoundingExample(rule: .up, minutes: 90)
        #expect(up.submittedHours == 2)
        #expect(up.transferredSeconds == nil)

        let down = HelpRoundingExample(rule: .down, minutes: 90)
        #expect(down.submittedHours == 1)
        #expect(down.transferredSeconds == nil)

        let transfer = HelpRoundingExample(rule: .transfer, minutes: 90)
        #expect(transfer.submittedHours == 1)
        #expect(transfer.transferredSeconds == 1_800)
    }

    @Test(arguments: RoundingRule.allCases)
    func wholeHourHasNoRemainder(rule: RoundingRule) {
        let example = HelpRoundingExample(rule: rule, minutes: 60)
        #expect(example.submittedHours == 1)
        #expect(example.transferredSeconds == nil)
    }
}
