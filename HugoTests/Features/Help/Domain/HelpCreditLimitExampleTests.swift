import Foundation
import Testing

@testable import Hugo

struct HelpCreditLimitExampleTests {
    private let hour: TimeInterval = 3_600

    struct Case: Sendable, CustomTestStringConvertible {
        let fieldService: Int
        let credit: Int
        let counted: Int
        let onlyReported: Int
        let sent: Int

        var testDescription: String { "\(fieldService)+\(credit)" }
    }

    @Test(arguments: [
        Case(fieldService: 45, credit: 15, counted: 55, onlyReported: 5, sent: 60),
        Case(fieldService: 60, credit: 0, counted: 60, onlyReported: 0, sent: 60),
        Case(fieldService: 0, credit: 70, counted: 55, onlyReported: 15, sent: 70),
    ])
    func creditArithmetic(_ testCase: Case) throws {
        let rule = try #require(HelpCreditLimitExample.regularPioneerRule)
        let example = HelpCreditLimitExample(
            rule: rule,
            fieldServiceHours: testCase.fieldService,
            creditHours: testCase.credit
        )
        #expect(example.countedSeconds == TimeInterval(testCase.counted) * hour)
        #expect(example.onlyReportedSeconds == TimeInterval(testCase.onlyReported) * hour)
        #expect(example.sentSeconds == TimeInterval(testCase.sent) * hour)
    }

    @Test func limitIsFiftyFivePlusAllowanceHours() throws {
        let rule = try #require(HelpCreditLimitExample.regularPioneerRule)
        let example = HelpCreditLimitExample(rule: rule, fieldServiceHours: 45, creditHours: 15)
        #expect(example.limitSeconds == 55 * hour)
    }

    @Test func barFractionsAtFortyFiveAndFifteen() throws {
        let rule = try #require(HelpCreditLimitExample.regularPioneerRule)
        let example = HelpCreditLimitExample(rule: rule, fieldServiceHours: 45, creditHours: 15)
        #expect(example.countedFraction < example.sentFraction)
        let expectedLimit = 55 * hour / (60 * hour * 1.1)
        #expect(abs(example.limitFraction - expectedLimit) < 1e-9)
    }

    @Test func emptyCardHasFiniteFractions() throws {
        let rule = try #require(HelpCreditLimitExample.regularPioneerRule)
        let example = HelpCreditLimitExample(rule: rule, fieldServiceHours: 0, creditHours: 0)
        #expect(example.countedFraction == 0)
        #expect(example.sentFraction.isFinite)
        #expect(example.limitFraction.isFinite)
    }
}
