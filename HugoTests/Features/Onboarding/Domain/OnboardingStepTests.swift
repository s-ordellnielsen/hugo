import Foundation
import Testing
import UIKit

@testable import Hugo

struct OnboardingStepTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private var december: [OnboardingStep] {
        OnboardingStep.sequence(now: date(2026, 12, 11), calendar: calendar)
    }

    @Test
    func everyStepFollowsTheOneBefore() {
        #expect(OnboardingStep.welcome.next(in: december) == .publisherStatus)
        #expect(OnboardingStep.publisherStatus.next(in: december) == .earlierMonths)
        #expect(OnboardingStep.earlierMonths.next(in: december) == .overseer)
        #expect(OnboardingStep.overseer.next(in: december) == nil)
    }

    @Test
    func earlierMonthsSitsBetweenPublisherStatusAndOverseerOutsideSeptember() {
        #expect(december == [.welcome, .publisherStatus, .earlierMonths, .overseer])
        #expect(
            OnboardingStep.sequence(now: date(2026, 10, 1), calendar: calendar)
                == [.welcome, .publisherStatus, .earlierMonths, .overseer])
    }

    @Test
    func earlierMonthsIsLeftOutInSeptember() {
        let september = OnboardingStep.sequence(now: date(2026, 9, 15), calendar: calendar)

        #expect(september == [.welcome, .publisherStatus, .overseer])
    }

    @Test
    func onlyTheSetupPagesAreNumbered() {
        #expect(december.map { $0.setupNumber(in: december) } == [nil, 1, 2, 3])
        #expect(OnboardingStep.setupCount(in: december) == 3)

        let september = OnboardingStep.sequence(now: date(2026, 9, 15), calendar: calendar)
        #expect(september.map { $0.setupNumber(in: september) } == [nil, 1, 2])
        #expect(OnboardingStep.setupCount(in: september) == 2)
    }

    @Test
    func rawValuesAreUniqueAndTheOriginalPagesKeepTheirs() {
        let raws = OnboardingStep.allCases.map(\.rawValue)

        #expect(Set(raws).count == raws.count)
        #expect(OnboardingStep.welcome.rawValue == 0)
        #expect(OnboardingStep.publisherStatus.rawValue == 1)
        #expect(OnboardingStep.overseer.rawValue == 2)
    }

    @Test
    func aFilledInSettingTheUserHasNotChangedShowsTheCloudNote() {
        #expect(OnboardingStep.publisherStatus.showsCloudNote(hasValue: true, changedSteps: []))
        #expect(OnboardingStep.overseer.showsCloudNote(hasValue: true, changedSteps: [.publisherStatus]))
    }

    @Test
    func anEmptyOrChangedSettingShowsNoCloudNote() {
        #expect(!OnboardingStep.publisherStatus.showsCloudNote(hasValue: false, changedSteps: []))
        #expect(!OnboardingStep.overseer.showsCloudNote(hasValue: true, changedSteps: [.overseer]))
    }

    @Test
    func everyStepHasAPreviousStep() {
        #expect(OnboardingStep.welcome.previous(in: december) == nil)
        #expect(OnboardingStep.publisherStatus.previous(in: december) == .welcome)
        #expect(OnboardingStep.earlierMonths.previous(in: december) == .publisherStatus)
        #expect(OnboardingStep.overseer.previous(in: december) == .earlierMonths)
    }

    @Test
    func everyHeroSymbolExists() {
        for step in OnboardingStep.allCases {
            #expect(UIImage(systemName: step.heroSymbol) != nil)
        }
    }
}
