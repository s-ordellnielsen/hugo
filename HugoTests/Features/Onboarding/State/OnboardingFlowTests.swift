import Foundation
import Testing

@testable import Hugo

@MainActor
struct OnboardingFlowTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    /// A fresh defaults suite. Call `removeSuite()` at the end of the test.
    private func makeDefaults() -> (defaults: UserDefaults, name: String) {
        let name = UUID().uuidString
        return (UserDefaults(suiteName: name)!, name)
    }

    private func removeSuite(_ name: String) {
        UserDefaults(suiteName: name)?.removePersistentDomain(forName: name)
    }

    private func anna() -> OverseerChoice {
        OverseerChoice(fullName: "Anna Larsen", phoneNumber: "12345678", firstName: "Anna", lastName: "Larsen")
    }

    @Test
    func startsOnWelcomeWithNothingChosen() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        #expect(flow.step == .welcome)
        #expect(flow.canContinue)
        #expect(!flow.canGoBack)
        #expect(!flow.isLastStep)
    }

    @Test
    func advanceAndBackWalkThroughTheSteps() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        flow.advance()
        #expect(flow.step == .publisherStatus)
        flow.selectStatus("publisher")
        flow.advance()
        #expect(flow.step == .overseer)
        #expect(flow.isLastStep)
        flow.back()
        #expect(flow.step == .publisherStatus)
        flow.back()
        flow.back()
        #expect(flow.step == .welcome)
    }

    @Test
    func theStatusPageNeedsAChoiceBeforeContinue() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        flow.advance()
        #expect(!flow.canContinue)
        flow.advance()
        #expect(flow.step == .publisherStatus)
        flow.selectStatus("regular-pioneer")
        #expect(flow.canContinue)
        #expect(flow.step == .publisherStatus)
    }

    @Test
    func theOverseerPageAlwaysContinues() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        flow.advance()
        flow.selectStatus("publisher")
        flow.advance()
        #expect(flow.step == .overseer)
        #expect(flow.canContinue)
    }

    @Test
    func finishingClearsTheChangedStepsAndTheKey() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        flow.selectStatus("publisher")
        flow.advance()
        flow.advance()
        flow.advance()
        #expect(flow.isFinishing)
        #expect(!flow.canContinue)
        #expect(flow.changedSteps.isEmpty)
        #expect(defaults.object(forKey: UserDefaultsKeys.onboardingChangedSteps) == nil)
    }

    @Test
    func selectingWritesTheSameSettingsAsBefore() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        flow.selectStatus("auxiliary-pioneer")
        flow.chooseOverseer(anna())
        #expect(defaults.string(forKey: UserDefaultsKeys.publisherStatus) == "auxiliary-pioneer")
        #expect(defaults.string(forKey: UserDefaultsKeys.overseerFullName) == "Anna Larsen")
        #expect(defaults.string(forKey: UserDefaultsKeys.overseerPhoneNumber) == "12345678")
        #expect(defaults.string(forKey: UserDefaultsKeys.overseerFirstName) == "Anna")
        #expect(defaults.string(forKey: UserDefaultsKeys.overseerLastName) == "Larsen")
    }

    @Test
    func aChangedSettingIsRememberedByANewFlow() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let first = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        first.selectStatus("publisher")
        let reopened = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        #expect(!reopened.showsCloudNote(for: .publisherStatus))
    }

    @Test
    func aSettingFilledInBeforeTheFlowShowsTheCloudNote() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        defaults.set("publisher", forKey: UserDefaultsKeys.publisherStatus)
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        #expect(flow.showsCloudNote(for: .publisherStatus))
        #expect(!flow.showsCloudNote(for: .overseer))
        #expect(!flow.showsCloudNote(for: .welcome))
    }

    @Test
    func refreshPicksUpASettingFilledInByICloud() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        defaults.set("publisher", forKey: UserDefaultsKeys.publisherStatus)
        flow.refreshFromDefaults()
        #expect(flow.publisherStatus == "publisher")
        #expect(flow.changedSteps.isEmpty)
    }

    @Test
    func reportPreviewNeedsAnOverseer() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(
            defaults: defaults, now: date(2026, 12, 11), calendar: calendar, locale: Locale(identifier: "en_US"))
        #expect(flow.reportPreview == nil)
        flow.chooseOverseer(anna())
        #expect(
            flow.reportPreview
                == "Hi Anna!\nHere is my report for December.\n\nField Service: 10 h\nBible studies: 2")
    }

    @Test
    func theChangedStepsKeyIsNotSynced() {
        #expect(!SyncedSettings.keys.contains(UserDefaultsKeys.onboardingChangedSteps))
    }

    @Test
    func theFlowHasTwoNumberedSetupPages() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        #expect(flow.steps == [.welcome, .publisherStatus, .overseer])
        #expect(flow.stepCount == 2)
        flow.advance()
        flow.selectStatus("publisher")
        flow.advance()
        #expect(flow.stepNumber == 2)
    }

    @Test
    func theEarlierMonthsCardIsOfferedOnlyForAStatusWithAYearlyGoal() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        #expect(!flow.offersEarlierMonths)
        flow.selectStatus("auxiliary-pioneer")
        #expect(!flow.offersEarlierMonths)
        flow.selectStatus("publisher")
        #expect(!flow.offersEarlierMonths)
        flow.selectStatus("regular-pioneer")
        #expect(flow.offersEarlierMonths)
    }

    @Test
    func theEarlierMonthsCardIsNotOfferedInSeptember() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 9, 15), calendar: calendar)
        flow.selectStatus("regular-pioneer")
        #expect(!flow.offersEarlierMonths)
    }

    @Test
    func theEarlierMonthsYearIsTheCurrentTheocraticYear() {
        let (defaults, name) = makeDefaults()
        defer { removeSuite(name) }
        let flow = OnboardingFlow(defaults: defaults, now: date(2026, 12, 11), calendar: calendar)
        #expect(flow.earlierMonthsYear.displayName == "2026/2027")
    }
}
