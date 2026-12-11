import Foundation
import Testing
import UIKit

@testable import Hugo

struct OnboardingStepTests {
    private let sequence = OnboardingStep.sequence

    @Test
    func everyStepFollowsTheOneBefore() {
        #expect(OnboardingStep.welcome.next(in: sequence) == .publisherStatus)
        #expect(OnboardingStep.publisherStatus.next(in: sequence) == .overseer)
        #expect(OnboardingStep.overseer.next(in: sequence) == nil)
    }

    @Test
    func theSequenceIsWelcomeStatusOverseer() {
        #expect(sequence == [.welcome, .publisherStatus, .overseer])
    }

    @Test
    func onlyTheSetupPagesAreNumbered() {
        #expect(sequence.map { $0.setupNumber(in: sequence) } == [nil, 1, 2])
        #expect(OnboardingStep.setupCount(in: sequence) == 2)
    }

    @Test
    func rawValuesAreUniqueAndKeepTheirs() {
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
        #expect(OnboardingStep.welcome.previous(in: sequence) == nil)
        #expect(OnboardingStep.publisherStatus.previous(in: sequence) == .welcome)
        #expect(OnboardingStep.overseer.previous(in: sequence) == .publisherStatus)
    }

    @Test
    func everyHeroSymbolExists() {
        for step in OnboardingStep.allCases {
            for symbol in step.hero.symbolNames {
                #expect(UIImage(systemName: symbol) != nil, "\(symbol)")
            }
        }
    }
}
