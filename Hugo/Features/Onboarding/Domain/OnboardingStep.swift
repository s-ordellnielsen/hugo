/// One page of the first-run setup, in order.
nonisolated enum OnboardingStep: Int, CaseIterable, Hashable {
    case welcome
    case publisherStatus
    case overseer

    /// The page's number in "Step 1 of 2". The welcome page has none.
    var setupNumber: Int? {
        self == .welcome ? nil : rawValue
    }

    /// How many pages show "Step N of …": every page except the welcome page.
    static var setupCount: Int {
        allCases.filter { $0.setupNumber != nil }.count
    }

    /// The page after this one, or nil after the last page.
    var next: OnboardingStep? {
        OnboardingStep(rawValue: rawValue + 1)
    }

    /// The page before this one, or nil on the first page.
    var previous: OnboardingStep? {
        OnboardingStep(rawValue: rawValue - 1)
    }

    /// The symbol drawn large at the top of the page. `Image(systemName:)`
    /// fails silently on a bad name, so a test checks each one exists.
    var heroSymbol: String {
        switch self {
        case .welcome: "hand.wave.fill"
        case .publisherStatus: "person.crop.circle.badge.checkmark"
        case .overseer: "paperplane.fill"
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
