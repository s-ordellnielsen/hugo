# Plan 182: Fill in the hours of earlier months as hand-entered reports, starting in onboarding

> **Executor instructions**: Follow this plan step by step. Run every verification command and confirm the expected result before moving to the next step. If anything in the "STOP conditions" section occurs, stop and report. Do not improvise. You cannot load skills; every rule you need is written here. Commit on `main` with `feat(...)` / `test(...)` messages (Conventional Commits). When done, update this plan's row in `plans/README.md` unless a reviewer told you they maintain the index.
>
> **Drift check (run first)**: `git diff --stat b922729..HEAD -- Hugo/Persistence Hugo/Features/Reports Hugo/Features/ServiceYear Hugo/Features/Onboarding Hugo/Features/Categories CODEMAP.md CONTEXT.md`
> If an in-scope file changed, compare the excerpts below with the live code; on a mismatch treat it as a STOP condition.

## Status

- **Priority**: P2
- **Effort**: L + owner
- **Risk**: MED (schema change, CloudKit sync)
- **Depends on**: plans/181-onboarding-single-container.md (done, including Revision 1)
- **Category**: direction
- **Planned at**: commit `b922729`, 2026-12-11
- **Issue**: [SLN-359](https://linear.app/sebastianln/issue/SLN-359) (related: [SLN-358](https://linear.app/sebastianln/issue/SLN-358))
- **Tier**: Large, because it adds a schema version (`SchemaV15`, CloudKit-synced), and spans Reports, ServiceYear, Categories and Onboarding.

## Why this matters

A user who installs Hugo in, say, December has no entries for September to November, so the year total and the yearly goal look far too low. Entries are capped at 24 hours (`AddEntryView.maxDuration`), so a whole month cannot be typed as one entry. Instead the user types the whole hours Hugo should treat as already reported, per reporting line, for each earlier month. Hugo saves one `SubmittedReport` per filled-in month with reporting lines and no entries, marked as made by hand. `ServiceMonth.contribution` and `YearlyGoalProgress` already count such a report correctly. The work is the new field, the screen, the onboarding step, and keeping every place that reads reports from treating a hand-entered report as final (no "Submit again", no false "changed" warning).

## Owner decisions (2026-12-11) and advisor defaults the owner can change

Fixed by the owner: no entries are created; one optional field on `SubmittedReport` says how the report was made, in a new `SchemaV15`; onboarding gets one optional step, current theocratic year only, only when the current month is not September, placed right after the publisher status step; the screen takes the theocratic year as an input so a later Service Year or Settings entry point can reuse it (that entry point is NOT in this plan).

Advisor defaults (change only if the owner says so):

1. **Months that already have entries or a sent report** (owner, 2026-12-11): every earlier month is listed, but a month with entries or a sent report is **locked**: its card is greyed out, its fields are disabled, and a line under the month name explains why ("You've already added entries for this month…" or "You've already sent a report for this month."). The user can never type hours for such a month, so a month is never counted twice. A sent report takes precedence over entries for the explanation. A hand-entered month without entries stays editable.
2. **Fixing a typo later** (owner, 2026-12-11: only for hand-entered reports made by this feature): the **Edit hours** action exists only when the month's canonical report is hand-entered (`isHandEntered`, origin `handEntered`). Sent reports and placeholder reports keep exactly today's buttons and behaviour; they never get Edit hours. The month detail page of a hand-entered month shows an **Edit hours** button (instead of the submit button) that opens the same `EarlierMonthsView` as a sheet for that month's theocratic year, prefilled. A month whose lines are all left at 0 is not saved, and an existing hand-entered report of that month is deleted, so clearing a month removes it. No separate delete UI.
3. **Bible studies**: left out. A hand-entered report has `totalBibleStudies = 0`. (Simplicity principle; the owner can add a per-month number later.)
4. **Layout**: one card per month (the onboarding card look: `secondarySystemGroupedBackground`, `HugoLayout.CornerRadius.card`), month name as a header, then one `LabeledContent`-style row per reporting line with a trailing number field. No custom grid. Rows wrap (label above field) at accessibility text sizes. Reporting lines are the Field Service line plus one line per Credit category; Field Service categories all share the one Field Service line, so they get no row of their own.
5. **Sent beats hand-entered, or latest wins?** Latest `submittedAt` wins, which is the existing rule in `SubmittedReportSelection.shouldPrefer`. No code change there, only tests. Reason: it needs no new precedence rule, it uses synced attributes only, and the most recent deliberate action is the one the user meant. Hand-entered reports are never offered a "submit again", so the case only arises from two devices.
6. **School credit in a hand-entered month**: the report stores no school credit (`schoolCreditHours` stays nil) and `ServiceMonth.contribution` adds the month's live school credit for a hand-entered report, so credit added later still counts.
7. **`categories` (SubmittedCategory snapshots)** are NOT written. Reporting lines already hold name, kind and hours, and SLN-290 removed the writing of unread report fields. (The owner asked for snapshots; this is the one deviation, listed in the report.)

## Current state

Read these; they are excerpted for confirmation only.

- `Hugo/Persistence/AppSchema.swift`: `SchemaV14` (version `Schema.Version(11, 0, 0)`) has `typealias Report = SchemaV13.Report` and models `[Entry, Tracker, Report, SubmittedReport, Plan, SchoolCredit]`. `CurrentSchema = SchemaV14` and the typealiases `Entry`, `Tracker`, `SubmittedReport`, `Plan`, `SchoolCredit` follow it.
- `Hugo/Persistence/SchemaVersions/V14/`: `EntryV14.swift`, `TrackerV14.swift`, `PlanV14.swift`, `SubmittedReportV14.swift`, `SchoolCreditV14.swift`, each `extension SchemaV14 { @Model final class ... }`. `SubmittedReportV14` has `schoolCreditHours: Int?` and `reportingLines: [SubmittedReportingLine] = []`. Its `init` does not take `schoolCreditHours`.
- `Hugo/Persistence/HugoMigrationPlan.swift`: `schemas` ends with `SchemaV13.self, SchemaV14.self`; `stages` ends with `migrateV12toV13, migrateV13toV14`; `migrateV13toV14` is `.lightweight(fromVersion: SchemaV13.self, toVersion: SchemaV14.self)` with a doc comment.
- Plan 181's V14 commit (`7a0bc9e`) is the pattern: copy the changed model and the models that relate to it into the new version folder, add the schema enum, add the stage, add a migration test. `SchoolCredit` has no relationships, so V15 reuses `SchemaV14.SchoolCredit` through a typealias (like `Report`).
- `Hugo/Persistence/SubmittedReport+Submission.swift`: `submittedDate`, `firstSubmittedDate`, `isSubmitted`, `entriesCutoff`.
- `Hugo/Persistence/SubmittedReportSelection.swift`: `shouldPrefer` picks submitted over placeholder, then latest `submittedDate`, then larger `entriesCutoff`.
- `Hugo/Persistence/SyncDeduplicator.swift`: `mergeDuplicateMonthlyReports` uses `SubmittedReportSelection.canonical`. It skips a month when two submitted reports tie on `submittedDate` and `entriesCutoff`.
- `Hugo/Features/Reports/Domain/ServiceMonth.swift`: `contribution` (submitted branch sums line `submittedHours` per type plus `report.schoolCreditHours`), `adjustments`, `submitActionTitle`, private `unreportedChange`, `isComparable`, `hasChangedTotals`.
- `Hugo/Features/Reports/Services/ReportSubmissionService.swift`: `submit(...)` creates or updates the report (reusing a placeholder row), sets `entriesClosedAt`, `reportingLines = results.map(\.persisted)`. `ReportingLineResult.persisted` is in `ReportingLine.swift`: `typeRaw`, `typeName: line.id`, `durationInSeconds`, `submittedHours`, `roundingRaw: rule?.rawValue ?? ""`. The Field Service line has `id == ""`; a Credit line's id is its category name.
- Readers of submitted reports: `ReportReminderSchedule.reminderMonth` (uses `isSubmitted`), `SubmitReportFormModel` (`existingSubmission`, `changesSubmittedNextMonth`), `MonthDetailView` (`reportStatus`, `submitButton`, `header`), `ServiceYearMonthRow` (`submissionStatus`, `quickActions`), `MonthReportDragSource`, `ReportComposer.reportedText`, `TheocraticYearReportBuilder` (through `ServiceMonth.make`), `PlannerTarget`. SubmitReportView is presented from `MonthDetailView`, `ServiceYearMonthRow` and `ReportReminderCard` (the card only shows for an unsubmitted month).
- Onboarding (plan 181): `OnboardingStep` (Domain) is `Int` raw-valued, `welcome, publisherStatus, overseer`, with `setupNumber`, `setupCount`, `next`, `previous`, `heroSymbol`, `showsCloudNote`. `OnboardingFlow` (State) holds `step`, `changedSteps` (persisted as raw ints), `canContinue`, `advance()`, `back()`, `finish()`. `OnboardingView` loops `OnboardingStep.allCases` in a ZStack with `index = step.rawValue`. `OnboardingTopBar(step:canGoBack:back:)` draws `OnboardingProgressBar(current: step.setupNumber, total: OnboardingStep.setupCount)`. Pages use `OnboardingPageLayout(heroSymbol:isCurrent:title:explanation:showsCloudNote:content:)`. Tests: `HugoTests/Features/Onboarding/Domain/OnboardingStepTests.swift`, `State/OnboardingFlowTests.swift`.
- `AddCategoryView` (Categories/Screens) is a self-contained sheet with its own `NavigationStack`, and `@State private var type: TrackerType = .main`. It has no explicit `init`.
- `AGENTS.md` rules that apply: Swift 6 strict concurrency, MainActor default isolation; `@Observable @MainActor` state classes; Views hold no data mapping; Domain is `nonisolated` where possible with no `ModelContext`; Services touch the `ModelContext`; inject `now`, `calendar`, `locale`, `UserDefaults`; use `TheocraticYear` and `YearMonth`, never new date logic; tests use Swift Testing and `InMemoryModelContainer.make()`; never edit an old schema version; 4-space indentation; no catch-all folders.
- `CONTEXT.md` has "Placeholder report" (_Avoid_: Sentinel, backfill), "Submitted report", "Reporting line", "Canonical report", "Reported hours". Format: `**Term**:` then one or two sentences, optional `_Avoid_:` line.

## Design (read before the steps)

**Origin of a report.** New file `Hugo/Persistence/ReportOrigin.swift`:

```swift
/// How a submitted report was made. Stored as a string on `SubmittedReport`.
nonisolated enum ReportOrigin: String, Sendable {
    /// Built from the month's entries and sent. Also what nil means.
    case sent
    /// Typed in as whole hours per reporting line, with no entries behind it.
    case handEntered
}
```

In `SubmittedReport+Submission.swift` add `var origin: ReportOrigin { originRaw.flatMap(ReportOrigin.init(rawValue:)) ?? .sent }` and `var isHandEntered: Bool { isSubmitted && origin == .handEntered }`. A raw value from a newer build that this build does not know reads as `.sent`.

**New domain term** in `CONTEXT.md`, placed right after "Placeholder report":

```
**Hand-entered report**:
A submitted report the user typed in as whole hours for each reporting line, for a month without entries, such as a month before the user started using Hugo. It counts as submitted and holds no entries, so it is never built again from entries.
_Avoid_: Backfill, manual report, imported report
```

Change nothing else in CONTEXT.md.

**Feature folder.** New `Hugo/Features/EarlierMonths/` (not ServiceYear, because Onboarding and a later Settings entry point both use it and ServiceYear is a tab; not Reports, which is the send workflow). It depends on Reports, ServiceYear and Categories types; none of them depends on it except the sheet button in `MonthDetailView` and the onboarding page. Files:

- `Domain/EarlierMonthsLine.swift`: `nonisolated struct EarlierMonthsLine: Identifiable, Hashable, Sendable { let id: String; let type: TrackerType; let name: String; let iconName: String }`. `id == ""` is the Field Service line (name "", icon `figure.walk`), otherwise the Credit category's name.
- `Domain/EarlierMonthsSource.swift`: `nonisolated struct EarlierMonthsSource: Sendable` with `monthsWithEntries: Set<YearMonth>`, `sentMonths: Set<YearMonth>` (canonical report is a submitted sent report), `handEntered: [YearMonth: [String: Int]]` (line id to hours, from the canonical hand-entered report) and `creditLines: [EarlierMonthsLine]` (one per `.separate` Tracker, sorted by name with `localizedStandardCompare`).
- `Domain/EarlierMonthsPlan.swift`: `nonisolated enum EarlierMonthsPlan` with
  - `static func months(in year: TheocraticYear, now: Date, calendar: Calendar) -> [YearMonth]`: take `year.months`; keep a month only if `month < now.yearMonth(using: calendar)` (so the current year lists months before the current month, a past year lists all twelve, a future year lists none). Nothing else is dropped; locked months are listed too.
  - `static func lock(for month: YearMonth, source: EarlierMonthsSource) -> EarlierMonthLock?`: `.sent` when `source.sentMonths.contains(month)`, else `.hasEntries` when `source.monthsWithEntries.contains(month)`, else nil (editable). New `Domain/EarlierMonthLock.swift`: `nonisolated enum EarlierMonthLock: Sendable, Equatable { case sent, hasEntries }`, with a `var explanation: LocalizedStringResource` returning `earlierMonths.locked.sent` / `earlierMonths.locked.entries`.
  - `static func lines(source: EarlierMonthsSource) -> [EarlierMonthsLine]`: the Field Service line first, then `source.creditLines`, then any line id that appears in `source.handEntered` but not yet in the list (a deleted or renamed Credit category), as a `.separate` line with `iconName: "tag.fill"`, so editing never drops hours.
  - `static let maximumHours = 744` (31 days times 24).
- `Services/EarlierMonthsService.swift`: `@MainActor struct EarlierMonthsService { init(context: ModelContext, calendar: Calendar = .current) }` with
  - `func load(year: TheocraticYear) throws -> EarlierMonthsSource`: fetch Entries in `year.dateRange(calendar:)` (a `FetchDescriptor<Entry>` with a `#Predicate` on `date`), map to `date.yearMonth(using: calendar)`; fetch all `SubmittedReport` and `SubmittedReportSelection.canonicalByMonth`; for months of the year classify the canonical report (`isHandEntered` goes to `handEntered` using each line's `typeName` as the line id for `.separate` and `""` for `.main`, summing `submittedHours` per id; `isSubmitted && !isHandEntered` goes to `sentMonths`); fetch `Tracker`s with `type == .separate`.
  - `func save(_ hours: [YearMonth: [String: Int]], lines: [EarlierMonthsLine], months: [YearMonth], now: Date) throws`: for each month in `months` (only those; never touch any other month), let `typed` = the lines with hours greater than 0 and `existing` = the month's canonical report (from `SubmittedReportSelection.canonicalByMonth` of all reports). Skip the month if `existing` is a sent submitted report, and skip it if the month has any entry (fetch the entries of the months being saved; this is the safety net behind the locked UI, so a locked month is never written even if the caller passes it). If `typed` is empty: delete `existing` when it `isHandEntered`, otherwise do nothing. Otherwise build `SubmittedReportingLine`s (`typeRaw: line.type.rawValue`, `typeName: line.id`, `durationInSeconds: Double(hours) * 3600`, `submittedHours: hours`, `roundingRaw: ""`), Field Service line first. If `existing` is hand-entered and its stored hours per line id equal the typed ones, skip it (no churn). Else reuse `existing` (it is hand-entered or a placeholder) or insert a new `SubmittedReport(year:month:)`, and set: `originRaw = ReportOrigin.handEntered.rawValue`; `firstSubmittedAt` to `now` if `firstSubmittedDate == nil`; `submittedAt = now`; `entriesClosedAt = now`; `actualTotalSeconds` = sum of `durationInSeconds`; `submittedHours` = sum of hours; `totalBibleStudies = 0`; `schoolCreditHours = nil`; `reportingLines`. Save the context once at the end.
- `State/EarlierMonthsFormModel.swift`: `@MainActor @Observable final class EarlierMonthsFormModel`. Init: `init(year: TheocraticYear? = nil, now: Date = .now, calendar: Calendar = .current)`; `year` defaults to `TheocraticYear.containing(now, calendar:)`. State: `private(set) var months: [YearMonth]`, `private(set) var lines: [EarlierMonthsLine]`, `private(set) var hasLoaded = false`, stored `hours: [YearMonth: [String: Int]]` (private(set)). API: `func load(using service: EarlierMonthsService) throws` (loads the source, computes `months` and `lines`, and on the first load fills `hours` from `source.handEntered`; on later loads keeps typed hours and only refreshes `months` and `lines`, which is what runs after the user adds a Credit category); `func hours(for month: YearMonth, line: EarlierMonthsLine) -> Int?` (nil when not typed); `func setHours(_ value: Int?, for month: YearMonth, line: EarlierMonthsLine)` (nil or a value at or below 0 removes the entry; otherwise clamp to `EarlierMonthsPlan.maximumHours`); `func lock(for month: YearMonth) -> EarlierMonthLock?` (from the loaded source through `EarlierMonthsPlan.lock`); `setHours` ignores a locked month; `var hasAnyHours: Bool`; `func save(using service: EarlierMonthsService) throws` (calls `service.save(hours, lines: lines, months: months.filter { lock(for: $0) == nil }, now: now)`). On load, `hours` is prefilled from `source.handEntered` only for unlocked months. It keeps no `ModelContext`, like `SubmitReportFormModel`.
- `Views/EarlierMonthsEditor.swift`: `struct EarlierMonthsEditor: View { let model: EarlierMonthsFormModel; let isEditing: FocusState<Bool>.Binding; var onAddCreditCategory: () -> Void }`. A `VStack(alignment: .leading, spacing: HugoLayout.Spacing.section)` with no scroll view of its own (the caller scrolls): one `EarlierMonthsMonthCard` per listed month (passing `model.lock(for: month)`), then a footer text block (`earlierMonths.footer.help`), then a `Button("earlierMonths.addCredit.button", systemImage: "plus")` with `.buttonStyle(.glass)` that calls `onAddCreditCategory`.
- `Views/EarlierMonthsMonthCard.swift`: takes `lock: EarlierMonthLock?`. The month name (`month.monthYearString(locale:calendar:)`, `.headline`, `.accessibilityAddTraits(.isHeader)`). When `lock` is non-nil: directly under the name a line with a `lock.fill` symbol and `Text(lock.explanation)` in `.footnote`, `.secondary`, `.fixedSize(horizontal: false, vertical: true)`; the line rows below are still shown but `.disabled(true)`, with empty fields, and the whole card's content is greyed (`.foregroundStyle(.secondary)` on the rows and the card's background `Color(.tertiarySystemFill)` instead of the normal card background), so it reads as "not available" in light and dark mode without relying on color alone (the explanation text says it). VoiceOver reads the month name and the explanation, and the disabled fields as dimmed. Then for each line a row. Row = `ViewThatFits(in: .horizontal)` with a horizontal layout (icon and name left, number field right, field width fixed by `@ScaledMetric`) and a vertical fallback (name above, field full width). The field is `TextField("earlierMonths.hours.placeholder", value: binding, format: .number)` with `.keyboardType(.numberPad)`, `.multilineTextAlignment(.trailing)`, `.monospacedDigit()`, and an `accessibilityLabel` that combines the month and the line ("September, Field Service, hours"; use a localized string key with two arguments). The binding is `Binding<Int?>(get: { model.hours(for: month, line: line) }, set: { model.setHours($0, for: month, line: line) })`. The card takes the `FocusState<Bool>.Binding` from the editor and applies `.focused(isEditing)` to every field. The enclosing view (screen or onboarding page) owns `@FocusState private var isEditing: Bool`, adds `.scrollDismissesKeyboard(.interactively)` on its `ScrollView`, and a keyboard toolbar `ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("common.done") { isEditing = false } }` (the number pad has no Return key).
- `Screens/EarlierMonthsView.swift`: the standalone sheet. `struct EarlierMonthsView: View { init(year: TheocraticYear, onSaved: ...) }`; owns `@State private var model: EarlierMonthsFormModel`, `@Environment(\.modelContext)`, `@Environment(\.dismiss)`, `@State private var errorMessage: String?`, `@State private var isAddingCategory = false`, `@FocusState private var isEditing`. Body: `NavigationStack { ScrollView { EarlierMonthsEditor(...).padding(...) }.background(Color(.systemGroupedBackground)).editorialNavigationTitle("earlierMonths.title") .toolbar { Cancel (placement `.cancellationAction`, "common.dismiss"... use the existing cancel key used by other sheets, find it with `grep -rn "cancellationAction" Hugo/Features`), Save (placement `.confirmationAction`, `Button("earlierMonths.save.button")`) } }`. A `.task` loads the model with `EarlierMonthsService(context:)` and sets `errorMessage` on a throw. Save calls `model.save`, dismisses on success, sets `errorMessage` on failure. `.errorAlert(message: $errorMessage)`. `.sheet(isPresented: $isAddingCategory, onDismiss: reload) { AddCategoryView(initialKind: .separate) }` where `reload` calls `model.load(using:)` again. If `model.months` is empty after loading, show a `ContentUnavailableView("earlierMonths.empty.title", systemImage: "calendar", description: Text("earlierMonths.empty.description"))` instead of the editor.
- Onboarding page: `Hugo/Features/Onboarding/Screens/OnboardingEarlierMonthsPage.swift` (Step 6).

Only the onboarding page and the month detail sheet use `EarlierMonthsView`/`EarlierMonthsEditor` in this plan.

**Rules for every reader of reports** (decisions, all implemented in the steps):

| Reader | Hand-entered report does |
| --- | --- |
| `ServiceMonth.contribution` | counts its lines plus the month's live school credit (default 6) |
| `ServiceMonth.unreportedChange` | always nil: no `.newEntries`, no `.changedTotals`, no comparison |
| `ServiceMonth.adjustments` | nil (lines have `roundingRaw == ""` and remainder 0; add an explicit guard too) |
| `ServiceMonth.submitActionTitle` / submit buttons | not offered; replaced by Edit hours on the month detail page, hidden in the year row's quick actions |
| `ServiceMonth.isUnreported(_:)` | false |
| `MonthReportDragSource` | not draggable (no Bible studies data to send) |
| `ReportReminderSchedule` | unchanged: it counts as submitted, so no reminder for that month |
| `SubmittedReportSelection` / `SyncDeduplicator` | unchanged: latest `submittedAt` wins (default 5) |
| `ReportSubmissionService.submit` | sets `originRaw` to `sent` on every report it writes, so a sent report always overrides a stale origin |

## Commands you will need

| Purpose | Command | Expected on success |
| --- | --- | --- |
| One suite | `Scripts/test-quick.sh HugoTests/<SuiteName>` | suite passes (not the commit gate) |
| Gate | `Scripts/verify.sh` | exit 0 |
| Verbose gate | `Scripts/verify.sh --verbose` | full output when debugging |

## Scope

**In scope**:
- `Hugo.xcodeproj/project.pbxproj`, only the widget membership list (exception set `E0F594D230B99EA900027235`, "Exceptions for \"Hugo\" folder in \"HugoWidgetExtension\" target"). The reviewer already added the four V15 model files there (2026-12-11, uncommitted, commit it with your Step 1 code). If a file you create is used by any file in that list, add it there too, in sorted position. Change nothing else in the project file.
- `Hugo/Persistence/AppSchema.swift`, `HugoMigrationPlan.swift`, `ReportOrigin.swift` (create), `SubmittedReport+Submission.swift`
- `Hugo/Persistence/SchemaVersions/V15/` (create: `EntryV15.swift`, `TrackerV15.swift`, `PlanV15.swift`, `SubmittedReportV15.swift`)
- `Hugo/Features/EarlierMonths/` (create, files listed above)
- `Hugo/Features/Reports/Domain/ServiceMonth.swift`, `Hugo/Features/Reports/Services/ReportSubmissionService.swift`
- `Hugo/Features/ServiceYear/Screens/MonthDetailView.swift`, `Views/ServiceYearMonthRow.swift`, `Views/MonthReportDragSource.swift`
- `Hugo/Features/Categories/Screens/AddCategoryView.swift` (only an `init(initialKind:)`)
- `Hugo/Features/Onboarding/Domain/OnboardingStep.swift`, `State/OnboardingFlow.swift`, `Screens/OnboardingView.swift`, `Screens/OnboardingEarlierMonthsPage.swift` (create), `Views/OnboardingTopBar.swift`
- `Hugo/Resources/Localizable.xcstrings`, `CONTEXT.md`, `CODEMAP.md`, `plans/README.md`
- Tests: `HugoTests/Persistence/SchemaMigrationTests.swift`, `SubmittedReportSelectionTests.swift`, `SubmittedReportSubmissionTests.swift`, `HugoTests/Features/EarlierMonths/{Domain,Services,State}/` (create), `HugoTests/Features/Reports/Domain/` (ServiceMonth tests), `HugoTests/Features/Onboarding/**`

**Out of scope** (do not touch):
- `SchemaV14` and every older schema folder.
- Any in-app entry point with a year picker (a later plan), Settings screens, the Service Year tab layout.
- `SyncDeduplicator.swift` and `SubmittedReportSelection.swift` logic (tests only).
- Bible studies input, school credit input, carried-in entries for hand-entered reports.
- Writing `SubmittedReport.categories`.

## Steps

### Step 1: Schema V15 with `originRaw`, migration stage, migration test

1. Create `Hugo/Persistence/SchemaVersions/V15/`. Copy `EntryV14.swift`, `TrackerV14.swift`, `PlanV14.swift`, `SubmittedReportV14.swift` to `EntryV15.swift` etc. Change only the file header comments, `extension SchemaV14` to `extension SchemaV15` and any reference spelled `SchemaV14`. Do not copy `SchoolCreditV14.swift`.
2. In `SubmittedReportV15.swift` add, directly under `schoolCreditHours`:
   ```swift
   /// How the report was made: `ReportOrigin.rawValue`. Nil on reports saved before
   /// schema V15 and read as sent. A string, so a value added by a later build syncs to
   /// this one without breaking it.
   var originRaw: String?
   ```
   Do not add it to `init`; it defaults to nil (optional, no default needed for CloudKit). Also add `schoolCreditHours` is untouched.
3. In `AppSchema.swift` add after `SchemaV14`:
   ```swift
   /// Adds the optional `SubmittedReport.originRaw`. `SubmittedReport` changes, so `Entry`,
   /// `Tracker` and `Plan` get V15 classes too, as in V14. `SchoolCredit` is unchanged.
   enum SchemaV15: VersionedSchema {
       static let versionIdentifier = Schema.Version(12, 0, 0)

       typealias Report = SchemaV13.Report
       typealias SchoolCredit = SchemaV14.SchoolCredit

       static var models: [any PersistentModel.Type] {
           [Entry.self, Tracker.self, Report.self, SubmittedReport.self, Plan.self, SchoolCredit.self]
       }
   }
   ```
   and change `typealias CurrentSchema = SchemaV14` to `SchemaV15`.
4. In `HugoMigrationPlan.swift` append `SchemaV15.self` to `schemas`, `migrateV14toV15` to `stages`, and
   ```swift
   /// Adds the optional `SubmittedReport.originRaw`. Existing reports keep nil, which reads
   /// as sent.
   static let migrateV14toV15: MigrationStage = .lightweight(
       fromVersion: SchemaV14.self,
       toVersion: SchemaV15.self
   )
   ```
5. In `SchemaMigrationTests.swift` copy `migratingV13StoreKeepsReportsAndStartsWithoutSchoolCredits` and its `makeV13Store` helper as `migratingV14StoreKeepsReportsAndReadsThemAsSent` and `makeV14Store` (schema `SchemaV14`). The test makes a V14 report with one reporting line and `schoolCreditHours = 2`, a V14 school credit, a tracker and an entry; opens with `makeCurrentStore(at:)`; expects the report, the line, `schoolCreditHours == 2`, the credit, the entry and tracker survive, `originRaw == nil`, and `try #require(report).origin == .sent` is added in Step 2. Add a second test `currentStoreRoundTripsHandEnteredOrigin`: insert a `SubmittedReport(year: 2026, month: 9)` with `originRaw = "handEntered"`, save, reopen with `makeCurrentStore`, expect `originRaw == "handEntered"`.

**Verify**: `Scripts/test-quick.sh HugoTests/SchemaMigrationTests` passes. If `makeCurrentStore` or the suite name differs, read the file for the real names.

### Step 2: `ReportOrigin`, report extension, sent origin on submit

1. Create `Hugo/Persistence/ReportOrigin.swift` exactly as in "Design".
2. In `SubmittedReport+Submission.swift` add `origin` and `isHandEntered` as in "Design", and extend the file doc comment with one sentence: a hand-entered report has real dates, so it counts as submitted.
3. In `ReportSubmissionService.submit`, set `report.originRaw = ReportOrigin.sent.rawValue` next to `report.schoolCreditHours = schoolCreditHours`.
4. Tests: in `SubmittedReportSubmissionTests.swift` add: submitting writes `origin == .sent`; submitting over a report whose `originRaw == "handEntered"` makes it `.sent`. In a new test (any Persistence suite) check `origin` reads `.sent` for nil, `.sent` for `"somethingNew"`, `.handEntered` for `"handEntered"`. In `SubmittedReportSelectionTests.swift` add: with a sent report at `sent` and a hand-entered report at `sent + 1 day`, `canonical` returns the hand-entered one; swap the dates and it returns the sent one; a hand-entered report beats a placeholder. In `SyncDeduplicatorTests.swift` add: `mergeDuplicateMonthlyReports` keeps the later of a sent and a hand-entered report for one month and deletes the other (copy the setup of an existing duplicate-report test there).

**Verify**: `Scripts/test-quick.sh HugoTests/SubmittedReportSelectionTests`, `.../SubmittedReportSubmissionTests`, `.../SyncDeduplicatorTests` pass.

### Step 3: `ServiceMonth` rules for hand-entered reports

In `ServiceMonth.swift`:
1. Add `var isHandEntered: Bool { submittedReport?.isHandEntered ?? false }`.
2. `contribution`: in the submitted branch, compute `credit` as `isHandEntered ? TimeInterval(schoolCreditHours) * 3_600 : TimeInterval(submission.schoolCreditHours ?? 0) * 3_600`. Nothing else changes (lines are summed as today; `totalBibleStudies` is 0).
3. `unreportedChange(report:...)`: right after `guard let report, report.isSubmitted else { return nil }` add `if report.isHandEntered { return nil }` with a comment: a hand-entered report has no entries to compare with, so it is never out of date.
4. `adjustments`: add `!isHandEntered` to the guard.
5. `isUnreported(_:)`: return false when `isHandEntered`.
6. Add `var canSubmitFromEntries: Bool { !isHandEntered }` with a doc comment: a hand-entered month is never built from entries, because that would replace the typed hours with the month's entries.
7. Update the `unreportedChange` doc comment to mention hand-entered reports.

Tests (new `HugoTests/Features/Reports/Domain/ServiceMonthHandEnteredTests.swift`, Swift Testing, fixed `now` and a UTC Gregorian `calendar`; copy the helper style of `OnboardingFlowTests`): a hand-entered September report (Field Service 40 h, one Credit line "Bible school" 10 h) with no entries gives `isSubmitted`, `isHandEntered`, `unreportedChange == nil`, `adjustments == nil`, `contribution.total == 50 * 3600`, `main == 40 * 3600`, `separate == 10 * 3600`, `canSubmitFromEntries == false`; the same report with an entry created after its `entriesClosedAt` still has `unreportedChange == nil`; a school credit of 5 h in that month adds 5 h to `contribution.total`; a sent report in the same shape keeps today's behaviour (`.newEntries` for a later entry). Build reports through `SubmittedReport(...)` and set `originRaw`, `submittedAt`, `entriesClosedAt`, `reportingLines` directly. Also test the year: `TheocraticYearReportBuilder.report` with two hand-entered months and no entries has `totalSeconds` equal to their sum.

**Verify**: `Scripts/test-quick.sh HugoTests/ServiceMonthHandEnteredTests` passes, and `Scripts/test-quick.sh HugoTests/ServiceMonthTests` (or whichever existing ServiceMonth suite exists; find it with `grep -rln "ServiceMonth.make" HugoTests`) still passes.

### Step 4: EarlierMonths domain, service, model (no UI yet), with tests

Create the Domain, Services and State files described in "Design". Rules to follow: Domain types are `nonisolated` and `Sendable`; the service and the model are `@MainActor`; the model is `@Observable`; no `DispatchQueue`; no unstructured `Task`; `now` and `calendar` are injected.

Tests, mirroring the folders (`HugoTests/Features/EarlierMonths/Domain/EarlierMonthsPlanTests.swift`, `.../Services/EarlierMonthsServiceTests.swift`, `.../State/EarlierMonthsFormModelTests.swift`), all with `now = 2026-12-11 12:00` in a UTC Gregorian calendar, so the current year is `2026/2027` and the listed months are September, October and November 2026:
- `EarlierMonthsPlan.months`: current year lists Sep, Oct, Nov only; with `now` in September it lists none; a past year (`2025/2026`) lists all twelve; a future year lists none; months with entries or a sent report are still listed.
- `EarlierMonthsPlan.lock`: nil for a month with nothing; `.hasEntries` for a month with entries; `.sent` for a month with a sent report; `.sent` for a month with both; nil for a hand-entered month without entries; `.hasEntries` for a hand-entered month that has entries.
- `EarlierMonthsPlan.lines`: Field Service first, Credit lines after, an orphan line id from `handEntered` is appended.
- Service with `InMemoryModelContainer.make()`: `save` creates a report with `origin == .handEntered`, `isSubmitted`, `submittedAt == now`, `firstSubmittedAt == now`, `entriesClosedAt == now`, lines with `durationInSeconds == hours * 3600` and `roundingRaw == ""`, `submittedHours` equal to the sum, `schoolCreditHours == nil`, `totalBibleStudies == 0`, no `generatedEntries`; a month with all zeros creates nothing; saving again with changed hours updates the same row (still one report per month) and keeps `firstSubmittedAt`; saving again with identical hours leaves `submittedAt` unchanged; saving all zeros deletes an existing hand-entered report; an existing sent report is never changed; a month that has an entry is never written, even when `months` and `hours` include it; an existing placeholder row for the month is reused (no second row); a month not in `months` is never written even if `hours` has values for it; `load` reports `monthsWithEntries`, `sentMonths`, `handEntered` and `creditLines` correctly for a store with an entry, a sent report, a hand-entered report and a Credit tracker.
- Model: `setHours` clamps to `maximumHours`, removes on nil or 0 or negative; the first `load` prefills from hand-entered reports; a second `load` keeps typed hours; `save` writes through the service and never passes a locked month; `lock(for:)` is `.hasEntries` for a past month with entries; `setHours` on a locked month changes nothing.

**Verify**: `Scripts/test-quick.sh HugoTests/EarlierMonthsPlanTests`, `.../EarlierMonthsServiceTests`, `.../EarlierMonthsFormModelTests` pass.

### Step 5: Views, the screen, `AddCategoryView(initialKind:)`, and the month detail changes

1. `AddCategoryView`: add
   ```swift
   init(initialKind: TrackerType = .main) {
       _type = State(initialValue: initialKind)
   }
   ```
   Keep the property declaration `@State private var type: TrackerType = .main` as is. Existing callers `AddCategoryView()` keep working.
2. Create `EarlierMonthsEditor`, `EarlierMonthsMonthCard` and `EarlierMonthsView` as described in "Design". SwiftUI rules to follow: no `AnyView`; `ForEach` over `months` and `lines` uses their stable `Identifiable` ids (never indices); text that is a `Text` or `Button` title uses `LocalizedStringKey` literals so Xcode extracts them; use `.leading`/`.trailing`; no `ObservableObject`; the model is `@State` in the screen and passed as a plain `let` (it is `@Observable`) to the views; `.motion(...)` is only for state changes that should animate (skip animation here). Every row's minimum touch height is `HugoLayout.Size.minimumHitTarget`. At accessibility sizes (`dynamicTypeSize.isAccessibilitySize`) use the vertical row layout; `ViewThatFits` covers the rest. Previews: `#Preview { EarlierMonthsView(year: ...).modelContainer(.preview) }`.
3. `MonthDetailView`:
   - `reportStatus`: before the existing `if let submittedAt` branch, add `if month.isHandEntered, let enteredAt = month.submittedReport?.submittedDate` with `statusLine(Text("report.status.enteredByHand.\(enteredAt.formatted(date: .abbreviated, time: .omitted))"), systemImage: "square.and.pencil", iconStyle: .hugoAccent, textStyle: .secondary)`.
   - `submitButton`: when `month.isHandEntered`, show a `Button` titled `Text("earlierMonths.edit.button")` with icon `square.and.pencil`, `.buttonStyle(.glass)`, `.controlSize(.large)`, same label layout as the submit button, which sets a new `@State private var isEditingHours = false` to true. Add `.sheet(isPresented: $isEditingHours) { EarlierMonthsView(year: TheocraticYear.containing(month.id.date())) }`. Use `month.id.date()` with the default calendar like the existing `AddEntryView(seededDate:)` call.
   - The submit sheet is only opened from `submitButton`, so nothing else changes there. In `summarySection`'s `footer`, when `month.isHandEntered` show `Text("monthDetail.enteredByHand.note")` instead of `adjustmentsFooter` content.
4. `ServiceYearMonthRow`: in `submissionStatus(_:)` use `Text("report.status.enteredByHand.\(date)")` with symbol `square.and.pencil` when `month.isHandEntered`; in `quickActions` wrap the submit `Button` in `if month.canSubmitFromEntries`.
5. `MonthReportDragSource`: in `text`, add `!month.isHandEntered` to the guard.
6. UI tests are not available; add a `ServiceMonth`-level test only (done in Step 3).

**Verify**: `Scripts/verify.sh` exits 0 (builds everything; strings are added in Step 7, missing keys do not fail the build but add them before finishing).

### Step 6: Onboarding step

1. `OnboardingStep`: give explicit raw values and a new case, keeping the persisted `changedSteps` ints valid:
   ```swift
   case welcome = 0
   case publisherStatus = 1
   case overseer = 2
   case earlierMonths = 3
   ```
   Replace `setupNumber`, `setupCount`, `next` and `previous` with sequence-based versions, because the order is not the raw order and the step is conditional:
   ```swift
   /// The pages in order. The earlier months page is only there when the current month is
   /// not the first month of the theocratic year (September): there are no earlier months then.
   static func sequence(now: Date, calendar: Calendar) -> [OnboardingStep] {
       let hasEarlierMonths = now.yearMonth(using: calendar).month != 9
       return hasEarlierMonths
           ? [.welcome, .publisherStatus, .earlierMonths, .overseer]
           : [.welcome, .publisherStatus, .overseer]
   }
   ```
   The step sits right after the publisher status step. Add `func setupNumber(in sequence: [OnboardingStep]) -> Int?` (index in the sequence, nil for `.welcome`), `static func setupCount(in sequence: [OnboardingStep]) -> Int` (`sequence.count - 1`), `func next(in:) -> OnboardingStep?`, `func previous(in:) -> OnboardingStep?`. `heroSymbol` for `.earlierMonths` is `"calendar.badge.clock"` (the test that every hero symbol exists will check it; if the name does not exist on the SDK use `"calendar"`). `showsCloudNote` is unchanged and `.earlierMonths` never marks a changed step.
2. `OnboardingFlow`: add `let steps: [OnboardingStep]` set in `init` from `OnboardingStep.sequence(now: now, calendar: calendar)`; `step` starts as `steps[0]`. Replace uses of `step.next`/`step.previous` with `step.next(in: steps)`/`previous(in:)`. Add `var stepNumber: Int? { step.setupNumber(in: steps) }` and `var stepCount: Int { OnboardingStep.setupCount(in: steps) }`. `canContinue`: `.earlierMonths` returns `!isFinishing` like `.welcome` and `.overseer` (always enabled). `showsCloudNote(for:)`: `.earlierMonths` has no value, so `hasValue = false`.
3. `OnboardingTopBar`: replace the `step: OnboardingStep` parameter with `stepNumber: Int?` and `stepCount: Int`; pass them to `OnboardingProgressBar(current:total:)`. Update its previews.
4. `OnboardingView`: loop `flow.steps` instead of `OnboardingStep.allCases`; `index = flow.steps.firstIndex(of: step) ?? 0` and `current = flow.steps.firstIndex(of: flow.step) ?? 0`. Pass `flow.stepNumber` and `flow.stepCount` to the top bar. Add `@State private var earlierMonths = EarlierMonthsFormModel()`, `@Environment(\.modelContext) private var modelContext` and `@State private var saveError: String?`. The bottom bar action becomes:
   ```swift
   if flow.step == .earlierMonths {
       do { try earlierMonths.save(using: EarlierMonthsService(context: modelContext)) }
       catch { saveError = error.localizedDescription; return }
   }
   flow.advance()
   ```
   (Extract it into a private method `advance()` on the view.) Add `.errorAlert(message: $saveError)`. In `page(for:)` add `case .earlierMonths: OnboardingEarlierMonthsPage(model: earlierMonths, isCurrent: isCurrent)`. Going back from the earlier months page does not save; typed hours stay in the model, so coming back later shows them. Because the model is created once per `OnboardingView`, an app restart in the middle of onboarding loses unsaved typed hours; that is accepted.
5. `OnboardingEarlierMonthsPage` (Screens): content only, like `OnboardingOverseerPage`. `OnboardingPageLayout(heroSymbol: OnboardingStep.earlierMonths.heroSymbol, isCurrent:, title: "onboarding.earlierMonths.title", explanation: "onboarding.earlierMonths.explanation") { EarlierMonthsEditor(model:..., isEditing:..., onAddCreditCategory: { isAddingCategory = true }) }`, plus `.sheet(isPresented: $isAddingCategory, onDismiss: reload) { AddCategoryView(initialKind: .separate) }`, `.task { load }` (load once when the page first becomes current: `.task(id: isCurrent)` and `guard isCurrent, !model.hasLoaded`), `@FocusState` and the keyboard Done toolbar item, and `.scrollDismissesKeyboard(.interactively)` on the layout. The page uses `@Environment(\.modelContext)` to build `EarlierMonthsService`. Errors from load go to a local `@State errorMessage` with `.errorAlert`. Locked months show as greyed cards, as on the screen. When `model.months` is empty after loading (it cannot be in practice, because the step is left out in September), show the same `ContentUnavailableView` as the screen; Continue stays enabled.
6. Previews need `.modelContainer(.preview)`.

Tests: update `OnboardingStepTests` (old `setupNumber`/`setupCount`/`next`/`previous` assertions become sequence-based) and add: `sequence` contains `.earlierMonths` between `.publisherStatus` and `.overseer` for 2026-12-11 and for 2026-10-01, and not for 2026-09-15; numbering is `[nil, 1, 2, 3]` with the step and `[nil, 1, 2]` without; `setupCount` is 3 and 2; every `OnboardingStep.allCases` raw value is unique and `welcome...overseer` keep raw values 0 to 2. Update `OnboardingFlowTests`: with `now` in December the flow goes welcome, status, earlier months, overseer and `stepCount == 3`; with `now` in September it skips the step and `stepCount == 2`; `canContinue` is true on `.earlierMonths` even with nothing typed; `back()` from overseer returns to the earlier months page; `changedSteps` is never touched by the earlier months page.

**Verify**: `Scripts/test-quick.sh HugoTests/OnboardingStepTests` and `.../OnboardingFlowTests` pass; `Scripts/verify.sh` exits 0.

### Step 7: Strings (English and Danish), CONTEXT.md, CODEMAP.md

Add each key to `Hugo/Resources/Localizable.xcstrings` in the same shape as `onboarding.publisherStatus.title` (a `comment`, then `da` and `en` `stringUnit`s with `"state": "translated"`; keys sorted alphabetically, as Xcode keeps them). Reuse existing keys where they exist: the Field Service line label (find how `ReportingLineCard` titles the `.main` line and reuse that key, do not add a new one), `common.done`, and the existing cancel key.

| Key | English | Danish |
| --- | --- | --- |
| `earlierMonths.title` | Earlier months | Tidligere måneder |
| `earlierMonths.hours.placeholder` | 0 | 0 |
| `earlierMonths.row.a11y.label.%@.%@` (month, line) | %1$@, %2$@, hours | %1$@, %2$@, timer |
| `earlierMonths.addCredit.button` | Add a Credit category | Tilføj en kreditkategori |
| `earlierMonths.locked.entries` | You've already added entries for this month, so its time comes from them. | Du har allerede tilføjet registreringer for denne måned, så dens tid kommer fra dem. |
| `earlierMonths.locked.sent` | You've already sent a report for this month. | Du har allerede sendt en rapport for denne måned. |
| `earlierMonths.footer.help` | Enter whole hours, as you reported them. Months left at 0 are not saved. | Skriv hele timer, som du rapporterede dem. Måneder, der står på 0, bliver ikke gemt. |
| `earlierMonths.save.button` | Save | Gem |
| `earlierMonths.edit.button` | Edit hours | Redigér timer |
| `earlierMonths.empty.title` | No earlier months to fill in | Ingen tidligere måneder at udfylde |
| `earlierMonths.empty.description` | This service year has no earlier months yet. | Dette tjenesteår har endnu ingen tidligere måneder. |
| `onboarding.earlierMonths.title` | Earlier months this year | Tidligere måneder i år |
| `onboarding.earlierMonths.explanation` | Did you start in the middle of the service year? Enter the whole hours you already reported for each month. You can skip this. | Startede du midt i tjenesteåret? Skriv de hele timer, du allerede har rapporteret for hver måned. Du kan springe det over. |
| `report.status.enteredByHand.%@` | Entered by hand on %@ | Indtastet manuelt den %@ |
| `monthDetail.enteredByHand.note` | These hours were typed in, not built from entries. Time logged in this month is not added to them. | Disse timer er indtastet og ikke bygget ud fra registreringer. Tid, du registrerer i denne måned, bliver ikke lagt til. |

In the `earlierMonths.row.a11y.label` key use the argument-position syntax the catalog already uses for two arguments (`%1$@`, `%2$@`). The key name must match the literal used in code exactly; for interpolated `Text("report.status.enteredByHand.\(date)")` the catalog key is `report.status.enteredByHand.%@`.

`CONTEXT.md`: add the "Hand-entered report" term from "Design". `CODEMAP.md`: change the schema line to `SchemaV15`, folder `Hugo/Persistence/SchemaVersions/V15/` (`EntryV15`, `TrackerV15`, `SubmittedReportV15`, `PlanV15`; `SchoolCredit` is still `SchemaV14.SchoolCredit` reached through the typealias), and the stage example to `migrateV14toV15`; add `ReportOrigin` to the "Other" persistence line; add a `## Features/EarlierMonths` section in alphabetical position (after Categories... keep the existing ordering rule: alphabetical, so after `Features/Categories` and before `Features/Entries`) listing `EarlierMonthsView` (Screens), `EarlierMonthsEditor`, `EarlierMonthsMonthCard` (Views), `EarlierMonthsFormModel` (State), `EarlierMonthsPlan`, `EarlierMonthsSource`, `EarlierMonthsLine`, `EarlierMonthLock` (Domain), `EarlierMonthsService` (Services), the term `Hand-entered report`, and tests `HugoTests/Features/EarlierMonths/`; in `Features/Onboarding` add `OnboardingEarlierMonthsPage` and say the earlier months page is only in the sequence when the current month is not September; in `Features/Reports` terms add `Hand-entered report`; add a row to "Where to look for": `Change how a hand-entered month is shown or counted | Hugo/Features/Reports/Domain/ServiceMonth.swift, Hugo/Features/EarlierMonths/`.

**Verify**: `python3 -I -c "import json;json.load(open('Hugo/Resources/Localizable.xcstrings'))"` exits 0; `grep -c "earlierMonths\." Hugo/Resources/Localizable.xcstrings` is at least 10.

### Step 8: Final gate

Run `Scripts/verify.sh` (exit 0). Update this plan's row in `plans/README.md` to `DONE, owner checks pending` with the commit ids. Do not push.

## Test plan

Covered in Steps 1 to 6: migration (V14 to V15 keeps data, origin round trip), `ReportOrigin` reading, selection and deduplicator behaviour for mixed sent and hand-entered months, `ServiceMonth` rules (no unreported change, contribution, school credit, year total), `EarlierMonthsPlan` (month listing for current, past, future year and for September), service save semantics (create, update, no-churn, delete on zeros, never overwrite a sent report, reuse a placeholder), model clamping and prefill, onboarding sequence, numbering and flow. Model new suites on `HugoTests/Persistence/SubmittedReportSubmissionTests.swift` (service tests with `InMemoryModelContainer.make()`) and `HugoTests/Features/Onboarding/State/OnboardingFlowTests.swift` (fixed `now` and `calendar`).

## Done criteria

- [ ] `Scripts/verify.sh` exits 0
- [ ] `SchemaV14` folder untouched: `git diff --stat b922729..HEAD -- Hugo/Persistence/SchemaVersions/V14` prints nothing
- [ ] `grep -rn "SchemaV15" Hugo/Persistence/AppSchema.swift Hugo/Persistence/HugoMigrationPlan.swift` shows the schema, the `schemas` entry and `migrateV14toV15`
- [ ] `grep -rn "isHandEntered" Hugo --include=*.swift` shows uses in `ServiceMonth`, `MonthDetailView`, `ServiceYearMonthRow` and `MonthReportDragSource`
- [ ] `grep -n "Hand-entered report" CONTEXT.md CODEMAP.md` matches in both
- [ ] No file outside the in-scope list is modified (`git status`)
- [ ] `plans/README.md` row updated

## STOP conditions

Stop and report (do not improvise) if:
- Code at the "Current state" locations does not match the excerpts.
- `SchemaMigrationTests` fails for the new V14 to V15 test after two fix attempts, or SwiftData reports a model-hash or relationship error when opening a V14 store (a copied model changed by accident).
- Making the Field Service line label reuse an existing key is impossible (no key found) or any step seems to need editing `SubmittedReportSelection`, `SyncDeduplicator` or `SchemaV14`.
- `TextField(_:value:format:)` with a `Binding<Int?>` does not compile on the project's SDK; report instead of switching to a string-based workaround.
- A step needs a new top-level folder or a catch-all folder.

## Maintenance notes

- A later in-app entry point only needs `EarlierMonthsView(year:)` and a year picker; the screen already handles a past year (all twelve months) and an empty list.
- Known edge: sending month M (not hand-entered) with a transfer creates a carried-in entry in month M+1. If M+1 is hand-entered, that entry is ignored by the year total (a hand-entered report counts alone). `SubmitReportFormModel.changesSubmittedNextMonth` already warns for a submitted next month; extending that warning is deferred.
- Known edge: entries logged later in a hand-entered month are not counted; the month page says so. If the owner wants them added, `ServiceMonth.contribution` is the single place to change.
- Old builds that do not know `originRaw` still show a hand-entered report as sent; if such a build re-submits the month, the next new build's `ReportSubmissionService` resets the origin to sent only when it re-submits, so mixed-version households should update both devices.
- A reviewer should scrutinize: the V15 copy files are byte-identical to V14 apart from the schema name and the one new property; `EarlierMonthsService.save` never touches a sent report; the onboarding step sequence and progress numbering at September versus other months.
- Owner checks (on Hugo Dev on the iPhone; never install from Xcode over the TestFlight Hugo): (1) English and Danish; (2) largest text size (rows stack, nothing clips, the keyboard Done button works); (3) VoiceOver reads month, line and hours for every field; (4) a mid-year device date (for example set the date to 2026-12-11) and a September date (the step must not appear; the progress bar then shows 2 segments, not 3); (5) add a Credit category from the page and see its row appear in every month without losing typed hours; (6) finish onboarding, then open Service Year: hand-entered months show "Entered by hand", the year total and goal bar include them, the month page offers Edit hours and no submit button, and clearing a month's hours removes its report; (7) a second device signed in to the same iCloud account receives the hand-entered reports and shows the same totals; (8a) a month with entries and a month with a sent report show as greyed cards with the right explanation, and their fields can't be typed in; (8b) a sent month's page shows its usual buttons and no Edit hours; (8) **deploy the CloudKit schema to Production before any TestFlight build ships this** (new field `originRaw` on `SubmittedReport`).

## Revision 1 (2026-12-11)

> **Drift check for this revision**: `git diff --stat 4fb1446..HEAD -- Hugo/Features/EarlierMonths Hugo/Features/Onboarding HugoTests/Features/EarlierMonths HugoTests/Features/Onboarding Hugo/Resources/Localizable.xcstrings`
> Expected: no output (only this plan file changed). Otherwise compare with the code; on a mismatch, STOP.

Owner feedback after trying the build on the iPhone. The stored data, schema V15, `EarlierMonthsService`, `EarlierMonthsFormModel`, `EarlierMonthsPlan`, the lock rules, `ServiceMonth` and the month detail changes all stay as they are. Only the screens and the onboarding wiring change.

### Owner decisions (2026-12-11)

1. **No separate onboarding page.** Filling in earlier months is an option on the publisher status page, offered only for a status with a yearly goal (and not in September, when there are no earlier months). A card there has a button that opens `EarlierMonthsView` as a sheet. The sheet saves on its own Save button.
2. **The editor is a native `Form`**, grouped by month: one `Section` per month (header: the month name), and inside it one row per category line (Field Service first, then the Credit categories). The custom cards go away.

### R1. The sheet becomes a native `Form`

Rewrite `Screens/EarlierMonthsView.swift` (keep `init(year:)`, the toolbar with Cancel and Save, the keyboard Done item, `.task { load() }`, `.errorAlert`, the add-category sheet, and the empty state):

```swift
Form {
    ForEach(model.months, id: \.self) { month in
        let lock = model.lock(for: month)
        Section {
            ForEach(model.lines) { line in
                EarlierMonthsLineRow(model: model, month: month, line: line, isLocked: lock != nil, isEditing: $isEditing)
            }
        } header: {
            Text(month.monthYearString(locale: locale))
        } footer: {
            if let lock {
                Label { Text(lock.explanation) } icon: { Image(systemName: "lock.fill") }
            }
        }
    }
    Section {
        Button("earlierMonths.addCredit.button", systemImage: "plus") { isAddingCategory = true }
    } footer: {
        Text("earlierMonths.footer.help")
    }
}
.scrollDismissesKeyboard(.interactively)
```

- Use the default `Form` style (inset grouped). No custom backgrounds, paddings, corner radii or spacing anywhere in the sheet.
- Read `@Environment(\.locale)` for the month header.
- `.presentationDetents([.large])` where it is presented is not needed; the default sheet is fine.

Rewrite `Views/EarlierMonthsLineRow.swift` as a plain row:

```swift
LabeledContent {
    if isLocked {
        Text(verbatim: "—").foregroundStyle(.secondary)
    } else {
        HStack(spacing: HugoLayout.Spacing.tight) {
            TextField("earlierMonths.hours.placeholder", value: binding, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(maxWidth: fieldWidth)   // @ScaledMetric(relativeTo: .body) var fieldWidth: CGFloat = 72
                .focused(isEditing)
            Text("earlierMonths.hours.unit").foregroundStyle(.secondary)
        }
    }
} label: {
    Label { lineTitle } icon: { Image(systemName: line.iconName) }
}
.disabled(isLocked)
.foregroundStyle(isLocked ? .secondary : .primary)
```

- `lineTitle`: `Text("monthlyReport.detail.largeTotal.main.label")` for the Field Service line (`line.id.isEmpty`), else `Text(verbatim: line.name)`.
- Keep the field's `accessibilityLabel` ("September 2026, Field Service, hours") on the `TextField`. For a locked row add `.accessibilityValue(Text(lock explanation is in the footer; use "earlierMonths.locked.a11y"))`, see strings.
- Remove the `ViewThatFits`, the stacked layout and the `dynamicTypeSize` branch: `LabeledContent` in a `Form` already stacks at accessibility sizes.
- Inputs: `model`, `month`, `line`, `isLocked: Bool`, `isEditing: FocusState<Bool>.Binding`.

Delete `Views/EarlierMonthsEditor.swift` and `Views/EarlierMonthsMonthCard.swift`.

### R2. Remove the onboarding page

- `OnboardingStep`: remove `case earlierMonths = 3` and its hero symbol. `sequence(now:calendar:)` becomes `static let sequence: [OnboardingStep] = [.welcome, .publisherStatus, .overseer]`; keep `setupNumber(in:)`, `setupCount(in:)`, `next(in:)`, `previous(in:)` (they still work for a fixed sequence). Keep the explicit raw values 0, 1, 2. Update the doc comments (no more conditional page).
- `OnboardingFlow`: `steps = OnboardingStep.sequence`; remove `.earlierMonths` from `canContinue` and `showsCloudNote(for:)`.
- `OnboardingView`: remove `earlierMonths`, `saveError`, `modelContext`, the `.errorAlert`, the `advance()` special case (the bottom bar calls `flow.advance()` again), the `.earlierMonths` page case and the `SwiftData` import if nothing else needs it.
- Delete `Screens/OnboardingEarlierMonthsPage.swift`.
- Tests: `OnboardingStepTests` and `OnboardingFlowTests` drop the September/December sequence cases and the earlier-months cases; the sequence is always welcome, status, overseer with `setupCount == 2`; finishing takes three advances again. Keep the raw-values test for 0, 1, 2.

### R3. The card on the status page

`OnboardingFlow` gets (with the injected `now` and `calendar`):

```swift
/// The theocratic year the earlier months card fills in: the current one.
var earlierMonthsYear: TheocraticYear { TheocraticYear.containing(now, calendar: calendar) }

/// Whether the status page offers to fill in earlier months: the chosen status has a yearly
/// goal, and today is past the first month (September) of the theocratic year.
var offersEarlierMonths: Bool {
    guard PublisherStatus.status(for: publisherStatus)?.yearlyGoalRule != nil else { return false }
    return now.yearMonth(using: calendar) != earlierMonthsYear.months[0]
}
```

New `Hugo/Features/EarlierMonths/Domain/EarlierMonthsSummary.swift`:

```swift
/// How much a theocratic year already holds in hand-entered reports, for the card that opens the editor.
nonisolated struct EarlierMonthsSummary: Equatable, Sendable {
    let months: Int
    let hours: Int
    init(source: EarlierMonthsSource) {
        months = source.handEntered.values.filter { $0.values.contains { $0 > 0 } }.count
        hours = source.handEntered.values.reduce(0) { $0 + $1.values.reduce(0, +) }
    }
    var isEmpty: Bool { months == 0 }
}
```

New `Hugo/Features/Onboarding/Views/OnboardingEarlierMonthsCard.swift`: inputs `summary: EarlierMonthsSummary?`, `action: () -> Void`. Same card look as the overseer card on `OnboardingOverseerPage` (padding `HugoLayout.Spacing.card`, `Color(.secondarySystemGroupedBackground)`, `.clipShape(.rect(cornerRadius: HugoLayout.CornerRadius.card))`, full width, leading aligned):

- A `Label` with `calendar.badge.clock` (accent color icon, `.accessibilityHidden` on the icon) and the title `onboarding.earlierMonths.card.title` in `.headline`.
- Below it, when `summary` is nil or empty: `onboarding.earlierMonths.card.detail` in `.subheadline`, `.secondary`. Otherwise: `Text("onboarding.earlierMonths.card.summary.\(summary.months).\(summary.hours)")` in `.subheadline`, `.secondary`, `.monospacedDigit()`, `.contentTransition(.numericText())`.
- A full-width button, `.buttonStyle(.glass)`, `.controlSize(.large)`, titled `onboarding.earlierMonths.card.add` when empty, `onboarding.earlierMonths.card.edit` otherwise.
- `.accessibilityElement(children: .contain)`.

`OnboardingPublisherStatusPage`:

- Under the status cards, `if flow.offersEarlierMonths { OnboardingEarlierMonthsCard(summary: summary) { isShowingEarlierMonths = true }.transition(.opacity) }`. The existing `.motion(Motion.presence, value: flow.publisherStatus)` on the container animates it in and out.
- `@State private var isShowingEarlierMonths = false`, `@State private var summary: EarlierMonthsSummary?`, `@Environment(\.modelContext) private var modelContext`.
- `.sheet(isPresented: $isShowingEarlierMonths, onDismiss: loadSummary) { EarlierMonthsView(year: flow.earlierMonthsYear) }`.
- `loadSummary()`: `summary = try? EarlierMonthsSummary(source: EarlierMonthsService(context: modelContext).load(year: flow.earlierMonthsYear))`. Call it from `.task(id: isCurrent)` when `isCurrent` is true, and from the sheet's `onDismiss`.

Tests:
- `OnboardingFlowTests`: `offersEarlierMonths` is false with no status, false for auxiliary pioneer and publisher, true for regular pioneer on 2026-12-11, false for regular pioneer on 2026-09-15; `earlierMonthsYear` is `2026/2027` on 2026-12-11.
- New `HugoTests/Features/EarlierMonths/Domain/EarlierMonthsSummaryTests.swift`: empty source gives 0/0 and `isEmpty`; two hand-entered months (Field Service 50 and 40, plus Credit 5 in the first) give months 2, hours 95.

### R4. Strings

Remove: `onboarding.earlierMonths.title`, `onboarding.earlierMonths.explanation`. Keep every other `earlierMonths.*` key that is still used; delete any that no code uses after R1 and R2 (check with `grep`).

Add (with a `comment` each):

| Key | English | Danish |
|---|---|---|
| `earlierMonths.hours.unit` | h | t |
| `earlierMonths.locked.a11y` | Locked | Låst |
| `onboarding.earlierMonths.card.title` | Started partway through the year? | Startede du midt i året? |
| `onboarding.earlierMonths.card.detail` | Add the hours you already reported, so your goal progress is right. | Tilføj de timer, du allerede har rapporteret, så din fremgang mod målet passer. |
| `onboarding.earlierMonths.card.summary.%lld.%lld` | Months: %1$lld · Hours: %2$lld | Måneder: %1$lld · Timer: %2$lld |
| `onboarding.earlierMonths.card.add` | Add Earlier Months | Tilføj tidligere måneder |
| `onboarding.earlierMonths.card.edit` | Edit Earlier Months | Redigér tidligere måneder |

### R5. CODEMAP

`Features/EarlierMonths`: replace `EarlierMonthsEditor` and `EarlierMonthsMonthCard` with `EarlierMonthsLineRow`; add `EarlierMonthsSummary` (Domain); say the sheet is a native `Form` grouped by month. `Features/Onboarding`: remove `OnboardingEarlierMonthsPage` and the September rule; add `OnboardingEarlierMonthsCard` (Views) and say the status page offers it for a status with a yearly goal.

### Revision 1 verify and commit

1. `grep -rn "OnboardingEarlierMonthsPage\|EarlierMonthsEditor\|EarlierMonthsMonthCard\|case earlierMonths\|onboarding.earlierMonths.title" Hugo HugoTests CODEMAP.md` prints nothing.
2. `Scripts/test-quick.sh` for `OnboardingStepTests`, `OnboardingFlowTests`, `EarlierMonthsSummaryTests`, `EarlierMonthsFormModelTests` passes.
3. `Scripts/verify.sh` exits 0.
4. Commit on `main`: `fix(earlier-months): native form grouped by month, opened from the status page`.

Owner checks for this revision (Hugo Dev on the iPhone): the setup flow is welcome, status, overseer with two progress segments; the card appears only for Regular Pioneer (and not in September); the sheet looks like a Settings form, one section per month with Field Service and Credit rows; locked months are greyed with the lock footer; after saving, the card shows the months and hours and its button says Edit; Edit hours on a hand-entered month's page opens the same sheet; the largest text size stacks the rows.
