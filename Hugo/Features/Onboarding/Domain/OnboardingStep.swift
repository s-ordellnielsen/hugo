import Foundation

/// One page of the first-run setup. The raw values are stored in `changedSteps`, so they never change.
/// The order on screen is `sequence(now:calendar:)`, which is not the raw order.
nonisolated enum OnboardingStep: Int, CaseIterable, Hashable {
    case welcome = 0
    case publisherStatus = 1
    case overseer = 2
    case earlierMonths = 3

    /// The pages in order. The earlier months page is only there when the current month is not
    /// September: there are no earlier months then.
    static func sequence(now: Date, calendar: Calendar) -> [OnboardingStep] {
        let hasEarlierMonths = now.yearMonth(using: calendar).month != 9
        return hasEarlierMonths
            ? [.welcome, .publisherStatus, .earlierMonths, .overseer]
            : [.welcome, .publisherStatus, .overseer]
    }

    /// The page's number in "Step N of …" within `sequence`. The welcome page has none.
    func setupNumber(in sequence: [OnboardingStep]) -> Int? {
        guard self != .welcome else { return nil }
        return sequence.firstIndex(of: self)
    }

    /// How many pages show "Step N of …": every page except the welcome page.
    static func setupCount(in sequence: [OnboardingStep]) -> Int {
        sequence.count - 1
    }

    /// The page after this one in `sequence`, or nil after the last page.
    func next(in sequence: [OnboardingStep]) -> OnboardingStep? {
        guard let index = sequence.firstIndex(of: self), index + 1 < sequence.count else { return nil }
        return sequence[index + 1]
    }

    /// The page before this one in `sequence`, or nil on the first page.
    func previous(in sequence: [OnboardingStep]) -> OnboardingStep? {
        guard let index = sequence.firstIndex(of: self), index > 0 else { return nil }
        return sequence[index - 1]
    }

    /// The symbol drawn large at the top of the page. `Image(systemName:)`
    /// fails silently on a bad name, so a test checks each one exists.
    var heroSymbol: String {
        switch self {
        case .welcome: "hand.wave.fill"
        case .publisherStatus: "person.crop.circle.badge.checkmark"
        case .overseer: "paperplane.fill"
        case .earlierMonths: "calendar.badge.clock"
        }
    }

    /// Whether this page says its setting came from the user's other devices
    /// through iCloud: the setting is filled in, and the user hasn't changed
    /// it during this onboarding. `changedSteps` is persisted by `OnboardingFlow`
    /// until onboarding finishes, so quitting and reopening the app keeps the
    /// answer. On a new install, a setting the user didn't enter can only have
    /// come from iCloud.
    func showsCloudNote(hasValue: Bool, changedSteps: Set<OnboardingStep>) -> Bool {
        hasValue && !changedSteps.contains(self)
    }
}
