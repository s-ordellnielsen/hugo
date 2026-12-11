nonisolated enum UserDefaultsKeys {
    static let isOnboarding = "isOnboarding"
    static let hasRunInitialSetup = "hasRunInitialSetup"
    /// The onboarding steps whose setting the user changed, as an array of `OnboardingStep` raw values. Kept until onboarding finishes so the iCloud note stays correct after the app quits. Device-only: never add it to `SyncedSettings.keys`.
    static let onboardingChangedSteps = "onboardingChangedSteps"

    static let publisherStatus = "publisherStatus"
    static let plannerTargetBase = "plannerTargetBase"
    static let plannerExtraHours = "plannerExtraHours"
    /// Whether Overview adds the Buffer to the monthly goal it shows. Off by default.
    static let bufferInOverview = "bufferInOverview"
    /// Whether the Service Year tab adds the Buffer to the monthly goal it uses. Off by default.
    static let bufferInYear = "bufferInYear"

    static let overseerFullName = "overseerFullName"
    static let overseerPhoneNumber = "overseerPhoneNumber"
    static let overseerGreetingTemplate = "overseerGreetingTemplate"
    static let overseerFirstName = "overseerFirstName"
    static let overseerLastName = "overseerLastName"

    /// The month whose report reminder the user swiped away, as `ReportReminderSchedule.dismissalKey(for:)`. The next month's reminder shows again. Device-only: never add it to `SyncedSettings.keys`.
    static let dismissedReportReminder = "dismissedReportReminder"

    static let overviewListStyle = "overviewListStyle"

    /// Whether the accent is the pink `SecretColor` instead of mint ("AKS mode" in the debug menu). Device-only.
    static let usesSecretAccent = "usesSecretAccent"

    /// The UUID string of the default category. "" means the user cleared it.
    /// Synced. See `DefaultCategory`.
    static let defaultCategoryID = "defaultCategoryID"

    /// Whether this device has copied the old per-category default flag into
    /// `defaultCategoryID`. Device-only.
    static let hasMigratedDefaultCategory = "hasMigratedDefaultCategory"

    /// When this device last finished a sync with iCloud. Device-only.
    static let cloudSyncLastSuccess = "cloudSyncLastSuccess"

    /// The widget's copy of the settings it needs, as JSON in the App Group suite. Written by the app, read by the widget. Device-only: never synced, derived from the synced settings. See `WidgetSettings`.
    static let widgetSettings = "widgetSettings"
}
