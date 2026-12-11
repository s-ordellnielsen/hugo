import Foundation
import Observation

/// The onboarding workflow: which page is showing, the settings the pages
/// write, and which of those the user changed during this onboarding. It is
/// the only onboarding type that reads or writes the onboarding settings in
/// `UserDefaults`, so the pages keep no copies of their own.
@MainActor
@Observable
final class OnboardingFlow {
    private let defaults: UserDefaults
    private let now: Date
    private let calendar: Calendar
    private let locale: Locale

    /// The pages in order.
    let steps: [OnboardingStep]
    private(set) var step: OnboardingStep = .welcome
    /// The steps whose setting the user changed. Persisted until `finish()`.
    private(set) var changedSteps: Set<OnboardingStep>
    /// The publisher status id, or "" when none is chosen.
    private(set) var publisherStatus: String
    private(set) var overseer: OverseerChoice
    private(set) var greetingTemplate: String
    /// True from the last Continue until onboarding closes, so the button stays off.
    private(set) var isFinishing = false

    init(
        defaults: UserDefaults = .standard,
        now: Date = .now,
        calendar: Calendar = .current,
        locale: Locale = .current
    ) {
        self.defaults = defaults
        self.now = now
        self.calendar = calendar
        self.locale = locale
        steps = OnboardingStep.sequence
        step = steps[0]
        let stored = defaults.array(forKey: UserDefaultsKeys.onboardingChangedSteps) as? [Int] ?? []
        changedSteps = Set(stored.compactMap { OnboardingStep(rawValue: $0) })
        publisherStatus = defaults.string(forKey: UserDefaultsKeys.publisherStatus) ?? ""
        overseer = Self.readOverseer(from: defaults)
        greetingTemplate = defaults.string(forKey: UserDefaultsKeys.overseerGreetingTemplate) ?? ""
    }

    // MARK: Navigation

    /// Continue can be pressed. Only the status page requires a choice.
    var canContinue: Bool {
        guard !isFinishing else { return false }
        switch step {
        case .welcome, .overseer: return true
        case .publisherStatus: return !publisherStatus.isEmpty
        }
    }

    var canGoBack: Bool { step.previous(in: steps) != nil }

    var isLastStep: Bool { step.next(in: steps) == nil }

    /// The page's number in "Step N of …", or nil on the welcome page.
    var stepNumber: Int? { step.setupNumber(in: steps) }

    var stepCount: Int { OnboardingStep.setupCount(in: steps) }

    /// Moves to the next page, or finishes onboarding on the last one.
    func advance() {
        guard canContinue else { return }
        if let next = step.next(in: steps) {
            step = next
        } else {
            finish()
        }
    }

    func back() {
        if let previous = step.previous(in: steps) {
            step = previous
        }
    }

    // MARK: Writing settings

    /// Saves the status the user picked. Picking does not advance.
    func selectStatus(_ id: String) {
        defaults.set(id, forKey: UserDefaultsKeys.publisherStatus)
        publisherStatus = id
        markChanged(.publisherStatus)
    }

    func chooseOverseer(_ choice: OverseerChoice) {
        defaults.set(choice.fullName, forKey: UserDefaultsKeys.overseerFullName)
        defaults.set(choice.phoneNumber, forKey: UserDefaultsKeys.overseerPhoneNumber)
        defaults.set(choice.firstName, forKey: UserDefaultsKeys.overseerFirstName)
        defaults.set(choice.lastName, forKey: UserDefaultsKeys.overseerLastName)
        overseer = choice
        markChanged(.overseer)
    }

    /// Re-reads the settings, because iCloud can fill them in while onboarding
    /// is open. Leaves `changedSteps` alone. Assigns only values that differ.
    func refreshFromDefaults() {
        let status = defaults.string(forKey: UserDefaultsKeys.publisherStatus) ?? ""
        if status != publisherStatus { publisherStatus = status }
        let choice = Self.readOverseer(from: defaults)
        if choice != overseer { overseer = choice }
        let template = defaults.string(forKey: UserDefaultsKeys.overseerGreetingTemplate) ?? ""
        if template != greetingTemplate { greetingTemplate = template }
    }

    /// Ends onboarding and forgets which settings the user changed.
    func finish() {
        isFinishing = true
        defaults.removeObject(forKey: UserDefaultsKeys.onboardingChangedSteps)
        changedSteps = []
    }

    private func markChanged(_ step: OnboardingStep) {
        changedSteps.insert(step)
        let raw = changedSteps.map(\.rawValue).sorted()
        defaults.set(raw, forKey: UserDefaultsKeys.onboardingChangedSteps)
    }

    // MARK: Derived values for the pages

    /// Whether the page for `step` says its setting came from iCloud.
    func showsCloudNote(for step: OnboardingStep) -> Bool {
        let hasValue: Bool
        switch step {
        case .welcome: hasValue = false
        case .publisherStatus: hasValue = !publisherStatus.isEmpty
        case .overseer: hasValue = !overseer.fullName.isEmpty
        }
        return step.showsCloudNote(hasValue: hasValue, changedSteps: changedSteps)
    }

    var goalFigure: OnboardingGoalFigure {
        OnboardingGoalFigure(status: PublisherStatus.status(for: publisherStatus))
    }

    /// An example of the report with the greeting filled in, or nil before an overseer is chosen.
    var reportPreview: String? {
        guard !overseer.fullName.isEmpty else { return nil }
        return OnboardingGreeting.sampleReport(
            template: greetingTemplate,
            firstName: overseer.firstName,
            fullName: overseer.fullName,
            lastName: overseer.lastName,
            now: now,
            calendar: calendar,
            locale: locale
        )
    }

    /// The theocratic year the earlier months card fills in: the current one.
    var earlierMonthsYear: TheocraticYear { TheocraticYear.containing(now, calendar: calendar) }

    /// Whether the status page offers to fill in earlier months: the chosen status has a yearly
    /// goal, and today is past the first month (September) of the theocratic year.
    var offersEarlierMonths: Bool {
        guard PublisherStatus.status(for: publisherStatus)?.yearlyGoalRule != nil else { return false }
        return now.yearMonth(using: calendar) != earlierMonthsYear.months[0]
    }

    private static func readOverseer(from defaults: UserDefaults) -> OverseerChoice {
        OverseerChoice(
            fullName: defaults.string(forKey: UserDefaultsKeys.overseerFullName) ?? "",
            phoneNumber: defaults.string(forKey: UserDefaultsKeys.overseerPhoneNumber) ?? "",
            firstName: defaults.string(forKey: UserDefaultsKeys.overseerFirstName) ?? "",
            lastName: defaults.string(forKey: UserDefaultsKeys.overseerLastName) ?? ""
        )
    }
}
