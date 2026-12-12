# Codemap

Read this file before exploring the repo. It points to the file you are most likely to edit for each area. `AGENTS.md` section 7 defines the folder roles used below: Screens (destinations), Views (embedded components), State (`@Observable` workflow classes), Domain (pure value logic) and Services (anything that touches `ModelContext` or the system). `CONTEXT.md` defines the domain terms. Types are written as `TypeName` (role folder). Paths are relative to the repo root.

## App

`Hugo/App` is composition only. `HugoApp` is the entry point, `AppRootView` holds the tab bar (`AppTab`), `AppBootstrapper` seeds defaults and runs first-launch work, `ModelContainerLoader` builds the container and `StoreLoadFailureView` shows when it cannot. `CloudTrackerLookup` asks CloudKit whether categories already exist before seeding, so a second device does not create duplicates. `HugoCommands` holds the iPad and Mac menu commands.
Tests: `HugoTests/App/`.

## DesignSystem

Generic UI with no feature types. Subfolders: `Components` (`AdaptiveTwoColumnStack`, `GradientSlider`, `MarkedProgressBar`, `MessageBubble`, `SelectableOptionRow`), `Modifiers` (`ReadableContentWidth`, `ErrorAlert`, `ContentHeightSheetDetents`, `FormSheetHeightFitsContent` for sheets sized to their `Form`, used by Add and Edit Entry), `Styles` (`CardButtonStyle`, `HugoToggleStyle`), `Motion` (`Motion`) and `Theme` (`HugoLayout` in `Theme.swift`, `CategoryColorStyle`). Geometry helpers sit next to their view as `*Geometry.swift` so tests can reach them.
Tests: `HugoTests/DesignSystem/`.

## Domain

Value types shared by several features: `YearMonth`, `RoundingRule`, `CategoryColor`, `HeadlineDuration`, `ServiceDurationFormatter` and `UserDefaultsKeys`. Every UserDefaults key lives in `UserDefaultsKeys`, with comments saying whether it syncs. `widgetSettings` is device-only: the widget's copy of its settings, in the App Group.
Tests: `HugoTests/Domain/`.

## Persistence

- Current schema: `SchemaV15` in `Hugo/Persistence/AppSchema.swift`. `CurrentSchema` is a typealias, and `Entry`, `Tracker`, `SubmittedReport`, `Plan` and `SchoolCredit` are typealiases to its models.
- Model definitions per version: `Hugo/Persistence/SchemaVersions/V15/` (`EntryV15`, `TrackerV15`, `SubmittedReportV15`, `PlanV15`; `SchoolCredit` is still `SchemaV14.SchoolCredit` through the typealias). Never edit an older version folder.
- Migration plan: `HugoMigrationPlan` in `Hugo/Persistence/HugoMigrationPlan.swift`. Add the new schema to `schemas` and a stage such as `migrateV14toV15`.
- Container creation: `ModelContainerFactory`. Store location: `StoreRelocator` decides between the legacy store and the App Group copy with a marker file, and `StoreCopier` (`StoreCopying`, `FileStoreCopier`) copies and verifies the files. Sync repair: `SyncDeduplicator` (merges duplicate categories and monthly reports) run by `SyncDeduplicationScheduler`.
- Other: `SubmittedReportSelection` picks the canonical report, `SubmittedReport+Submission` creates one, `ReportOrigin` says whether a report was sent or hand-entered, `ModelContext+IsolatedChange` holds the isolated-change helper. `Hugo/Persistence/Legacy/` holds `TrackerType` and old model leftovers.
- Tests: `HugoTests/Persistence/`. Schema migrations are tested in `SchemaMigrationTests.swift`, with helpers in `HugoTests/TestSupport/` (`InMemoryModelContainer`, `TemporaryStore`). `StoreRelocatorTests` and `ModelContainerFactoryTests` cover the store move. `StoreRelocator.markFreshInstallIfNeeded()` marks a fresh install's App Group store as confirmed, without overwriting an existing marker.

## PreviewSupport

`PreviewModelContainer` provides `.modelContainer(.preview)`. `ReportPreviewFixtures` provides sample entries, `summary`, `yearReport` and `ServiceMonth` values.

## Features/Categories

Add, edit, delete and pick categories, plus the Default category. The persisted model is `Tracker`.
- `AddCategoryView`, `CategoryDetailView`, `CategoryListView` (Screens). `CategoryPicker` (Screens) is the sheet version and `CategoryPickerList` (Screens) is the pushable list inside it. Entries (Add and Edit) push the list; Planner uses the sheet.
- `CategoryDeletionService`, `DefaultCategoryService` (Services). The latter also migrates the old per-category default flag.
- `DefaultCategory`, `CategoryName` (Domain). `DefaultCategoryDefinition` defines the seeded Field Service category.
- `CategoryColorPreset` (Domain) lists Category color choices. `TrackerCategoryColor.swift` extends `Tracker` with `setCategoryColor`.
Terms: Category, Category kind, Field Service category, Credit category, Default category, Category color.
Tests: `HugoTests/Features/Categories/`.

## Features/EarlierMonths

Typing the whole hours of months before the user started using Hugo, as hand-entered reports. Used by onboarding and by the Edit hours button on a hand-entered month's page.
- `EarlierMonthsView` (Screens) is the sheet: a native `Form`, one section per month. `EarlierMonthsLineRow` (Views) is one row per line with its hours field.
- `EarlierMonthsFormModel` (State) holds the typed hours and loads and saves them.
- `EarlierMonthsPlan`, `EarlierMonthsSource`, `EarlierMonthsLine`, `EarlierMonthLock` (Domain) decide which months are listed, which are locked and which lines show. `EarlierMonthsSummary` (Domain) counts the saved months and hours for the status page card.
- `EarlierMonthsService` (Services) reads the year's entries and reports and writes the hand-entered reports.
Terms: Hand-entered report.
Tests: `HugoTests/Features/EarlierMonths/`.

## Features/Entries

Add, view and edit Entries. Read an entry's category through `entry.resolvedCategory()` in `EntryCategory.swift`, never `entry.tracker`.
- `AddEntryFormModel` (State) holds the add and edit form workflow.
- `AddEntryView`, `EntryDetailView`, `EntryTimePickerView` (Screens).
- `EntryRow`, `BibleStudiesRow` (button that becomes a stepper, shared by Add and Edit Entry), `DurationInput`, `DurationDial`, `DurationReadout`, `EntryContextMenu` (Views). `DurationInput` (typing), `DurationDial` (swipe area, hold to zoom), `DurationDialTicks` (tick drawing) and `DurationReadout` (hours and minutes) are the duration control in Add Entry, Edit Entry and the Planner's plan form.
- `EntryCategory` (Domain) resolves the Category snapshot. `BibleStudiesRule`, `CategoryTotals` (Domain). `DurationDialScale` (anchored offset-to-minutes mapping, zoom and tick math) and `TypedDuration` (digit entry) (Domain).
Terms: Entry, Category snapshot, Untracked entry, Logged time.
Tests: `HugoTests/Features/Entries/`.

## Features/Help

In-app help articles. Article text is Markdown in `Hugo/Resources/Markdown/Help/` (`Base.lproj`, `da.lproj`), parsed by swift-markdown and drawn with Hugo's own views. Supported syntax: `#` title, `##` and `###`, paragraphs, lists, bold, italic, code and links, `>` quotes as cards, and GitHub alerts (`> [!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]`, `[!CAUTION]`).
Five directives, each alone on a line, draw custom blocks: `@RoundingExample(rule: up|down|transfer, minutes: 1...600)` draws an example pill from `ReportingLineCalculator`, and `@CreditLimitExample` draws the "Try it" credit limit card from the regular pioneer's `YearlyGoalRule`. `@ReportMessageExample` draws the message the overseer receives, built by `ReportComposer`; `@PlannerDayExample` draws a real `PlannerDayCell` from `PlanMatcher` with a stepper for logged Field Service time; `@YearTotalExample` draws September and October under a chosen rounding rule from `HelpRoundingExample`. These three take no arguments. An unknown directive or bad arguments draw nothing.
`HelpArticle`, `HelpTopic` (groups the all-help list: Reports, Planner, Service Year), `HelpDocument` (the parsed page), `HelpDocumentParser`, `HelpExample`, `HelpRoundingExample`, `HelpCreditLimitExample`, `HelpReportMessageExample`, `HelpPlannerDayExample` and `HelpYearTotalExample` (Domain), `HelpView` and `HelpArticleListView` (Screens; the list is Settings > Help and the Tab menu's all-help sheet), `HelpMenu`, `HelpDocumentView`, `HelpCallout`, `HelpRoundingExampleView`, `HelpCreditLimitExampleView`, `HelpExampleEyebrow`, `HelpReportMessageExampleView`, `HelpPlannerDayExampleView` and `HelpYearTotalExampleView` (Views).
Tests: `HugoTests/Features/Help/`.

## Features/Onboarding

First-launch flow, shown as a full-screen cover (`AppRootView`). `OnboardingView` (Screens) is one container inside a `NavigationStack`: the back button sits in the navigation bar, a fixed button at the bottom, and the pages slide between them. The three pages `OnboardingWelcomePage`, `OnboardingPublisherStatusPage` and `OnboardingOverseerPage` (Screens) are content only.
- `OnboardingEarlierMonthsCard` (Views) is the earlier months card on the publisher status page. The page shows it for a status with a yearly goal, and not in September.
- `OnboardingFlow` (State) holds the current step, the settings the pages write and the changed steps, which persist until onboarding finishes so the iCloud note survives a restart.
- `OnboardingStep`, `OnboardingHero`, `OnboardingGoalFigure`, `OnboardingGreeting`, `OverseerChoice` (Domain). `OnboardingStep.sequence` gives the pages in order.
- `OnboardingPageLayout`, `OnboardingStepBar`, `OnboardingHeroSymbol`, `OnboardingWelcomeHero`, `OnboardingGoalFigureView`, `OnboardingGreetingBubble`, `OnboardingNote`, `OnboardingFeatureRow`, `OnboardingEarlierMonthsCard` (Views).
- `OnboardingWelcomeHero` (Views) is the welcome page's top: the app icon with its needle drawn separately (`AppIconFace` and `AppIconNeedle` in `Hugo/Assets.xcassets`) and feature symbols that burst out from behind it in every direction.
Terms: Overseer, Publisher status.
Tests: `HugoTests/Features/Onboarding/`.

## Features/Overview

The first tab: month progress and the entry list.
- `OverviewView` (Screens) is the tab root. `PlanPaceSheet`, `CarriedInBreakdownSheet` (Screens).
- `OverviewMetrics` (Domain) computes the numbers the screen shows. `PlanPaceSentence.swift` (an extension of `PlanPace`), `MonthlyProgressStatus`, `MonthlyCircleFill` (Domain).
- `MonthlyProgressCard`, `OverviewListView`, `ReportReminderCard` (Views; compact, swipe hides it for the month, zooms into the submit sheet).
Terms: Monthly goal, Counted time, Plan pace, Carried-in entry.
Tests: `HugoTests/Features/Overview/`.

## Features/Planner

Plans per day and the monthly target. `PlannerView` (Screens) is the tab root.
- `PlanService` (Services) writes Plans. `PlanFormModel` (State) drives `PlanFormView` (Screens).
- `PlannerTarget`, `PlanPace`, `PlanMatcher`, `PlannedItem`, `PlannerMonth` (Domain). `PlanMatcher` decides which Entries cover which Plans. `PlanMoveRequest` and `PlanMoveRule` describe dragging a day's plans to another day.
- `PlannerCalendarGrid`, `PlannerDayCell`, `PlannerMonthPage` (Views).
- `PlannerDaySheet`, `PlannerTargetSettingsView`, `BufferScopeSettingsView` (Screens).
Terms: Planner, Plan, Still planned, Projected time, Monthly target, Adjusted target, Buffer, Plan pace, Covered time, Unplanned time, Logging a plan.
Tests: `HugoTests/Features/Planner/`.

## Features/PublisherStatus

The publisher status choice and its goal rules. `PublisherStatus` (Domain) holds the status values and their monthly and yearly goals. `PublisherStatusOptionsView` (Screens), `PublisherStatusOptionRow` (Views).
Terms: Publisher status, Monthly goal, Yearly goal.
Tests: `HugoTests/Features/PublisherStatus/`.

## Features/Reports

Building and sending the monthly report.
- `ReportingLineCalculator`, `MonthlyReportBuilder`, `MonthlyReportSummary`, `ReportingLine` (Domain) turn Entries into reporting lines and rounding.
- `ServiceMonth` (Domain) combines a month, its entries and its canonical report. It also reports unreported changes.
- `ReportComposer` (Domain) renders the greeting template and message.
- `SubmitReportFormModel` (State) drives `SubmitReportView` (Screens). It takes `now`, `calendar`, `locale` and `UserDefaults`.
- `ReportSubmissionService` (Services) saves the `SubmittedReport`.
- `CarriedInTime`, `ReportAdjustments`, `ReportReminderSchedule` (Domain).
Terms: Report, Submitted report, Service month, Reporting line, Remainder, Rounding rule, Transfer, Reported hours, Unreported change, Due month, Greeting template, Canonical report, Placeholder report, Hand-entered report.
Tests: `HugoTests/Features/Reports/`.

## Features/SchoolCredits

School credit hours, stored as `SchoolCredit`. `SchoolCreditService` (Services), `School`, `SchoolCreditLine` (Domain). The entry form is `SchoolCreditFormView` in ServiceYear.
Terms: School, School credit, Credit.
Tests: `HugoTests/Features/SchoolCredits/`.

## Features/ServiceYear

The Service Year tab and the theocratic year logic.
- `TheocraticYear` (Domain) is the only place for theocratic year date logic.
- `TheocraticYearReportBuilder`, `TheocraticYearReport` (Domain) aggregate months for a year. `TheocraticYearReport.categoryTotals` sums categories over the year.
- `YearDetailMonthLine` (Domain) is one month row on the year details screen.
- `YearlyGoalRule`, `YearlyGoalProgress` (Domain) apply the Credit allowance to the Yearly goal and work out the time needed each month.
- `ServiceYearView`, `ServiceYearDetailView`, `MonthDetailView` (Screens).
- `ServiceYearMonthRow`, `TheocraticYearPicker`, `YearGoalBarView`, `YearMonthChartView` (Views).
Terms: Theocratic year, Year total, Counted time, Credit allowance, Yearly goal, Expected time.
Tests: `HugoTests/Features/ServiceYear/`.

## Features/Settings

Settings screens and sync status.
- `SettingsView`, `GeneralSettingsView`, `ReportSettingsView`, `OverseerSettingsView`, `DebugSettingsView` (Screens).
- `SyncedSettings` (Domain) lists which UserDefaults keys sync. `SettingsSyncService` (Services) mirrors them to iCloud.
- `CloudSyncMonitor` (State), `CloudAccountStatusReader` (Services), `CloudSyncStatus` (Domain).
- `DiagnosticsCollector` (Services), `DiagnosticsReport` (Domain).
Terms: Synced setting, Greeting template, Overseer, Publisher status.
Tests: `HugoTests/Features/Settings/`.

## Features/SymbolPicker

Icon picker for categories. `SymbolPicker` (Screens), `SymbolSet`, `SymbolDefinition`, `SymbolAttribute` (Domain).
Tests: `HugoTests/Features/SymbolPicker/`.

## Features/TabMenu

The ellipsis toolbar menu on the Overview, Planner and Service Year tab roots: page items passed by the tab, then Help and Settings. `TabMenuItem` and `TabMenuSheet` (Domain), `TabMenu` (Views). Tests: `HugoTests/Features/TabMenu/`.

## Features/Widget

Shared logic for the home screen widget: `WidgetSettings`, `MonthProgress` (Domain). `WidgetSettingsMirror`, `WidgetStoreReader` (read-only App Group store), `WidgetRefreshScheduler` (Services). This folder is a member of the app and the widget. `HugoWidget/` at the repo root holds the WidgetKit glue and views (small and medium Month progress), and is a member of the widget only.
Tests: `HugoTests/Features/Widget/`.

## Where to look for

| Task | Start here |
| --- | --- |
| Add a category field | New `VersionedSchema` in `Hugo/Persistence/SchemaVersions/`, `Hugo/Persistence/AppSchema.swift`, `Hugo/Persistence/HugoMigrationPlan.swift`, test in `HugoTests/Persistence/SchemaMigrationTests.swift`, then `Hugo/Features/Categories/Screens/AddCategoryView.swift`. Deploy the CloudKit schema first. |
| Change theocratic year logic | `Hugo/Features/ServiceYear/Domain/TheocraticYear.swift` |
| Change report composition or rounding | `Hugo/Features/Reports/Domain/ReportComposer.swift`, `ReportingLineCalculator.swift`, `Hugo/Domain/RoundingRule.swift` |
| Change the yearly goal or credit allowance | `Hugo/Features/ServiceYear/Domain/YearlyGoalRule.swift` |
| Add a setting | Key in `Hugo/Domain/UserDefaultsKeys.swift`, UI in `Hugo/Features/Settings/Screens/`, and `Hugo/Features/Settings/Domain/SyncedSettings.swift` if it syncs |
| Change where the store lives | `Hugo/Persistence/StoreRelocator.swift`, `Hugo/Persistence/ModelContainerFactory.swift` |
| Change what duplicates sync merges | `Hugo/Persistence/SyncDeduplicator.swift` |
| Add a reusable component | A role folder in `Hugo/DesignSystem/`, if it passes the admission rule in `AGENTS.md` |
| Change layout tokens | `Hugo/DesignSystem/Theme/Theme.swift` (`HugoLayout`) |
| Add a preview fixture | `Hugo/PreviewSupport/ReportPreviewFixtures.swift`, or `PreviewModelContainer.swift` for stored data |
| Add a test container or store | `HugoTests/TestSupport/InMemoryModelContainer.swift` |
| Add a help article | Markdown in `Hugo/Resources/Markdown/Help/Base.lproj/` (a `> [!NOTE]`-style alert makes a callout card), then `Hugo/Features/Help/Domain/HelpArticle.swift`; `@RoundingExample(rule:, minutes:)`, `@CreditLimitExample`, `@ReportMessageExample`, `@PlannerDayExample` and `@YearTotalExample` add example blocks |
| Add an item to a tab's menu | the tab's `TabMenu(helpArticles:) { ... }` call; a standard item for every tab: `Hugo/Features/TabMenu/Domain/TabMenuItem.swift` then `Views/TabMenu.swift` |
| Change the onboarding steps or pages | `Hugo/Features/Onboarding/Domain/OnboardingStep.swift`, then the page in `Hugo/Features/Onboarding/Screens/` and `OnboardingView.swift` |
| Change how a hand-entered month is shown or counted | `Hugo/Features/Reports/Domain/ServiceMonth.swift`, `Hugo/Features/EarlierMonths/` |
| Change user-facing strings | `Hugo/Resources/Localizable.xcstrings` |
| Add a build flag | `Configuration/*.xcconfig` and the table in `README.md` |
| Change what the widget shows | `Hugo/Features/Widget/Domain/MonthProgress.swift`, `HugoWidget/MonthProgressWidgetView.swift` |
| Give the widget another setting | `Hugo/Features/Widget/Domain/WidgetSettings.swift` and `WidgetSettingsMirror.swift` |
