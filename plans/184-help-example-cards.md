# Plan 184: Add three example cards to the help articles (report message, planner day, year total)

> **Executor instructions**: Follow this plan step by step. Run every verification command and confirm the expected result before moving on. If anything in "STOP conditions" happens, stop and report. Do not improvise. When done, update this plan's row in `plans/README.md` unless a reviewer dispatched you and said they maintain the index. You cannot load skills; every rule you need is copied below.
>
> **Drift check (run first)**: `git diff --stat 86cd620..HEAD -- Hugo/Features/Help Hugo/Features/Planner/Domain Hugo/Features/Planner/Views Hugo/Features/Reports/Domain Hugo/Features/Onboarding/Views/OnboardingGreetingBubble.swift Hugo/Resources/Markdown/Help CODEMAP.md`
> Expected: no output. Any output: compare the excerpts below with the live code; on a mismatch, STOP.

## Status

- **Priority**: P2
- **Effort**: L
- **Tier**: Large. The help cards read types from three other features (Reports, Planner, ServiceYear's `TheocraticYear`) and one small component moves into `DesignSystem`. No schema, CloudKit or `TheocraticYear` logic change. Runs on the Haiku `plan-executor`, then a review of the full diff.
- **Risk**: LOW. Help-only UI plus one tiny extraction.
- **Depends on**: none (plan 180 added the existing directives; it is DONE)
- **Category**: docs
- **Planned at**: commit `86cd620`, 2026-12-11
- **Issue**: not created. The planning agent had no Linear tool. Create it in team SLN, project "Hugo – V1.0", status Backlog, labels Improvement + Reports (Help has no Feature label), estimate 5, priority Medium, then put the link here and in `plans/README.md`.

## Why this matters

Three help articles describe things the reader cannot picture: the message the overseer receives, the Planner's day bars, and how rounding changes the year total. Plan 180 showed that a small card drawn by the real app code beats a paragraph. After this plan each of those articles has such a card, built from the real `ReportComposer`, `PlanMatcher`/`PlannerDayCell` and `ReportingLineCalculator`, so the help cannot drift from the app. The "An example" prose in the year total article gets shorter.

## Owner constraints (copy of the brief)

- Native "vanilla plus": small tasteful touches, never flashy. Reuse real app views and logic.
- No new animation beyond what the credit card uses: `.contentTransition(.numericText())` on changing numbers and `.motion(Motion.value, value:)` on the result area. `.motion` already respects Reduce Motion.
- Accessible at large Dynamic Type and with VoiceOver. Danish strings for everything.
- Article text follows the `unslop` rules: no em dashes, short plain sentences.
- Not in scope: the "Your target this month" article, and replacing the Rounding article's three pills (possible follow-up).

## Current state

Read these first. Each is the pattern to copy.

- `Hugo/Features/Help/Domain/HelpExample.swift`: `nonisolated enum HelpExample: Sendable, Equatable` with cases `.rounding(rule:minutes:)` and `.creditLimit`.
- `Hugo/Features/Help/Domain/HelpDocumentParser.swift`, `exampleBlock(_:)`: a `switch directive.name` with `case "CreditLimitExample": example = .creditLimit` (no arguments; any arguments are ignored) and `case "RoundingExample":` (validated arguments, `return nil` when bad). Unknown names `return nil`.
- `Hugo/Features/Help/Views/HelpDocumentView.swift` line ~108: `case .example(_, let example): switch example { case .rounding...: HelpRoundingExampleView(...) ; case .creditLimit: HelpCreditLimitExampleView().padding(.vertical, HelpSpacing.aroundCard) }`. This switch is exhaustive, so adding enum cases breaks the build until you add the new cases. The `#Preview` at the bottom of that file holds a sample Markdown string with the existing directives.
- `Hugo/Features/Help/Views/HelpCreditLimitExampleView.swift`: the model card. It wraps everything in `HelpCallout { VStack(alignment: .leading, spacing: HugoLayout.Spacing.roomy) { ... } }`, starts with this eyebrow, uses `Stepper` rows, result rows with `.contentTransition(.numericText())`, `.motion(Motion.value, value: example)` on the result stack, `@Environment(\.locale)`, `@ScaledMetric(relativeTo: .body)`, and three previews (default, `.preferredColorScheme(.dark)`, `.dynamicTypeSize(.accessibility3)`), each `ScrollView { View().padding() }.background(Color(.systemGroupedBackground))`:

```swift
Text("help.example.credit.eyebrow")
    .font(.caption.weight(.semibold))
    .textCase(.uppercase)
    .tracking(HugoLayout.Typography.eyebrowTracking)
    .foregroundStyle(.secondary)
    .accessibilityAddTraits(.isHeader)
```

- `Hugo/Features/Help/Domain/HelpCreditLimitExample.swift` and `HelpRoundingExample.swift`: Domain value types (`nonisolated struct ...: Equatable, Sendable`). `HelpRoundingExample(rule:minutes:)` builds a `ReportingLine` and calls `ReportingLineCalculator.compute`; it exposes `submittedHours: Int`, `submittedSeconds`, `transferredSeconds: TimeInterval?`, `loggedSeconds`. You reuse it in the year card.
- Tests: `HugoTests/Features/Help/Domain/HelpCreditLimitExampleTests.swift`, `HelpRoundingExampleTests.swift`, `HelpDocumentParserTests.swift` (has a private `examples(in:)` helper and tests such as `creditLimitDirectiveBecomesAnExampleBlock`).
- `Hugo/Features/Onboarding/Views/OnboardingGreetingBubble.swift`: draws a blue message bubble (a `Text` in white with a `LinearGradient(colors: [Color.blue.mix(with: .white, by: 0.25), .blue], ...)` background in `UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 20, bottomTrailingRadius: 6, topTrailingRadius: 20)`, then `.frame(maxWidth: .infinity, alignment: .trailing)`) inside a card with a caption and footnote. Step 1 moves the bubble into `DesignSystem` so Help and Onboarding share it.
- `Hugo/Features/Reports/Domain/ReportComposer.swift`: `ReportComposer.message(month:results:schoolCredits:bibleStudies:template:firstName:lastName:locale:calendar:) -> ReportMessageContent` (use `.body`). It looks strings up with `LocalizedStringResource(_:locale:)` so the language follows `locale`. `Hugo/Features/Onboarding/Domain/OnboardingGreeting.swift` already builds a sample report this way; copy its shape.
- `Hugo/Features/Planner/Domain/PlanMatcher.swift`: `PlanMatcher.bars(plans: [PlannedItem], logged: [LoggedCategoryTime]) -> [PlannerBar]` is pure, no `ModelContext`. `PlannerBar` has `kind` (`.plan`/`.unplanned`), `categoryName`, `seconds`, `filledSeconds`, `fraction`, `remainingSeconds`, `isFull`, `id`.
- `Hugo/Features/Planner/Domain/PlannerMonth.swift`: `PlannerDay` is `struct PlannerDay: Identifiable, Equatable, Sendable { let id: CalendarDay; let logged: TimeSplit; let planned: TimeSplit; let bars: [PlannerBar]; let isToday: Bool; let isPast: Bool }`. `PlannerDay.make(...)` needs `[Entry]` (SwiftData), so do NOT use it. The memberwise initializer is internal and usable from `Hugo` and `@testable` tests. `PlannedItem` (`Domain/PlannedItem.swift`) and `LoggedCategoryTime` (in `PlanMatcher.swift`) are plain values with memberwise initializers. `PlannerDayCell` reads only `day.id.day`, `day.isToday`, `day.isPast` and `day.bars`.
- `Hugo/Features/Planner/Views/PlannerDayCell.swift`: `struct PlannerDayCell: View { let day: PlannerDay }`. It sizes itself as `.frame(maxWidth: .infinity, minHeight: minHeight)` with `@ScaledMetric minHeight = HugoLayout.Size.calendarDayMinHeight` (64), so it fills whatever width it gets. It carries a VoiceOver label, value, a hint that says tapping opens the day, and the button trait. That hint is wrong in a help card, so the card hides the cell from VoiceOver and shows text rows instead.
- `Hugo/Features/Reports/Domain/ReportingLineCalculator.swift`: `compute(_ line: ReportingLine, rule: RoundingRule?) -> ReportingLineResult` (`submittedHours`, `disposition`: `.none/.undecided/.roundedUp/.roundedDown/.transferred(seconds:)`). `ReportingLine(id:type:name:iconName:actualSeconds:carriedInSeconds:carriedInFrom:)`.
- `Hugo/Domain/RoundingRule.swift`: cases `up`, `down`, `transfer`, `CaseIterable`, `Identifiable`, `localizedName: LocalizedStringResource` (keys `rounding-rule.up/down/transfer`: "Round up" / "Round down" / "Transfer to next month"; Danish "Rund op" / "Rund ned" / "Overfør til næste måned"), `RoundingRule.defaultValue == .down`.
- `Hugo/Features/ServiceYear/Domain/TheocraticYear.swift`: `TheocraticYear.containing(_:calendar:)`, `months: [YearMonth]` (September first). `YearMonth.monthName(locale:calendar:)` returns the month name in the locale ("september" in Danish, lowercase).
- A month's year-total contribution (`ServiceMonth.contribution`, needs SwiftData): a submitted month adds `submittedHours * 3600`, a month not submitted adds its logged seconds, carried-in entries included. The year card applies that rule directly to plain values.
- `ServiceDurationFormatter.hoursString(from:locale:)` ("50 hours, 40 min") and `.accessibilityString(from:locale:)`.
- `CategoryKindFact.systemImage(for: .main | .separate)` gives the category symbols (`figure.walk`, `hammer`).
- The real app's rounding choice is a `Menu` (`ReportingLineCard.roundingRulePicker`), not a segmented control. See decision 2.

CONTEXT.md terms to use in names and comments: **Field Service category** ("Forkyndelse"), **Credit category** ("Godtgørelse"), **Reporting line**, **Rounding rule**, **Logged time**, **Carried-in entry** (the entry a Transfer creates), **Theocratic year**.

## Decisions

1. **Greeting (message card)**: use the default greeting template (`report.greeting.default`) and the existing placeholder first name (`report.greeting.placeholder-first`, "John" / "Jens"). Reason: the card must be the same for every reader and testable with fixed values. A user's own template or overseer name would make the card differ per device. The greeting paragraph above the card already explains `{first}`, `{month}` and customizing. The month is the current month, taken from `now`, like `OnboardingGreeting`.
2. **Rounding choice (year card)**: a `Picker` with `.pickerStyle(.menu)` over `RoundingRule.allCases`, not a segmented control. Reason: "Transfer to next month" / "Overfør til næste måned" does not fit a third of the width, and a segmented control breaks at large text. The menu is also what the Submit Report screen uses, so the reader sees the same control.
3. **`PlannerDay` seam**: build it with its memberwise initializer from `PlanMatcher.bars(plans:logged:)`, with `PlannedItem` and `LoggedCategoryTime` plain values. No change to `PlannerDay.make`. The real matching logic and the real `PlannerDayCell` are used. The two `TimeSplit` sums are three lines and are covered by a test.
4. **Planner cell**: the card shows the real `PlannerDayCell` at a fixed width of `@ScaledMetric(relativeTo: .body) cellWidth = 56`, hidden from VoiceOver, with two text rows next to it that say what each bar means. At accessibility Dynamic Type sizes the rows go below the cell instead of beside it.
5. **Directives take no arguments.** Any text in the parentheses is ignored, like `@CreditLimitExample`. So there is no argument validation to add; the parser tests prove the three directives parse and that unknown names still draw nothing.
6. **Bubble**: extract the blue bubble from `OnboardingGreetingBubble` into `Hugo/DesignSystem/Components/MessageBubble.swift` (no feature type, used by two features, so it passes the DesignSystem admission rule). Onboarding keeps its look.
7. **Eyebrow**: the three new cards and the credit card share a small `HelpExampleEyebrow` view so the heading style lives in one place.

## Commands you will need

| Purpose | Command | Expected on success |
|---|---|---|
| One suite | `Scripts/test-quick.sh HugoTests/HelpYearTotalExampleTests` | all pass |
| Several suites | `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests HugoTests/HelpPlannerDayExampleTests` | all pass |
| Full gate | `Scripts/verify.sh` | exits 0 |
| Catalog is valid JSON | `python3 -c "import json;json.load(open('Hugo/Resources/Localizable.xcstrings'))"` | no output |

Swift rules that apply (the executor cannot load skills):
- Swift 6, `nonisolated` on Domain value types, 4-space indentation (tabs fail the lint), no force unwraps.
- Views: `@State` for local state, no `ObservableObject`, `@Published`, `@StateObject`, `@ObservedObject`. Pure value logic stays in Domain types, never in the view body beyond formatting.
- Text with a literal key, `Text("some.key")`, looks the key up in the app catalog. For a string with arguments use `Text(LocalizedStringResource("key", defaultValue: "...\(arg)...", comment: "..."))` (pattern in `HelpCreditLimitExampleView`, key `help.example.credit.limit`). For a `String` that must follow a given locale use `String(localized: LocalizedStringResource("key", locale: locale))`; `String(localized: "key")` ignores the locale parameter.
- Use `ForEach` over identifiable values (`PlannerBar` is `Identifiable`), never `id: \.self` on indices.
- Use `@ScaledMetric(relativeTo:)` for any fixed size. Never use `DispatchQueue`.
- Tests use Swift Testing (`import Testing`, `@Test`, `#expect`, `@testable import Hugo`), one struct per suite, fixed `Calendar`, `Locale` and `Date` values (see `HugoTests/Features/Onboarding/Domain/OnboardingGreetingTests.swift`).

## Scope

**In scope**
- `Hugo/DesignSystem/Components/MessageBubble.swift` (create)
- `Hugo/Features/Onboarding/Views/OnboardingGreetingBubble.swift`
- `Hugo/Features/Help/Domain/HelpExample.swift`, `HelpDocumentParser.swift`
- `Hugo/Features/Help/Domain/HelpReportMessageExample.swift`, `HelpPlannerDayExample.swift`, `HelpYearTotalExample.swift` (create)
- `Hugo/Features/Help/Views/HelpExampleEyebrow.swift`, `HelpReportMessageExampleView.swift`, `HelpPlannerDayExampleView.swift`, `HelpYearTotalExampleView.swift` (create)
- `Hugo/Features/Help/Views/HelpDocumentView.swift`, `HelpCreditLimitExampleView.swift`
- `Hugo/Resources/Localizable.xcstrings`
- `Hugo/Resources/Markdown/Help/Base.lproj/SendingYourReport.md`, `PlanningYourMonth.md`, `YearTotal.md` and the same three in `da.lproj`
- `HugoTests/Features/Help/Domain/HelpReportMessageExampleTests.swift`, `HelpPlannerDayExampleTests.swift`, `HelpYearTotalExampleTests.swift` (create), `HelpDocumentParserTests.swift`
- `CODEMAP.md`, `plans/README.md`

**Out of scope**
- `PlannerDay.make`, `PlanMatcher`, `ReportComposer`, `ReportingLineCalculator`, `ServiceMonth` and any other code outside the list above. Do not change their behavior or signatures.
- `HelpRoundingExampleView` and the Rounding article.
- The "Your target this month" article.
- Any other article text.

## Git workflow

- Work on `main`. Commit per step or logical unit with Conventional Commits, for example `feat(help): add the report message example card`. Do not push.
- Run `git status --short` before step 1. If any file under `Hugo/Resources/Markdown/Help` or `Hugo/Features/Help` is modified or untracked, STOP and report (the owner has unfinished edits).

## Steps

### Step 1: Share the bubble and the eyebrow

1. Create `Hugo/DesignSystem/Components/MessageBubble.swift`:

```swift
import SwiftUI

/// A message the user sends, drawn as a blue bubble on the trailing side.
/// The text is white on a soft blue gradient, with the small corner at the bottom trailing edge.
struct MessageBubble: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.body)
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .padding(HugoLayout.Spacing.spacious)
            .background(
                LinearGradient(
                    colors: [Color.blue.mix(with: .white, by: 0.25), .blue],
                    startPoint: .top, endPoint: .bottom),
                in: UnevenRoundedRectangle(
                    topLeadingRadius: 20, bottomLeadingRadius: 20,
                    bottomTrailingRadius: 6, topTrailingRadius: 20)
            )
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

#Preview {
    MessageBubble(text: "Hi John!\nHere is my report for December.\n\nField Service: 45 h\nBible studies: 3")
        .padding()
        .background(Color(.systemGroupedBackground))
}
```

2. In `OnboardingGreetingBubble.swift` replace the `Text(text)...frame(maxWidth: .infinity, alignment: .trailing)` chain (everything from `Text(text)` up to and including `.frame(maxWidth: .infinity, alignment: .trailing)`) with `MessageBubble(text: text)`. Keep the `.padding(HugoLayout.Spacing.card)`, the background and clip that follow unchanged.
3. Create `Hugo/Features/Help/Views/HelpExampleEyebrow.swift`:

```swift
import SwiftUI

/// The small uppercase heading at the top of an example card.
struct HelpExampleEyebrow: View {
    let key: LocalizedStringKey

    var body: some View {
        Text(key)
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .tracking(HugoLayout.Typography.eyebrowTracking)
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }
}
```

4. In `HelpCreditLimitExampleView.swift` replace the inline eyebrow `Text("help.example.credit.eyebrow")...accessibilityAddTraits(.isHeader)` with `HelpExampleEyebrow(key: "help.example.credit.eyebrow")`.

**Verify**: `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests` → builds and passes (onboarding and credit card still compile).

### Step 2: Add the three Domain value types

Create these in `Hugo/Features/Help/Domain/`. All are `nonisolated`, `Equatable`, `Sendable`, and use only plain values.

**`HelpReportMessageExample.swift`**

```swift
import Foundation

/// The message in the report example card, built by `ReportComposer` from fixed sample
/// numbers so the lines and labels match what the overseer receives. It uses the default
/// greeting and the placeholder first name, so every reader sees the same card.
nonisolated enum HelpReportMessageExample {
    /// 45 hours 40 minutes of Field Service, so the card shows a rounded line (Round down gives 45).
    static let fieldServiceSeconds: TimeInterval = 164_400
    /// One Credit category line, a whole number of hours.
    static let creditSeconds: TimeInterval = 10_800
    static let creditName = "LDC"
    static let bibleStudies = 3

    static func body(now: Date, calendar: Calendar, locale: Locale) -> String {
        let fieldService = ReportingLine(
            id: "", type: .main, name: "", iconName: "figure.walk",
            actualSeconds: fieldServiceSeconds, carriedInSeconds: 0, carriedInFrom: [])
        let credit = ReportingLine(
            id: creditName, type: .separate, name: creditName, iconName: "hammer",
            actualSeconds: creditSeconds, carriedInSeconds: 0, carriedInFrom: [])
        return ReportComposer.message(
            month: now.yearMonth(using: calendar),
            results: [
                ReportingLineCalculator.compute(fieldService, rule: .down),
                ReportingLineCalculator.compute(credit, rule: nil),
            ],
            bibleStudies: bibleStudies,
            template: String(localized: LocalizedStringResource("report.greeting.default", locale: locale)),
            firstName: String(localized: LocalizedStringResource("report.greeting.placeholder-first", locale: locale)),
            lastName: "",
            locale: locale,
            calendar: calendar
        ).body
    }
}
```

**`HelpPlannerDayExample.swift`**

```swift
import Foundation

/// One Planner day for the help card: a 2 hour Field Service plan, some logged Field Service
/// time, and 1 hour logged in a Credit category that has no plan. The bars come from the
/// real `PlanMatcher`, so the card matches the Planner.
nonisolated struct HelpPlannerDayExample: Equatable, Sendable {
    static let plannedSeconds: TimeInterval = 7_200
    static let unplannedSeconds: TimeInterval = 3_600

    let loggedFieldServiceSeconds: TimeInterval
    let day: PlannerDay

    /// `fieldServiceName` and `creditName` are the names shown on the rows; the caller
    /// passes the localized Field Service name and "LDC".
    init(day calendarDay: CalendarDay, fieldServiceName: String, creditName: String, loggedFieldServiceMinutes: Int) {
        let logged = TimeInterval(max(loggedFieldServiceMinutes, 0) * 60)
        let plan = PlannedItem(
            id: "help-plan", day: calendarDay, duration: Self.plannedSeconds, startMinute: nil,
            categoryName: fieldServiceName, categoryIconName: CategoryKindFact.systemImage(for: .main),
            categoryType: .main, trackerID: nil, color: nil)
        let creditKey = "stored:\(creditName)|\(CategoryKindFact.systemImage(for: .separate))|\(TrackerType.separate.rawValue)"

        var loggedTime: [LoggedCategoryTime] = [
            LoggedCategoryTime(
                key: creditKey, name: creditName, iconName: CategoryKindFact.systemImage(for: .separate),
                type: .separate, color: nil, seconds: Self.unplannedSeconds)
        ]
        if logged > 0 {
            loggedTime.append(
                LoggedCategoryTime(
                    key: plan.categoryKey, name: fieldServiceName, iconName: plan.categoryIconName,
                    type: .main, color: nil, seconds: logged))
        }

        self.loggedFieldServiceSeconds = logged
        self.day = PlannerDay(
            id: calendarDay,
            logged: TimeSplit(main: logged, separate: Self.unplannedSeconds),
            planned: TimeSplit(main: Self.plannedSeconds, separate: 0),
            bars: PlanMatcher.bars(plans: [plan], logged: loggedTime),
            isToday: false, isPast: false)
    }

    /// The Field Service plan's bar. Always present.
    var planBar: PlannerBar? { day.bars.first { $0.kind == .plan } }
    /// The Credit category's bar for time with no plan. Always present.
    var unplannedBar: PlannerBar? { day.bars.first { $0.kind == .unplanned } }
}
```

**`HelpYearTotalExample.swift`**

```swift
import Foundation

/// The numbers in the year total card: September's 50 hours 40 minutes submitted under one
/// rounding rule, October's 48 hours not submitted yet, and what each adds to the year total.
/// September uses `HelpRoundingExample`, so it follows `ReportingLineCalculator`. A submitted
/// month adds its reported hours and a month not submitted adds its logged time, carried-in
/// entries included, as `ServiceMonth.contribution` does.
nonisolated struct HelpYearTotalExample: Equatable, Sendable {
    /// 50 hours 40 minutes, in minutes.
    static let septemberLoggedMinutes = 3_040
    static let septemberLoggedSeconds: TimeInterval = 182_400
    /// 48 hours, before any carried-in time.
    static let octoberLoggedSeconds: TimeInterval = 172_800

    let rule: RoundingRule
    /// September and October of the given theocratic year.
    let september: YearMonth
    let october: YearMonth
    /// What September's report says, after the rounding rule.
    let septemberReportedSeconds: TimeInterval
    /// September's remainder that Transfer carried into October; 0 for the other rules.
    let octoberCarriedInSeconds: TimeInterval

    init(rule: RoundingRule, year: TheocraticYear) {
        let rounding = HelpRoundingExample(rule: rule, minutes: Self.septemberLoggedMinutes)
        self.rule = rule
        self.september = year.months[0]
        self.october = year.months[1]
        self.septemberReportedSeconds = rounding.submittedSeconds
        self.octoberCarriedInSeconds = rounding.transferredSeconds ?? 0
    }

    /// October's logged time including the carried-in entry.
    var octoberCountedSeconds: TimeInterval { Self.octoberLoggedSeconds + octoberCarriedInSeconds }
    var yearTotalSeconds: TimeInterval { septemberReportedSeconds + octoberCountedSeconds }
}
```

**Verify**: `Scripts/test-quick.sh HugoTests/HelpRoundingExampleTests` → builds and passes. (If a signature in "Current state" differs from the live code, STOP.)

### Step 3: Write the Domain tests

Create three files in `HugoTests/Features/Help/Domain/` (Swift Testing; model on `HelpRoundingExampleTests.swift` and `OnboardingGreetingTests.swift`). Expected numbers were computed from the code.

**`HelpReportMessageExampleTests`**: UTC Gregorian calendar, `now = 2026-12-11 12:00`.
- `Locale(identifier: "en_US")` gives exactly `"Hi John!\nHere is my report for December.\n\nField Service: 45 h\nLDC: 3 h\nBible studies: 3"`.
- `Locale(identifier: "da_DK")` gives exactly `"Hej Jens!\nHer er min rapport for december.\n\nTimer: 45 t\nLDC: 3 t\nBibelstudier: 3"`.

**`HelpPlannerDayExampleTests`**: `CalendarDay(year: 2026, month: 12, day: 11)`, names `"Field Service"` and `"LDC"`. Parameterize over minutes and check `planBar` and `unplannedBar`:

| logged minutes | plan `filledSeconds` | plan `fraction` | plan `remainingSeconds` | plan `isFull` |
|---|---|---|---|---|
| 0 | 0 | 0 | 7200 | false |
| 60 | 3600 | 0.5 | 3600 | false |
| 120 | 7200 | 1 | 0 | true |
| 180 | 10800 | 1 | 0 | true |

For every case: `day.bars.count == 2`, `day.bars[0].kind == .plan`, `day.bars[1].kind == .unplanned`, `unplannedBar` has `seconds == 3600`, `filledSeconds == 3600`, `fraction == 1` and `categoryName == "LDC"`; `day.logged.main == minutes * 60`, `day.logged.separate == 3600`, `day.planned.main == 7200`, `day.planned.separate == 0`, `day.isToday == false`. Plus one test that negative minutes (`-30`) behave like 0.

**`HelpYearTotalExampleTests`**: `year = TheocraticYear.containing(date 2026-12-11 UTC, calendar:)`. Hours below are seconds / 3600.

| rule | September reported | October carried in | October counted | year total |
|---|---|---|---|---|
| `.up` | 183_600 (51 h) | 0 | 172_800 (48 h) | 356_400 (99 h) |
| `.down` | 180_000 (50 h) | 0 | 172_800 (48 h) | 352_800 (98 h) |
| `.transfer` | 180_000 (50 h) | 2_400 (40 min) | 175_200 (48 h 40 min) | 355_200 (98 h 40 min) |

Also: `september == YearMonth(year: 2026, month: 9)` and `october == YearMonth(year: 2026, month: 10)`.

**Verify**: `Scripts/test-quick.sh HugoTests/HelpReportMessageExampleTests HugoTests/HelpPlannerDayExampleTests HugoTests/HelpYearTotalExampleTests` → all pass. If the Danish message differs only in a label, STOP and report the actual string (the catalog may have changed).

### Step 4: Parser and document view

1. `HelpExample.swift`: add cases with doc comments:

```swift
    /// `@ReportMessageExample`
    case reportMessage
    /// `@PlannerDayExample`
    case plannerDay
    /// `@YearTotalExample`
    case yearTotal
```

2. `HelpDocumentParser.exampleBlock`: next to `case "CreditLimitExample":` add `case "ReportMessageExample": example = .reportMessage`, `case "PlannerDayExample": example = .plannerDay`, `case "YearTotalExample": example = .yearTotal`.
3. `HelpDocumentView.swift` example switch: add
```swift
            case .reportMessage:
                HelpReportMessageExampleView()
                    .padding(.vertical, HelpSpacing.aroundCard)
            case .plannerDay:
                HelpPlannerDayExampleView()
                    .padding(.vertical, HelpSpacing.aroundCard)
            case .yearTotal:
                HelpYearTotalExampleView()
                    .padding(.vertical, HelpSpacing.aroundCard)
```
   and add the three directives to the sample Markdown in that file's `#Preview`, after `@CreditLimitExample`.
4. `HelpDocumentParserTests.swift`: add three tests like `creditLimitDirectiveBecomesAnExampleBlock` (`@ReportMessageExample` gives `[.reportMessage]`, `@PlannerDayExample` gives `[.plannerDay]`, `@YearTotalExample` gives `[.yearTotal]`), and one test that `"First\n\n@YearTotalExample(rule: up)\n\nSecond"` still gives `[.yearTotal]` (arguments are ignored).

The views do not exist yet, so do step 5 before building. Create each view as an empty `struct X: View { var body: some View { EmptyView() } }` stub first if you want to verify this step alone.

**Verify**: after step 5, `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests` → all pass.

### Step 5: Build the three views

All three live in `Hugo/Features/Help/Views/`, wrap content in `HelpCallout { VStack(alignment: .leading, spacing: HugoLayout.Spacing.roomy) { ... } }`, start with a `HelpExampleEyebrow`, and end with the previews listed in "Previews" below. Read `@Environment(\.locale)` and `@Environment(\.calendar)` instead of `.current`.

**`HelpReportMessageExampleView`** (static): eyebrow `help.example.message.eyebrow`; `MessageBubble(text: HelpReportMessageExample.body(now: .now, calendar: calendar, locale: locale))`; a footnote `Text("help.example.message.footnote").font(.footnote).foregroundStyle(.secondary)`. Use `HugoLayout.Spacing.regular` between the three. No animation, no state. VoiceOver reads the eyebrow (header), the message and the footnote as three elements; add nothing else.

**`HelpPlannerDayExampleView`**:
- `@State private var loggedMinutes = 60`, `@Environment(\.locale)`, `@Environment(\.calendar)`, `@Environment(\.dynamicTypeSize)`, `@ScaledMetric(relativeTo: .body) private var cellWidth = 56`.
- Build `HelpPlannerDayExample(day: CalendarDay(.now, calendar: calendar), fieldServiceName: String(localized: LocalizedStringResource("help.example.credit.fieldService", locale: locale)), creditName: "LDC", loggedFieldServiceMinutes: loggedMinutes)` in a computed property.
- Eyebrow `help.example.credit.eyebrow` ("Try it"), then a stepper row: `Stepper(value: $loggedMinutes, in: 0...180, step: 30)` whose label is an `HStack` with a `figure.walk` symbol (`CategoryKindFact.systemImage(for: .main)`, `.foregroundStyle(.secondary)`, fixed `symbolWidth` like `HelpHoursStepperRow`, `accessibilityHidden(true)`), `Text("help.example.planner.stepper")`, `Spacer(minLength: HugoLayout.Spacing.compact)` and the value `Text(ServiceDurationFormatter.hoursString(from: TimeInterval(loggedMinutes * 60), locale: locale)).monospacedDigit().foregroundStyle(.secondary).contentTransition(.numericText()).accessibilityHidden(true)`; set `.accessibilityValue(<same string>)` on the `Stepper`. Do not reuse the private `HelpHoursStepperRow` (it steps hours); write a small private row in this file.
- Below the stepper: the day. Use `AnyLayout`-free branching: `if dynamicTypeSize.isAccessibilityCategory { VStack(alignment: .leading, spacing: roomy) { cell; rows } } else { HStack(alignment: .top, spacing: HugoLayout.Spacing.spacious) { cell; rows } }`, where `cell` is `PlannerDayCell(day: example.day).frame(width: cellWidth).accessibilityHidden(true)` and `rows` is a `VStack(alignment: .leading, spacing: HugoLayout.Spacing.regular)` of one row per `example.day.bars` (`ForEach(example.day.bars)`). Put `.motion(Motion.value, value: example)` on the container that holds cell and rows.
- Each row is `HStack` or a wrapped `VStack` of a name (`Text(verbatim: bar.categoryName)`, `.fontWeight(.semibold)` ) and a value in `.foregroundStyle(.secondary)` with `.contentTransition(.numericText())`, then `.accessibilityElement(children: .combine)`. The value for a `.plan` bar is `Text(LocalizedStringResource("help.example.planner.planProgress", defaultValue: "\(logged) of \(planned)", comment: "..."))` with `logged = hoursString(bar.filledSeconds)` and `planned = hoursString(bar.seconds)`. For an `.unplanned` bar it is `help.example.planner.notPlanned` with `defaultValue: "\(logged), not planned"`. Lay a row out as `HStack(alignment: .firstTextBaseline)` with the name `.layoutPriority(1)` and the value `.multilineTextAlignment(.trailing)`. When `dynamicTypeSize.isAccessibilityCategory`, use `VStack(alignment: .leading)` instead (name above value).

**`HelpYearTotalExampleView`**:
- `@State private var rule: RoundingRule = .defaultValue`, `@Environment(\.locale)`, `@Environment(\.calendar)`. Build `HelpYearTotalExample(rule: rule, year: TheocraticYear.containing(.now, calendar: calendar))` in a computed property. Month names: `example.september.monthName(locale: locale, calendar: calendar).capitalized(with: locale)` (same for October).
- Eyebrow `help.example.credit.eyebrow`. Then
```swift
Picker(selection: $rule) {
    ForEach(RoundingRule.allCases) { option in
        Text(option.localizedName).tag(option)
    }
} label: {
    Text("help.example.year.rule")
}
.pickerStyle(.menu)
```
- Then a `VStack(spacing: HugoLayout.Spacing.regular)` with `.motion(Motion.value, value: example)`:
  - September row: leading column is the month name (`.fontWeight(.regular)`) over a caption line `Text(LocalizedStringResource("help.example.year.submitted", defaultValue: "Logged \(hoursString(septemberLogged)), submitted", comment: "..."))` (the October caption likewise uses "Logged \(...), not submitted") in `.font(.subheadline).foregroundStyle(.secondary)`; trailing is `hoursString(example.septemberReportedSeconds)` with `.monospacedDigit()` and `.contentTransition(.numericText())`.
  - `Divider()`.
  - October row: same shape, caption uses `help.example.year.notSubmitted` with the 48 hour string (`HelpYearTotalExample.octoberLoggedSeconds`); trailing is `hoursString(example.octoberCountedSeconds)`. When `example.octoberCarriedInSeconds > 0`, add a third line in the leading column (`.font(.footnote).foregroundStyle(.secondary)`) with an `arrow.down.right` symbol (`accessibilityHidden(true)`) and `Text("report.line.carried-in.\(duration).\(monthName)")`, where `duration = ServiceDurationFormatter.accessibilityString(from: example.octoberCarriedInSeconds, locale: locale)` and `monthName` is the capitalized September name. This reuses the string the Submit Report screen shows.
  - `Divider()`, then the total row: `Text("help.example.year.total")` with `.fontWeight(.semibold)` and the value `hoursString(example.yearTotalSeconds)` with `.fontWeight(.semibold)`, `.monospacedDigit()`, `.contentTransition(.numericText())`.
  - Each row gets `.accessibilityElement(children: .combine)`.
- Rows must not clip at large text: use `HStack(alignment: .firstTextBaseline)` with the leading column `.frame(maxWidth: .infinity, alignment: .leading)`, and at `dynamicTypeSize.isAccessibilityCategory` use a `VStack(alignment: .leading)` (leading column above the value). Read `@Environment(\.dynamicTypeSize)` for this.

**Previews** (each file): default, `.preferredColorScheme(.dark)` and `.dynamicTypeSize(.accessibility3)`, all in `ScrollView { View().padding() }.background(Color(.systemGroupedBackground))` exactly like `HelpCreditLimitExampleView`. The message view also gets `#Preview("Danish") { ... .environment(\.locale, Locale(identifier: "da")) }`.

**Verify**: `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests` → builds and passes. Then `Scripts/verify.sh` → exits 0 (previews are compiled by the build).

### Step 6: Add the strings

Add these keys to `Hugo/Resources/Localizable.xcstrings`, in alphabetical position (after the `help.example.credit.*` keys, before `help.example.rounding.*`, then the `help.example.year.*` keys after the last `help.example.rounding.*` key). Use the same JSON shape as `help.example.credit.limit`: `"comment"`, then `"localizations"` with `"da"` and `"en"`, each `{ "stringUnit": { "state": "translated", "value": ... } }`. Two-argument values use `%1$@` and `%2$@` in both languages.

| Key | English | Danish | Comment |
|---|---|---|---|
| `help.example.message.eyebrow` | Example message | Eksempelbesked | Small heading of the report message card in a help article. |
| `help.example.message.footnote` | The name and the numbers are made up. | Navnet og tallene er opdigtede. | Note under the example report message in a help article. |
| `help.example.planner.stepper` | Logged in Field Service | Registreret i forkyndelse | Label of the stepper in the Planner day example card; its value is a duration. |
| `help.example.planner.planProgress` | %1$@ of %2$@ | %1$@ af %2$@ | Logged time of a plan in the Planner day example, such as 1 hour of 2 hours. The arguments are durations. |
| `help.example.planner.notPlanned` | %@, not planned | %@, ikke planlagt | Logged time in a category with no plan in the Planner day example. The argument is a duration. |
| `help.example.year.rule` | Rounding rule | Afrundingsregel | Label of the rounding rule menu in the year total example card. |
| `help.example.year.submitted` | Logged %@, submitted | Registreret %@, indsendt | Second line of the submitted month in the year total example. The argument is a duration. |
| `help.example.year.notSubmitted` | Logged %@, not submitted | Registreret %@, ikke indsendt | Second line of the month that is not submitted in the year total example. The argument is a duration. |
| `help.example.year.total` | Year total | Årstotal | Label of the last row of the year total example card. |

The card also reuses these existing keys, so add nothing for them: `help.example.credit.eyebrow` ("Try it" / "Prøv selv"), `help.example.credit.fieldService`, `report.line.carried-in.%@.%@`, `report.greeting.default`, `report.greeting.placeholder-first`, and `rounding-rule.up/down/transfer`.

In the `defaultValue` of the `LocalizedStringResource` calls in step 5, write the English text above with `\(...)` for each `%@`, so the key stays the dotted name.

**Verify**: `python3 -c "import json;json.load(open('Hugo/Resources/Localizable.xcstrings'))"` → no output. Then `grep -c '"help.example.year\|"help.example.message\|"help.example.planner' Hugo/Resources/Localizable.xcstrings` → `9`.

### Step 7: Article text

Insert each directive on its own line with a blank line before and after, in both languages.

1. `SendingYourReport.md` (both languages): in "What the message contains" / "Hvad står der i beskeden?", put `@ReportMessageExample` after the first paragraph (the one ending "...how the hours on each line are worked out." / "...hvordan timerne på hver linje bliver regnet ud.") and before the "Tap Send to Group Overseer." / "Tryk på Send til gruppetjeneren." paragraph.
2. `PlanningYourMonth.md` (both): in "Read the bars" / "Sådan læser du bjælkerne", put `@PlannerDayExample` after the paragraph "Time you log in a category with no plan that day gets a bar of its own." / "Tid, du registrerer i en kategori uden plan den dag, får sin egen bjælke." and before the paragraph that starts with `"Planned" at the top` / `"Planlagt" øverst`.
3. `YearTotal.md`: replace the whole body of "## An example" / "## Et eksempel" (everything up to the next `##`) with exactly:

English:
```
## An example

In September you log 50 hours and 40 minutes in Field Service and submit. In October you log 48 hours and have not submitted yet. Pick a rounding rule to see what each month adds to the year total.

@YearTotalExample

With Transfer, the 40 minutes become an entry on October 1 and count in October. Read "Rounding rules" to learn more about the three choices.
```

Danish:
```
## Et eksempel

I september registrerer du 50 timer og 40 minutter i forkyndelse og indsender. I oktober registrerer du 48 timer og har ikke indsendt endnu. Vælg en afrundingsregel for at se, hvad hver måned lægger til årstotalen.

@YearTotalExample

Med Overfør til næste måned bliver de 40 minutter en registrering den 1. oktober og tæller med i oktober. Læs "Afrundingsregler" for at høre mere om de tre valg.
```

Do not change anything else in these files. No em dashes.

**Verify**: `grep -c "^@\(ReportMessage\|PlannerDay\|YearTotal\)Example$" Hugo/Resources/Markdown/Help/Base.lproj/*.md Hugo/Resources/Markdown/Help/da.lproj/*.md | grep -v ":0"` → six lines, each `:1`. `grep -n "—" Hugo/Resources/Markdown/Help/*/YearTotal.md` → no output. `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests` → passes (`everyBundledArticleParses` still passes).

### Step 8: CODEMAP and the full gate

In `CODEMAP.md`:
- "Features/Help": change "Two directives" to "Five directives" and add after the `@CreditLimitExample` sentence: "`@ReportMessageExample` draws the message the overseer receives, built by `ReportComposer`; `@PlannerDayExample` draws a real `PlannerDayCell` from `PlanMatcher` with a stepper for logged Field Service time; `@YearTotalExample` draws September and October under a chosen rounding rule from `HelpRoundingExample`. These three take no arguments."
- In the same section's type list add `HelpReportMessageExample`, `HelpPlannerDayExample`, `HelpYearTotalExample` (Domain) and `HelpExampleEyebrow`, `HelpReportMessageExampleView`, `HelpPlannerDayExampleView`, `HelpYearTotalExampleView` (Views).
- In the task table row "Add a help article" append `, @ReportMessageExample, @PlannerDayExample and @YearTotalExample`.
- In "DesignSystem" add `MessageBubble` to the `Components` list.

Then `plans/README.md`: add the row for plan 184 (see below). Run `Scripts/verify.sh`.

**Verify**: `Scripts/verify.sh` → exits 0.

## Test plan

- New: `HelpReportMessageExampleTests` (2 locale cases), `HelpPlannerDayExampleTests` (4 parameterized cases plus the negative case), `HelpYearTotalExampleTests` (3 rules plus the month check), four parser tests in `HelpDocumentParserTests`.
- Existing coverage that must stay green: `HelpDocumentParserTests.everyBundledArticleParses`, `OnboardingGreetingTests`, `HelpRoundingExampleTests`, `HelpCreditLimitExampleTests`, `PlanMatcherTests`.
- Not unit-tested (visual): the three views. The owner checks them on a device.

## Done criteria

- [ ] `Scripts/verify.sh` exits 0
- [ ] The three Domain test files and the parser tests exist and pass
- [ ] `grep -rn "ReportMessageExample\|PlannerDayExample\|YearTotalExample" Hugo/Resources/Markdown/Help | wc -l` prints `6`
- [ ] `git status --short` shows only in-scope files
- [ ] `plans/README.md` row updated; `CODEMAP.md` updated

## STOP conditions

Stop and report back (do not improvise) if:

- `git status` shows unrelated uncommitted help files before step 1.
- The `PlannerDay`, `PlannedItem`, `LoggedCategoryTime` or `PlannerBar` initializers differ from the excerpts (for example `PlannerDay` gained a custom initializer or a new required property).
- `ReportComposer.message` or `ReportingLineCalculator.compute` has a different signature, or a test in step 3 gives a different string or number than this plan lists. Report the actual value; do not edit the expected value to match without reporting.
- A step needs a change to a file outside the in-scope list (for example `PlannerDayCell` cannot be drawn without changes).
- A step's verification fails twice after a reasonable fix attempt.

## Owner checks (on a device, after the work is done)

- Each card in English and Danish, light and dark, and at the largest accessibility text size: nothing clips and the cards stay readable.
- VoiceOver: the Planner card reads the stepper, then one row per bar; the cell itself is silent. The year card reads one sentence per row.
- The message card shows the device language, and the bubble matches the one in onboarding.
- The year card with each rounding rule shows 99 h, 98 h and 98 h 40 min.

## Maintenance notes

- If the report message gains a line (for example a new label), the message card follows automatically. If a new reporting line kind appears, add it to `HelpReportMessageExample.body`.
- `HelpPlannerDayExample` builds `PlannerDay` through its memberwise initializer. If `PlannerDay` gains a property, the compiler flags it here. If the day's `logged` and `planned` sums change in `PlannerDay.make`, update this type too.
- The year card applies the `ServiceMonth.contribution` rule to plain values (submitted counts reported hours, not submitted counts logged time). If that rule changes, update `HelpYearTotalExample`.
- Follow-up, not in this plan: replace the Rounding article's three pills with a card like the year total's.

## Revision 1 (2026-12-12)

Owner feedback after trying the cards on the iPhone:

- **Planner day card.** The unplanned LDC bar made the card confusing. The card now shows only the real `PlannerDayCell` with the 2 hour Field Service plan, and next to it a stepper labeled "Logged in Field Service" with "1 hour of 2 hours" under the label. The stepper runs from 0 to 2 hours in 30 minute steps, so it stops when the plan is full. `HelpPlannerDayExample` lost `creditName`, `unplannedSeconds` and `unplannedBar`; the text rows per bar are gone. The key `help.example.planner.notPlanned` is removed.
- **Report message card.** The footnote "The name and the numbers are made up." is removed, because the eyebrow already says it is an example. The key `help.example.message.footnote` is removed.
