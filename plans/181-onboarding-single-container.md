# Plan 181: Rebuild onboarding as one full-screen container with fixed bars and playful touches

> **Executor instructions**: Follow this plan step by step. Run every verification command and confirm the expected result before moving on. If anything in "STOP conditions" happens, stop and report. Do not improvise. When done, update this plan's row in `plans/README.md` unless a reviewer dispatched you and said they maintain the index. You cannot load skills; every rule you need is copied below.
>
> **Drift check (run first)**: `git diff --stat fc663da..HEAD -- Hugo/Features/Onboarding HugoTests/Features/Onboarding Hugo/App/AppRootView.swift Hugo/Features/Help Hugo/Resources/Markdown/Help Hugo/Domain/UserDefaultsKeys.swift`
> Expected: no output. Any output: compare the excerpts below with the live code; on a mismatch, STOP.

## Status

- **Priority**: P2
- **Effort**: L + owner (the owner walks through it on a device)
- **Tier**: Large. It spans features (Onboarding, Help, Reports' greeting code, PublisherStatus, `TheocraticYear`), adds a `UserDefaults` key and a help article, and replaces a flow every new user sees. Runs on the Haiku `plan-executor`, then a review of the full diff.
- **Risk**: MED. No schema or CloudKit change. The settings written are the same `UserDefaultsKeys` as before.
- **Depends on**: none. It replaces the structure plan 123 (SLN-314) built; every owner decision in plan 123 still holds except where this plan changes it.
- **Category**: direction
- **Planned at**: commit `fc663da`, 2026-12-11
- **Issue**: [SLN-358](https://linear.app/sebastianln/issue/SLN-358) (related: SLN-314)

## Why this matters

Today onboarding is a sheet with a `NavigationStack`. Each page attaches its own `safeAreaBar`, so the buttons slide away on every push. The step counter is text. The overseer step has a "Skip for Now" button that appears and disappears. A user who quits mid-way and reopens is wrongly told the status was "filled in from your other devices". A user who installs in, say, February and picks a yearly-goal status sees themselves far behind and is never told why.

After this plan:

1. Onboarding is a full-screen cover. A fixed top bar (back button, progress bar) and a fixed bottom bar (main button) never move; only the content slides between steps.
2. Each page has a hero symbol that draws itself in. The status page shows the chosen goal as a large number. The overseer page previews the report greeting in a message bubble.
3. Mid-year starters get a note and a new help article about adding earlier months.
4. The overseer step is optional through an always-enabled Continue, with shorter text. Skip is gone.
5. The "filled in from iCloud" note survives quitting the app.

## Decisions (owner, 2026-12-11)

Still valid from plan 123: the three steps and their order (welcome, publisher status, overseer); the same settings (`UserDefaultsKeys.publisherStatus`, `overseerFullName`, `overseerPhoneNumber`, `overseerFirstName`, `overseerLastName`); every page shows on a second device; the overseer is chosen from Contacts only in onboarding; the iCloud note rule; the welcome page's staggered feature rows and privacy note.

Decided by the advisor while writing (the owner can change them in review):

- **Welcome hero is a symbol, not the app icon.** The app icon is an Icon Composer `.icon` bundle (`Hugo/Resources/Icon/AppIcon.icon`), which SwiftUI cannot draw from an asset catalog. Symbols: welcome `hand.wave.fill`, status `person.crop.circle.badge.checkmark` (you are choosing who you are in the app), overseer `paperplane.fill` (the report is sent to them). A test checks that each name exists, because `Image(systemName:)` fails silently on a bad name.
- **Pages sit side by side and slide, they are not inserted and removed.** A SwiftUI transition on a removed view keeps its old direction, so a direction-aware `.transition` is unreliable. Instead all three pages stay in one `ZStack` and each is offset by `(its index - current index) × width`. That is direction-aware for free, keeps scroll positions, and crossfades with Reduce Motion. Consequence: `OnboardingFlow` has no `direction` property.
- **No Skip button anywhere.** The only optional step is the overseer, whose main button is now always enabled, so `OnboardingStepBar`'s skip parameter and the string `onboarding.action.skip` are deleted.
- **The goal figure** for a status with a yearly goal shows the monthly figure large ("50 hours per month") and the yearly figure below in `.secondary` ("600 hours per year"). A status with a monthly goal shows only the monthly figure. A status with no goal shows the existing "No hour goal" text. It reuses the strings behind `PublisherStatus.goalDescription`, so no new goal strings are needed.
- **The greeting bubble** renders the user's greeting template (or the default) with `ReportComposer.render`, the function the report itself uses, so it shows the full greeting ("Hi Anna! / Here is my report for December."), not just the first line.
- **The help link** in the mid-year note is a borderless button under the note that opens the article in a sheet (`HelpView(for:)`), as `HelpMenu` does.

## Current state

- `Hugo/App/AppRootView.swift:164`: `.sheet(isPresented: $needsOnboarding) { OnboardingView { needsOnboarding = false } }`. Keep `OnboardingView(onComplete:)`'s signature.
- `Hugo/Features/Onboarding/` today: `Domain/OnboardingStep.swift` (`welcome`, `publisherStatus`, `overseer`; `setupNumber`, `setupCount`, `next`, `showsCloudNote(hasValue:changedSteps:)`), `Screens/OnboardingView.swift` (NavigationStack, `@State changedSteps`, per-page `safeAreaBar`), `Screens/OnboardingWelcomePage.swift`, `OnboardingPublisherStatusPage.swift`, `OnboardingOverseerPage.swift` (the last two use `@AppStorage` and an `onChange` closure), `Views/OnboardingPageLayout.swift` (ScrollView with step counter text, serif title `.font(.system(.largeTitle, design: .serif, weight: .bold))`, explanation, cloud note), `Views/OnboardingStepBar.swift` (main button, optional skip), `Views/OnboardingNote.swift`, `Views/OnboardingFeatureRow.swift`. Tests: `HugoTests/Features/Onboarding/Domain/OnboardingStepTests.swift`.
- Greeting code: `ReportComposer.render(template:firstName:lastName:month:year:)` (`Hugo/Features/Reports/Domain/ReportComposer.swift`, `nonisolated`). The report picks its template as `UserDefaults` `overseerGreetingTemplate`, or if empty `String(localized: LocalizedStringResource("report.greeting.default", locale: locale))`, and its first name as `overseerFirstName`, falling back to `overseerFullName` (`SubmitReportFormModel.greetingTemplate` and `overseerFirstName`). Default template: "Hi {first}!\nHere is my report for {month}.". `GreetingTemplateView` renders the same way with `YearMonth.monthName()`.
- Goals: `PublisherStatus.all` (`Hugo/Features/PublisherStatus/Domain/PublisherStatus.swift`, `nonisolated`): regular pioneer (yearly 600, `monthlyGoal` 50, `yearlyGoalRule` non-nil), auxiliary pioneer (monthly 30), publisher (goal 0). `PublisherStatus.status(for:)` looks one up by id. `goalDescription` uses the keys `publisher.status.goal.description.monthly` ("%lld hours per month"), `...yearly` ("%lld hours per year"), `...none`.
- Theocratic year: `TheocraticYear.containing(_:calendar:)`, `.months` (first is September), `Date.yearMonth(using:)` (`Hugo/Domain/YearMonth.swift`).
- Help: `HelpArticle` enum (`Hugo/Features/Help/Domain/HelpArticle.swift`) with `resourceName`, `title`, `systemImage` and per-screen lists (`year`, `submitReport`, `planner`, `reportSettings`, `categories`). `HugoTests/Features/Help/Domain/HelpArticleTests.swift` asserts every article is listed on some screen and the exact lists. Articles are Markdown in `Hugo/Resources/Markdown/Help/Base.lproj` and `da.lproj`; the Xcode project uses file-system synchronized groups, so new files need no project edit. `HelpView(for: name)` is a sheet with its own NavigationStack. The article test `everyBundledArticleParses` needs a `# Title` and at least one `##` section per file.
- Settings sync: `SyncedSettings.keys` (`Hugo/Features/Settings/Domain/SyncedSettings.swift`) lists the synced keys; every other `UserDefaultsKeys` key is device-only. The new key below must not be in it.
- Motion tokens (`Hugo/DesignSystem/Motion/Motion.swift`): `Motion.feedback`, `.value`, `.presence`, `.progress` (spring), and `.motion(_:value:)`, which respects Reduce Motion.
- Layout tokens: `HugoLayout.Spacing` (`tight` 4, `compact` 8, `regular` 12, `spacious` 16, `roomy` 20, `card` 24, `section` 32), `HugoLayout.Size.minimumHitTarget` 44, `HugoLayout.Size.readableContentWidth` 672, `.readableContentWidth()` modifier (`Hugo/DesignSystem/Modifiers/ReadableContentWidth.swift`; put it on a ScrollView's content), `HugoLayout.CornerRadius.compactCard`.

## Rules to follow (copied from the project and SwiftUI guidance)

- Swift 6 strict concurrency, MainActor default isolation. Domain value types are `nonisolated struct`/`enum` and no views or `ModelContext`. Never use `ObservableObject`, `@Published`, `@StateObject`, `@ObservedObject`, `DispatchQueue.main.async`. State classes are `@MainActor @Observable`; a view holds one in `@State private var flow = OnboardingFlow()`.
- Never give two views `@AppStorage` for the same key (a pushed page with its own copy froze the app once). In this plan only `OnboardingFlow` reads and writes the onboarding settings; pages receive the flow and read its properties.
- Folder roles in a feature: `Screens`, `Views`, `State`, `Domain`, `Services`; no nesting, no other folders. Create `State/` now.
- Types with time-dependent logic take `now`, `calendar`, `locale` and `UserDefaults` as initializer parameters with production defaults (like `SubmitReportFormModel`); tests pass fixed values.
- Localization: view text is `Text("key")` (a `LocalizedStringKey`). Strings with arguments in non-view code use `LocalizedStringResource("key", defaultValue: "...\(arg)", comment: "...")`. Every new string needs both `en` and `da` in `Hugo/Resources/Localizable.xcstrings` plus a `comment`. Keep keys sorted as Xcode does. Delete strings nothing uses. Use `.leading`/`.trailing`, never `.left`/`.right`.
- Do not use `AnyView`. Use a ternary for conditional modifiers. `ForEach` needs stable ids.
- Use `.motion(Motion.x, value:)`, not bare `.animation`, so Reduce Motion is honored. Read `@Environment(\.accessibilityReduceMotion)` where you must branch.
- SwiftUI closures marked `@Sendable` (`visualEffect`, `onGeometryChange`) cannot capture `self`; copy the values you need into the capture list.
- Accessibility holds for ages 13 to 70: content scrolls at the largest text sizes while both bars stay usable; touch targets are at least 44 pt; decorative images are `.accessibilityHidden(true)`; VoiceOver order is top bar, title, content, bottom bar.
- Tests use Swift Testing (`import Testing`, `@Test`, `#expect`, `struct` suites, `@testable import Hugo`). 4-space indentation; tabs fail the lint.
- Add a `#Preview` to every new view (`OnboardingView` preview exists).

## Commands

| Purpose | Command | Expected |
|---|---|---|
| One suite | `Scripts/test-quick.sh HugoTests/OnboardingFlowTests` | passes |
| Commit gate | `Scripts/verify.sh` | exits 0 |

## Scope

In scope: `Hugo/Features/Onboarding/**`, `HugoTests/Features/Onboarding/**`, `Hugo/App/AppRootView.swift` (one line), `Hugo/Domain/UserDefaultsKeys.swift` (one key), `Hugo/Features/Help/Domain/HelpArticle.swift`, the two new Markdown files, `HugoTests/Features/Help/Domain/HelpArticleTests.swift`, `Hugo/Resources/Localizable.xcstrings`, `CODEMAP.md`.
Out of scope: Settings screens, `OverseerContactPicker`, `PublisherStatusOptionsView`, the widget, `CONTEXT.md` (no new domain term; the catch-up note uses existing terms Publisher status, Yearly goal, Theocratic year), any schema.

## Steps

### Step 1: Domain types and the persisted key, with tests

1. `Hugo/Domain/UserDefaultsKeys.swift`: add
   ```swift
   /// The onboarding steps whose setting the user changed, as an array of `OnboardingStep` raw values. Kept until onboarding finishes so the iCloud note stays correct after the app quits. Device-only: never add it to `SyncedSettings.keys`.
   static let onboardingChangedSteps = "onboardingChangedSteps"
   ```
2. `Domain/OnboardingStep.swift`: keep everything; add `var heroSymbol: String` (`hand.wave.fill`, `person.crop.circle.badge.checkmark`, `paperplane.fill`) and `var previous: OnboardingStep?` (`rawValue - 1`). Replace the `showsCloudNote` doc comment with: "Whether this page says its setting came from the user's other devices through iCloud: the setting is filled in, and the user hasn't changed it during this onboarding. `changedSteps` is persisted by `OnboardingFlow` until onboarding finishes, so quitting and reopening the app keeps the answer. On a new install, a setting the user didn't enter can only have come from iCloud."
3. New `Domain/OnboardingGoalFigure.swift`: `nonisolated struct OnboardingGoalFigure: Equatable` with `monthlyHours: Int?` (nil when the status has no goal or is nil) and `yearlyHours: Int?` (non-nil only when `goalPeriod == .yearly && goal > 0`), `init(status: PublisherStatus?)`. Use `status.monthlyGoal` and `status.goal`.
4. New `Domain/OnboardingCatchUp.swift`: `nonisolated enum OnboardingCatchUp { static func isNeeded(for status: PublisherStatus?, now: Date, calendar: Calendar) -> Bool }`. True when `status?.yearlyGoalRule != nil` and `now.yearMonth(using: calendar) != TheocraticYear.containing(now, calendar: calendar).months[0]` (that is, today is not in September).
5. New `Domain/OnboardingGreeting.swift`: `nonisolated enum OnboardingGreeting { static func render(template: String, firstName: String, fullName: String, lastName: String, now: Date, calendar: Calendar, locale: Locale) -> String }`. Template: the given one if non-empty, else `String(localized: LocalizedStringResource("report.greeting.default", locale: locale))`. First name: `firstName`, or `fullName` when empty. Month: `now.yearMonth(using: calendar)`; use its `monthName(locale: locale, calendar: calendar)` (`Hugo/Domain/YearMonth.swift:90`, checked 2026-12-11) and `String(year)`. Call `ReportComposer.render`.
6. Tests in `HugoTests/Features/Onboarding/Domain/`: extend `OnboardingStepTests` (`previous`; hero symbols all exist: `#expect(UIImage(systemName: step.heroSymbol) != nil)` with `import UIKit`); new `OnboardingGoalFigureTests` (regular pioneer 50/600, auxiliary 30/nil, publisher nil/nil, nil status), `OnboardingCatchUpTests` (a fixed Gregorian UTC `Calendar`; regular pioneer on 2026-09-15 false, 2026-10-01 true, 2027-08-31 true; auxiliary and publisher and nil false), `OnboardingGreetingTests` (English locale: default template with first name "Anna" and 2026-12-11 gives "Hi Anna!\nHere is my report for December."; custom template; empty first name falls back to full name). Also add a test in `OnboardingFlowTests` (step 2) that `SyncedSettings.keys` does not contain `UserDefaultsKeys.onboardingChangedSteps`.

Verify: `Scripts/test-quick.sh HugoTests/OnboardingStepTests` and the new suites pass.

### Step 2: `OnboardingFlow` in `State/`, with tests

New `Hugo/Features/Onboarding/State/OnboardingFlow.swift`: `@MainActor @Observable final class OnboardingFlow`.

- `init(defaults: UserDefaults = .standard, now: Date = .now, calendar: Calendar = .current, locale: Locale = .current)`. Loads from `defaults`: `publisherStatus`, the overseer values (a small `nonisolated struct OverseerChoice: Equatable { fullName, phoneNumber, firstName, lastName }`), `greetingTemplate`, and `changedSteps` from `onboardingChangedSteps` (`defaults.array(forKey:) as? [Int]`, mapped through `OnboardingStep(rawValue:)`).
- Observable state: `private(set) var step: OnboardingStep = .welcome`, `private(set) var changedSteps`, `private(set) var publisherStatus: String`, `private(set) var overseer: OverseerChoice`, `private(set) var greetingTemplate: String`, `private(set) var isFinishing = false`.
- `var canContinue: Bool`: `.publisherStatus` needs a non-empty status; `.welcome` and `.overseer` are always true; false while `isFinishing`.
- `var canGoBack: Bool` (`step.previous != nil`), `var isLastStep` (`step.next == nil`).
- `func advance()`: guard `canContinue`; move to `step.next`, or `finish()` on the last step. `func back()`: move to `step.previous`.
- `func selectStatus(_ id: String)`: write `UserDefaultsKeys.publisherStatus`, update the property, `markChanged(.publisherStatus)`. `func chooseOverseer(_ choice: OverseerChoice)`: write the four overseer keys, update, `markChanged(.overseer)`.
- `private func markChanged(_ step:)`: insert and write `onboardingChangedSteps` (`Array(set.map(\.rawValue)).sorted()`).
- `func refreshFromDefaults()`: re-read status, overseer and template, assigning a property only when the value differs (a cloud sync can fill them in while onboarding is open; the container calls this on `UserDefaults.didChangeNotification`). It must not touch `changedSteps`.
- `func finish()`: `isFinishing = true`, `defaults.removeObject(forKey: onboardingChangedSteps)`, `changedSteps = []`.
- Derived: `showsCloudNote(for step:)` (`step.showsCloudNote(hasValue:changedSteps:)` with `hasValue` = status non-empty for `.publisherStatus`, `overseer.fullName` non-empty for `.overseer`, false for `.welcome`); `goalFigure: OnboardingGoalFigure` (from `PublisherStatus.status(for: publisherStatus)`); `showsCatchUpNote: Bool` (`OnboardingCatchUp.isNeeded(...)` with the injected `now`/`calendar`); `greetingPreview: String?` (nil when `overseer.fullName` is empty, else `OnboardingGreeting.render(...)`).

Tests, `HugoTests/Features/Onboarding/State/OnboardingFlowTests.swift`, each using a fresh `UserDefaults(suiteName: UUID().uuidString)` and removing the suite afterwards: starts on welcome; advance order and `back()` stops at welcome; `canContinue` false on the status step until `selectStatus`; overseer step always continues; advance on the last step sets `isFinishing` and clears the key; `selectStatus`/`chooseOverseer` write the same `UserDefaultsKeys` values; **changed steps persist**: pick a status, build a second `OnboardingFlow` on the same defaults, and `showsCloudNote(for: .publisherStatus)` is false, while a flow whose status was set before the flow existed shows true; `finish()` removes the key; `showsCatchUpNote` follows a fixed `now` (Oct 2026 true for the regular pioneer, Sept false, auxiliary false); `greetingPreview` nil without an overseer and "Hi Anna!..." with one; `SyncedSettings.keys` does not contain the new key.

Verify: `Scripts/test-quick.sh HugoTests/OnboardingFlowTests` passes.

### Step 3: Strings

Edit `Hugo/Resources/Localizable.xcstrings`:

| Key | English | Danish |
|---|---|---|
| `onboarding.overseer.introduction` (change) | Hugo sends your monthly report to your group overseer. Choose them from your contacts. | Hugo sender din månedsrapport til din gruppetjener. Vælg vedkommende blandt dine kontakter. |
| `onboarding.overseer.contactsNote` (change) | Hugo only sees the person you choose. You can also continue without choosing and type the name and number in Settings under Report. | Hugo ser kun den person, du vælger. Du kan også fortsætte uden at vælge og skrive navn og nummer under Rapport i Indstillinger. |
| `onboarding.overseer.greetingCaption` (new) | Your report will start like this | Din rapport begynder sådan her |
| `onboarding.action.back` (new) | Back | Tilbage |
| `onboarding.catchUp.note` (new) | Started partway through the year? Add one entry for each earlier month so your goal progress is right. | Er du startet midt i året? Tilføj én registrering for hver tidligere måned, så dit målforløb passer. |
| `onboarding.catchUp.learnMore` (new) | How to add earlier months | Sådan tilføjer du tidligere måneder |
| `help.article.catchUpEarlierMonths` (new) | Catching up on earlier months | Indhent tidligere måneder |

Delete `onboarding.action.skip`. Keep `onboarding.step.%lld.%lld` (the progress bar's accessibility label) and `onboarding.cloudNote`. Give each new key a `comment`. The `help.article.*` key is created through `HelpArticle.title` in step 7; add it here too so Xcode doesn't mark it new.

### Step 4: The shared views (`Views/`)

- **Replace `OnboardingPageLayout`** with a content-only layout: a `ScrollView` whose content is `OnboardingHeroSymbol`, the serif title (`.accessibilityAddTraits(.isHeader)`), the explanation, the cloud note when `showsCloudNote` (kept with `.motion(Motion.presence, value:)`), then the page's `content`. No step counter and no navigation bar modifiers. Apply `.readableContentWidth()` to the content (an iPad column) and keep the existing `sideMargin` rule (narrower at accessibility sizes). Parameters: `heroSymbol: String`, `isCurrent: Bool`, `title`, `explanation`, `showsCloudNote`, `content`. No background (the container draws it).
- **New `OnboardingHeroSymbol`**: `Image(systemName:)` at about `.system(size: 56)` scaled with `@ScaledMetric`, `.foregroundStyle(.hugoAccent)`, `.accessibilityHidden(true)`, left-aligned. Draw-on: `@State private var isDrawn = false`; `.symbolEffect(.drawOn, isActive: !isDrawn)` (iOS 26 Draw On; checked 2026-12-11 in the SDK's `Symbols` interface: `DrawOnSymbolEffect` conforms to `IndefiniteSymbolEffect`, so this form compiles; while active the symbol is undrawn, and turning it off draws it in). Set `isDrawn = true` through `.onChange(of: isCurrent, initial: true)` when `isCurrent` becomes true, after a short `Task.sleep(for: .milliseconds(250))` inside `.task(id: isCurrent)` so the slide is mostly done. With `accessibilityReduceMotion`, set `isDrawn = true` immediately and apply no effect. If `.symbolEffect(.drawOn, isActive:)` does not compile, search the iOS 26 SDK (`grep -rn "drawOn" $(xcrun --show-sdk-path)/System/Library/Frameworks/SwiftUI.framework`) for the exact form (it may be `.drawOn.byLayer`, or the effect used as `.transition(.symbolEffect(.drawOn))` on an `if isDrawn` image). If none works, STOP and report; do not substitute another effect.
- **Rewrite `OnboardingStepBar`** as the bottom bar: no skip, no `isLast`/`canContinue` parameters. Inputs: `title: LocalizedStringKey`, `isEnabled: Bool`, `action`. Main button: `.buttonStyle(.glassProminent)`, `.tint(.hugoAccent)`, `.controlSize(.large)`, `.frame(maxWidth: .infinity)`, `.disabled(!isEnabled)`. The label is `Text(title)` with `.contentTransition(.interpolate)` and `.motion(Motion.value, value: title-as-String)` (pass a `String` key id) so it changes in place. Apply `.readableContentWidth()` and the same side margins as the page.
- **New `OnboardingTopBar`**: a `HStack` with a back button and the progress bar. Back button: `Button(action: back) { Image(systemName: "chevron.backward") }`, `.buttonStyle(.glass)`, `.buttonBorderShape(.circle)`, `.controlSize(.large)`, `.frame(minWidth: 44, minHeight: 44)`, `.accessibilityLabel("onboarding.action.back")`. On the welcome page both the button and the bar are `.opacity(0)`, `.accessibilityHidden(true)` and `.disabled(true)` (they keep their height so nothing jumps). Same side margins and `.readableContentWidth()`.
- **New `OnboardingProgressBar`**: input `current: Int?` (the step's `setupNumber`) and `total: Int` (`OnboardingStep.setupCount`). An `HStack` of `total` segments, each a 6 pt-high `Capsule` track (`Color(.tertiarySystemFill)`) with an accent `Capsule` on top, `.scaleEffect(x: filled ? 1 : 0, anchor: .leading)`, animated with `.motion(Motion.progress, value: current)`. The whole bar: `.accessibilityElement(children: .ignore)`, `.accessibilityLabel(Text("onboarding.step.\(current ?? 0).\(total)"))`.
- `OnboardingNote` and `OnboardingFeatureRow` stay unchanged.
- New `OnboardingGoalFigureView(figure:)`: if `monthlyHours` is non-nil, a large serif `Text` of `LocalizedStringResource("publisher.status.goal.description.monthly", defaultValue: "\(hours) hours per month", comment: ...)` in `.font(.system(.largeTitle, design: .serif, weight: .bold))` with `.monospacedDigit()`, `.contentTransition(.numericText())`, `.motion(Motion.value, value: hours)`, and below it, when `yearlyHours` is non-nil, the `...yearly` resource in `.secondary`. If both are nil show `Text("publisher.status.goal.description.none")`. Wrap in `.accessibilityElement(children: .combine)`; `.minimumScaleFactor(0.7)` and `.lineLimit(2)` so the figure fits at large sizes.
- New `OnboardingGreetingBubble(text:caption:)`: the caption (`onboarding.overseer.greetingCaption`, `.caption`, `.secondary`) above a right-aligned bubble (`Text(text)` on `Color(.tertiarySystemFill)` in an `UnevenRoundedRectangle` with the bottom-trailing radius 6 and the others 20, `.fixedSize(horizontal: false, vertical: true)`). `.accessibilityElement(children: .combine)`.

### Step 5: The pages (`Screens/`)

Pages become plain content views taking `flow: OnboardingFlow` (and `isCurrent: Bool`) and no `@AppStorage`:

- `OnboardingWelcomePage(isCurrent:)`: same four `OnboardingFeatureRow`s and privacy note inside `OnboardingPageLayout` with `heroSymbol: OnboardingStep.welcome.heroSymbol`. Keep the staggered rows, but key them to `isCurrent` becoming true instead of `onAppear` (`.onChange(of: isCurrent, initial: true)`), keep the 0.6 s first delay and 0.12 s stagger. Remove the `contentMargins(.top)` workaround (the top bar now provides the space).
- `OnboardingPublisherStatusPage(flow:isCurrent:)`: `PublisherStatusOptionsView(selection: Binding(get: { flow.publisherStatus }, set: { flow.selectStatus($0) }), rowStyle: .card)`; picking does not advance. `.sensoryFeedback(.selection, trigger: flow.publisherStatus)` (it fires on a change only, so an iCloud-filled value does not buzz on open). Below the cards: `OnboardingGoalFigureView(figure: flow.goalFigure)` once a status is chosen. Then, when `flow.showsCatchUpNote`, an `OnboardingNote(symbol: "calendar.badge.clock", text: "onboarding.catchUp.note")` and a `Button("onboarding.catchUp.learnMore")` (`.buttonStyle(.borderless)`, `.frame(minHeight: 44)`, leading aligned) that sets `@State private var presentedHelp: HelpArticle?` and `.sheet(item: $presentedHelp) { HelpView(for: $0.resourceName) }`. Animate the goal figure and note in with `.motion(Motion.presence, value:)` and `.transition(.opacity)`.
- `OnboardingOverseerPage(flow:isCurrent:)`: keep the card (it reads `flow.overseer`; `OverseerContactPicker`'s callback calls `flow.chooseOverseer(OverseerChoice(...))`), keep the contacts note. Below the card, when `flow.greetingPreview` is non-nil, `OnboardingGreetingBubble` with `.transition(.move(edge: .bottom).combined(with: .opacity))` (opacity only when Reduce Motion is on) and `.motion(Motion.presence, value: flow.greetingPreview)`. Remove the explanation's greeting sentence (done by the new string). Keep `OverseerContactPicker` in a `.background`.
- `OnboardingView(onComplete:)`: owns `@State private var flow = OnboardingFlow()`.
  - Layout: a `ZStack` of the three pages inside `.safeAreaBar(edge: .top) { OnboardingTopBar(...) }` and `.safeAreaBar(edge: .bottom) { OnboardingStepBar(...) }`, on `Color(.systemGroupedBackground).ignoresSafeArea()`. Each page gets `.visualEffect { [index = step.rawValue, current = flow.step.rawValue, reduce = reduceMotion] content, proxy in content.offset(x: reduce ? 0 : CGFloat(index - current) * proxy.size.width).opacity(index == current ? 1 : 0) }`, `.accessibilityHidden(step != flow.step)`, `.allowsHitTesting(step == flow.step)`; the whole ZStack uses `.motion(Motion.presence, value: flow.step)`. The pages' `isCurrent` is `step == flow.step`. With Reduce Motion the opacity change is the crossfade.
  - Bottom button title: `flow.isLastStep ? "splash.action.complete" : "onboarding.action.continue"`; `isEnabled: flow.canContinue`; action `flow.advance()`. Top bar back action `flow.back()`; `canGoBack`, progress `flow.step.setupNumber`.
  - `.onChange(of: flow.step) { AccessibilityNotification.ScreenChanged().post() }` so VoiceOver moves to the new page.
  - `.onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in flow.refreshFromDefaults() }`.
  - Finish: `.sensoryFeedback(.success, trigger: flow.isFinishing) { _, new in new }` and `.task(id: flow.isFinishing) { guard flow.isFinishing else { return }; try? await Task.sleep(for: .milliseconds(350)); onComplete() }`.
  - `.interactiveDismissDisabled(true)`.
- `Hugo/App/AppRootView.swift:164`: change `.sheet(isPresented: $needsOnboarding)` to `.fullScreenCover(isPresented: $needsOnboarding)`; nothing else.

Check the owner's requirement for the iPad column: top bar, page content and bottom bar each use `.readableContentWidth()`, so on iPad they share one centered column.

### Step 6: Compile and look

Run `Scripts/verify.sh --verbose` once to get a compile. Fix warnings. Do not run the simulator unless a STOP condition needs it. Check by reading the code: no page uses `@AppStorage`; nothing references `onboarding.action.skip`; no `NavigationStack` remains in `OnboardingView`.

### Step 7: The help article

1. `HelpArticle`: add `case catchUpEarlierMonths = "CatchUpEarlierMonths"`; `title` with `LocalizedStringResource("help.article.catchUpEarlierMonths", defaultValue: "Catching up on earlier months", comment: "Help menu item and article title: adding entries for months before the user installed Hugo.")`; `systemImage` `"calendar.badge.plus"`; add it to `HelpArticle.year` (`[.targetThisMonth, .fieldServiceAndCredit, .catchUpEarlierMonths]`). Update `HelpArticleTests.screensListTheAgreedArticles` to the new `year` list.
2. Write `Hugo/Resources/Markdown/Help/Base.lproj/CatchUpEarlierMonths.md` and the same in `da.lproj`. Follow the style of `TargetThisMonth.md` (a `# Title`, `##` sections, short paragraphs and lists). English content: title "Catching up on earlier months"; intro: if you started using Hugo partway through the theocratic year, which starts on September 1, the months before you started are empty and your goal progress looks behind; a section "How to catch up" with steps (open the Overview or tap the add button; choose the date in the earlier month; enter that month's hours in one entry; repeat for each earlier month; the Service Year tab then counts them toward your goal); a section "Good to know" (one entry per month is enough; use a Field Service category; entries for months you have already reported only change the totals in Hugo, they do not resubmit anything). Before writing, open `Hugo/Features/Entries/Screens/AddEntryView.swift` and the Service Year screens to make sure every named control exists (the Add Entry form has a date picker "entry.date.label" and a duration input) and use the app's real labels from `Localizable.xcstrings` (Danish too). Danish file: matching translation using the terms of `FieldServiceAndCredit.md` (Forkyndelse, registrering, gruppetjener, teokratisk år; read the existing Danish article for tone).

Verify: `Scripts/test-quick.sh HugoTests/HelpArticleTests` and `HugoTests/HelpDocumentParserTests` pass.

### Step 8: CODEMAP, gate and commit

1. `CODEMAP.md`, "Features/Onboarding": rewrite to: first-launch flow in a full-screen cover. `OnboardingView` (Screens) is one container with fixed top and bottom bars; the three pages `OnboardingWelcomePage`, `OnboardingPublisherStatusPage`, `OnboardingOverseerPage` (Screens) are content only. `OnboardingFlow` (State) holds the step, the settings it writes and the persisted changed steps. `OnboardingStep`, `OnboardingGoalFigure`, `OnboardingCatchUp`, `OnboardingGreeting` (Domain). `OnboardingPageLayout`, `OnboardingTopBar`, `OnboardingProgressBar`, `OnboardingStepBar`, `OnboardingHeroSymbol`, `OnboardingGoalFigureView`, `OnboardingGreetingBubble`, `OnboardingNote`, `OnboardingFeatureRow` (Views). Also add the new help article to the Features/Help article list, and the task-to-file row "Change the onboarding steps" if the table has a fitting place.
2. Run `Scripts/verify.sh`; it must exit 0.
3. Commit on `main` with `feat(onboarding): one full-screen container with fixed bars, hero symbols, goal figure and greeting preview` (code, strings, help files, CODEMAP). Update the README row to DONE with the commit and commit it as `docs(plans): mark plan 181 done`.

## Test plan

Automated (all in the steps above): step order and previous; hero symbols exist; goal figure for all three statuses; catch-up note by month and status with a fixed calendar; greeting rendering with a fixed locale and date; flow advance/back/canContinue/finish; changed steps persist across a new flow and clear on finish; the new key is not synced; help article lists and parsing.

## Done criteria

- `Scripts/verify.sh` exits 0.
- No code or string refers to `onboarding.action.skip`; `OnboardingStepBar` has no skip.
- `grep -rn "AppStorage" Hugo/Features/Onboarding` prints nothing.
- `grep -n "onboardingChangedSteps" Hugo/Features/Settings/Domain/SyncedSettings.swift` prints nothing.
- `AppRootView` uses `.fullScreenCover` for onboarding.
- New strings have `en` and `da`; `CODEMAP.md` updated.

## STOP conditions

- The drift check shows changes you cannot reconcile.
- Draw On cannot be made to compile (see step 4).
- `ReportComposer.render` no longer matches the excerpt above.
- `Scripts/verify.sh` fails twice on the same error after you fixed it.

## Owner checks

On the iPhone (Mona), after installing a TestFlight or Hugo Dev build (remember Xcode installs move the TestFlight app to the Development CloudKit environment):

1. Walk through in English and in Danish. The top bar and the bottom button must not move between steps; only the content slides. Back chevron and the progress bar fill with a little spring; none on the welcome page.
2. Largest text size: the page scrolls, the bars stay usable, the goal figure and bubble fit.
3. VoiceOver: order is back button and progress ("Step 1 of 2"), title, content, button; focus moves to the new page after Continue.
4. Reduce Motion on: pages crossfade, symbols are drawn, nothing slides.
5. Status page: picking a status buzzes lightly and does not advance; the goal figure changes with a number animation; the overseer page shows the greeting bubble after a contact is picked; "Let's Get Started" buzzes and closes.
6. A second device with settings already in iCloud: every page shows, the iCloud note shows on pages whose setting was filled in.
7. Quit the app after picking a status, reopen: the status page must not say "filled in from your other devices".
8. A mid-year date (set the device date to February): the note and the help link appear for Regular Pioneer, not for the other two; in September they do not appear.
9. iPad: content stays in a centered column.

## Maintenance notes

- Adding a step means a new `OnboardingStep` case, a page in the container's `ZStack`, and a hero symbol.
- `onboardingChangedSteps` is device-only on purpose. Never add it to `SyncedSettings.keys`.

## Revision 1 (2026-12-11)

> **Drift check for this revision**: `git diff --stat 98eea49..HEAD -- Hugo/Features/Onboarding HugoTests/Features/Onboarding Hugo/Features/Help HugoTests/Features/Help Hugo/Resources/Markdown/Help Hugo/DesignSystem/Components/MarkedProgressBar.swift`
> Expected: no output (only this plan file changed). Otherwise compare with the code below; on a mismatch, STOP.

Owner feedback after trying the build on the iPhone. Four changes, all inside the scope of the original plan. No schema change.

### R1. Overseer page: say the greeting can be changed later

`Views/OnboardingGreetingBubble.swift`: add a third input `footnote: LocalizedStringKey` and show it below the bubble, `.font(.footnote)`, `.foregroundStyle(.secondary)`, leading aligned, `.fixedSize(horizontal: false, vertical: true)`. It stays inside the bubble view's combined accessibility element. `OnboardingOverseerPage` passes `"onboarding.overseer.greetingFootnote"`. Update the preview.

New string (with a `comment`):

| Key | English | Danish |
|---|---|---|
| `onboarding.overseer.greetingFootnote` | You can change this greeting later in Settings under Report. | Du kan ændre hilsenen senere under Rapport i Indstillinger. |

### R2. Status page: the goal figure goes above the status cards

`Screens/OnboardingPublisherStatusPage.swift`: the content order becomes goal figure, then the status cards. The figure must not make the cards jump when the first status is picked or when the status changes:

- `Views/OnboardingGoalFigureView.swift` always reserves the height of its tallest layout (the two-line yearly layout). Do it with a `ZStack(alignment: .topLeading)` whose first child is the two-line layout for a fixed 50/600 figure with `.hidden()` and `.accessibilityHidden(true)`, and whose second child is the real content.
- `OnboardingGoalFigure` gets a way to say "no status chosen yet": change `init(status:)` so the page can pass nil, and add `let hasStatus: Bool` (false for a nil status). When `hasStatus` is false the view shows `Text("onboarding.publisherStatus.goalPrompt")` in `.title3`, `.secondary`, instead of the figure. A chosen status with no goal still shows `publisher.status.goal.description.none`.
- The page always shows the figure view (drop the `if !flow.publisherStatus.isEmpty`). Keep `.contentTransition(.numericText())` on the numbers.
- Update `OnboardingGoalFigureTests` for `hasStatus` (nil status false, each real status true).

New string:

| Key | English | Danish |
|---|---|---|
| `onboarding.publisherStatus.goalPrompt` | Pick your status to see your goal. | Vælg din status for at se dit mål. |

### R3. Remove the mid-year note and its help article

Entries are capped at 24 hours (`AddEntryView.maxDuration`), so "one entry per month" is impossible advice. A proper way to fill in earlier months will be its own plan. Remove everything plan 181 added for the note:

- `OnboardingPublisherStatusPage`: the note, the learn-more button, `presentedHelp` and its `.sheet`, and the `.motion` on `showsCatchUpNote`.
- `OnboardingFlow.showsCatchUpNote`, and its tests in `OnboardingFlowTests`.
- `Domain/OnboardingCatchUp.swift` and `HugoTests/Features/Onboarding/Domain/OnboardingCatchUpTests.swift` (delete both files).
- `HelpArticle.catchUpEarlierMonths` (case, title, symbol, and its entry in `HelpArticle.year`, which goes back to `[.targetThisMonth, .fieldServiceAndCredit]`), and the matching line in `HelpArticleTests.screensListTheAgreedArticles`.
- `Hugo/Resources/Markdown/Help/Base.lproj/CatchUpEarlierMonths.md` and `da.lproj/CatchUpEarlierMonths.md` (delete).
- Strings `onboarding.catchUp.note`, `onboarding.catchUp.learnMore`, `help.article.catchUpEarlierMonths`.
- `CODEMAP.md`: drop `OnboardingCatchUp` and the help article.

Check afterwards: `grep -rn "catchUp\|CatchUp" Hugo HugoTests CODEMAP.md` prints nothing.

### R4. Progress bar fill: reuse `MarkedProgressBar`

The custom fill scales a capsule from zero width. While it is narrower than it is tall it can't be fully rounded and draws outside the track. `MarkedProgressBar` (`Hugo/DesignSystem/Components/MarkedProgressBar.swift`) already solves this: its fill is clipped to the track and starts left of it (`MarkedProgressBarGeometry.fillCapsuleOrigin`), so it is round from the first frame, and it animates with `Motion.progress` and honors Reduce Motion itself.

`Views/OnboardingProgressBar.swift`: each segment becomes `MarkedProgressBar(filled: (current ?? 0) >= number ? 1 : 0)`. Remove the two `Capsule`s, the `scaleEffect`, the fixed 6 pt height and the outer `.motion(Motion.progress, value: current)`. The segments take `MarkedProgressBar`'s height (`HugoLayout.Size.goalTrackHeight`, the same as the goal bars elsewhere in the app). Keep the `HStack` spacing and the bar's accessibility element and label exactly as they are. Do not change `MarkedProgressBar`.

### Revision 1 verify and commit

1. `Scripts/test-quick.sh HugoTests/OnboardingFlowTests`, `HugoTests/OnboardingGoalFigureTests` and `HugoTests/HelpArticleTests` pass.
2. `Scripts/verify.sh` exits 0.
3. Commit on `main`: `fix(onboarding): goal figure above the statuses, greeting footnote, rounded progress fill, no mid-year note`.

Owner checks for this revision (on the iPhone): the goal figure sits above the cards and nothing jumps when picking or changing a status; the greeting footnote shows below the bubble; the progress fill is round from the first frame when moving from the welcome page to step 1 and from step 1 to step 2.
