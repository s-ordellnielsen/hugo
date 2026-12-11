# Plan 180: Add rounding example pills and a credit limit explainer to the help articles

> **Executor instructions**: Follow this plan step by step. Run every verification command and confirm the expected result before moving to the next step. If anything in "STOP conditions" occurs, stop and report. When done, update the status row for this plan in `plans/README.md` unless a reviewer dispatched you and told you they maintain the index.
>
> **Tier**: Large (the Help feature now uses domain types from Reports, Service Year and PublisherStatus). Runs on the Haiku `plan-executor`, then a review of the full diff.
>
> **Drift check (run first)**: `git diff --stat 4309cb7..HEAD -- Hugo/Features/Help Hugo/Resources/Markdown/Help HugoTests/Features/Help`
> If any of these changed, compare the excerpts below with the live code first; on a mismatch, STOP.

## Status

- **Priority**: P2
- **Effort**: M + owner
- **Risk**: LOW (Help feature, two Markdown files per language, strings; no schema or CloudKit change)
- **Depends on**: plans/179-help-pages-own-markdown-renderer.md (DONE)
- **Category**: ui
- **Planned at**: commit `4309cb7`, 2026-12-10
- **Issue**: [SLN-357](https://linear.app/sebastianln/issue/SLN-357)
- **Result**: DONE in 3063894, 2026-12-10, owner check passed on the iPhone (spacing follow-up in 6f59533). Deviation: swift-markdown 0.9.0 needs `parseNameValueArguments(parseErrors:)`.

## Why this matters

Plan 179 gave the help pages Hugo's own renderer so articles can hold custom blocks. This plan adds the first two, written in the Markdown files as short directives. A small static "example pill" shows each rounding rule's example, and a "Try it" card in the Field Service and Credit article lets the reader move two steppers and see what counts toward the goal. Both take their numbers from the app's real logic (`ReportingLineCalculator`, `YearlyGoalRule`), so the articles cannot drift from the app.

The owner tried interactive mockups on the phone on 2026-12-10 and decided: no interactive rounding demo, no target calculator, keep the credit limit card, add the pills. Mockups: pills https://claude.ai/artifact/QUVuDEdiwkmBNsT5NhCksY (images 1-2), credit card https://claude.ai/artifact/Ss1H4Aa2oicq3k5aGtYi7w (images 3 and 5). One fix from the mockup: the two row symbols were not aligned, so they go in a fixed-width column.

## Current state

- `Hugo/Features/Help/Domain/HelpDocument.swift`: `HelpDocument`, `HelpSection`, `HelpBlock` (cases `paragraph`, `subheading`, `list`, `quote`, `alert`, `divider`; each carries `id: Int`, and `var id` switches over all cases), `HelpListItem`, `HelpAlertKind`. All `nonisolated`, `Sendable`.
- `Hugo/Features/Help/Domain/HelpDocumentParser.swift`: `parse(_ markdown:)` calls `Document(parsing: markdown)` and a private `Builder` struct. `block(_ markup:)` switches on markup type; `default:` returns a paragraph with the plain text. Lesson from plan 179: `quote.children.first` did not return the first child; use `child(at: 0)`.
- `Hugo/Features/Help/Views/HelpDocumentView.swift`: private `HelpBlockView` switches over `HelpBlock`; `HelpBlocksView`, `HelpParagraphView`, etc. `Hugo/Features/Help/Views/HelpCallout.swift`: `HelpCallout(kind: nil) { content }` draws the card (full width, `roomy` padding, `Color(.secondarySystemGroupedBackground)` in `.rect(cornerRadius: HugoLayout.CornerRadius.compactCard)`) and uses `@ScaledMetric(relativeTo: .title3) private var symbolWidth = HugoLayout.Size.labelReservedIconWidth`.
- Tests: `HugoTests/Features/Help/Domain/HelpDocumentParserTests.swift` (Swift Testing, `struct HelpDocumentParserTests`, helpers `allBlocks(in:)`, `flatten(_:)` with a `default:` case, `plain(_:)`; `everyBundledArticleParses` reads files from `Bundle.main`). A test that read files through `#filePath` hung in the simulator: tests that need Markdown files read them from `Bundle.main` only.
- Markdown: `Hugo/Resources/Markdown/Help/{Base,da}.lproj/RoundingRule.md` has three sentences, one under each of `## Round up`, `## Round down`, `## Transfer to next month` (Danish: `## Rund op`, `## Rund ned`, `## Overfør til næste måned`), each starting "For example, **1 hour and 30 minutes** is submitted as ..." (Danish "For eksempel indsendes **1 time og 30 minutter** som ..."). `FieldServiceAndCredit.md` (both languages) has `### An example` / `### Et eksempel` followed by one paragraph, then `## School credit` / `## Timer fra skoler`.
- Real logic to reuse:
  - `ReportingLineCalculator.compute(_ line: ReportingLine, rule: RoundingRule?) -> ReportingLineResult` (`Hugo/Features/Reports/Domain/ReportingLineCalculator.swift`). `ReportingLine` has the memberwise init `ReportingLine(id:type:name:iconName:actualSeconds:carriedInSeconds:carriedInFrom:)` with `type: TrackerType` (`.main`). `ReportingLineResult` has `submittedHours: Int` and `disposition: RemainderDisposition` (cases `.none`, `.undecided`, `.roundedUp(seconds:)`, `.roundedDown(seconds:)`, `.transferred(seconds:)`).
  - `RoundingRule` (`Hugo/Domain/RoundingRule.swift`): `String` raw values `up`, `down`, `transfer`.
  - `PublisherStatus.status(for: "regular-pioneer")?.yearlyGoalRule` gives a `YearlyGoalRule` (`monthlyGoalSeconds` 50 h, `separateAllowanceSeconds` 5 h). `YearlyGoalRule.creditedSeconds(main:separate:)` returns the counted time.
  - `ServiceDurationFormatter` (`Hugo/Domain/ServiceDurationFormatter.swift`): `hoursString(from:locale:)` gives "1 hour, 30 min" (Danish "1 time, 30 min") and `accessibilityString(from:locale:)` gives the spoken "1 hour, 30 minutes". This is the app's duration formatter; do not hand-roll another.
  - `CategoryKindFact.systemImage(for: .main)` is `figure.walk` and `.separate` is `hammer` (`Hugo/Features/Categories/Domain/CategoryKindFact.swift`): the symbols Hugo already uses for Field Service and Credit categories.
  - `MarkedProgressBar(filled:extended:marker:trackColor:markerLabel:)` in `Hugo/DesignSystem/Components/MarkedProgressBar.swift`; it hides itself from VoiceOver, so callers carry the information in text. Example use: `Hugo/Features/Planner/Views/PlannerTargetPreviewView.swift` (`trackColor: .hugoLightTrack`).
  - Existing string "Counted toward goal" / "Tæller med mod målet": key `year.header.counted.label` in `Hugo/Resources/Localizable.xcstrings`. Reuse it with `Text("year.header.counted.label")`.
  - Tokens: `HugoLayout.Spacing` (`tight` 4, `compact` 8, `regular` 12, `roomy` 20), `HugoLayout.CornerRadius.compactCard` (24), `HugoLayout.Size.labelReservedIconWidth` (24), `HugoLayout.Typography.eyebrowTracking` (1.5), `Motion.value`, the `.motion(_:value:)` modifier in `Hugo/DesignSystem/Motion/Motion.swift` (honors Reduce Motion).
- Vocabulary from `CONTEXT.md` (use in names and comments): "Credit category" ("Godtgørelse"), "Field Service category" ("Forkyndelse"), "Credit allowance" (5 hours for a regular pioneer), "Counted time" shown as "Counted toward goal" / "Tæller med mod målet", "Rounding rule", "Reporting line", "Transfer". No new domain term is needed; do not edit `CONTEXT.md`. The new blocks are help-screen parts, not domain concepts.

## Rules from the SwiftUI and Swift guidance (apply while writing)

- New types in `Domain/` are `nonisolated struct`/`enum` and `Sendable`; no views, no `ModelContext`. The project uses main-actor default isolation, so `nonisolated` must be written explicitly on every Domain type.
- Views stay visual. The arithmetic goes in the Domain value types; the view holds the two stepper numbers in `@State` (two `Int`s, no `@Observable`). Do not use `ObservableObject`, `@Published`, `@StateObject`, `@ObservedObject`, `DispatchQueue.main.async`.
- Pass only the values a view reads: `HelpRoundingExampleView` takes `rule` and `minutes`, not the whole block.
- Localization: user-facing text in views is `Text("key")` (a `LocalizedStringKey`) or `Text(LocalizedStringResource(...))`. Use `LocalizedStringResource("key", defaultValue: "text \(arg)", comment: "...")` for strings with arguments, as `PublisherStatus.goalDescription` does. Every string needs a translator comment. Use `.leading`/`.trailing`, never `.left`/`.right`. Never use `String(format:)` for UI text.
- Dates, numbers and durations come from format styles or `ServiceDurationFormatter`; pass `@Environment(\.locale)` into `ServiceDurationFormatter` calls so previews and Danish work.
- Do not wrap views in `AnyView`. Use a ternary for conditional modifiers. `ForEach` over a fixed set uses stable ids (`id: \.self` on an enum or a literal array is fine here).
- Use `.monospacedDigit()` for changing numbers, `.contentTransition(.numericText())` with an animation from `Motion.value` (through `.motion(Motion.value, value:)`).
- Add `#Preview` for each new view (see the preview in `HelpDocumentView.swift`).
- Swift Testing: `import Testing`, `@Test`, `#expect`, `struct` suites; use `@Test(arguments:)` for the same check over many inputs. 4-space indentation; tabs fail lint.

## Commands you will need

| Purpose | Command | Expected on success |
|---|---|---|
| One suite | `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests` (add other suite names after it) | all pass |
| Full gate | `Scripts/verify.sh` | exit 0 |
| Format | `swift-format format -i <file>` (the pre-commit hook also formats staged Swift) | exit 0 |

## Scope

**In scope**:
- `Hugo/Features/Help/Domain/HelpDocument.swift` (new `HelpBlock` case)
- `Hugo/Features/Help/Domain/HelpExample.swift` (create)
- `Hugo/Features/Help/Domain/HelpRoundingExample.swift` (create)
- `Hugo/Features/Help/Domain/HelpCreditLimitExample.swift` (create)
- `Hugo/Features/Help/Domain/HelpDocumentParser.swift`
- `Hugo/Features/Help/Views/HelpDocumentView.swift`
- `Hugo/Features/Help/Views/HelpRoundingExampleView.swift` (create)
- `Hugo/Features/Help/Views/HelpCreditLimitExampleView.swift` (create)
- `Hugo/Resources/Markdown/Help/Base.lproj/RoundingRule.md`, `da.lproj/RoundingRule.md`, `Base.lproj/FieldServiceAndCredit.md`, `da.lproj/FieldServiceAndCredit.md`
- `Hugo/Resources/Localizable.xcstrings` (new keys only)
- `HugoTests/Features/Help/Domain/HelpDocumentParserTests.swift`, `HelpRoundingExampleTests.swift` (create), `HelpCreditLimitExampleTests.swift` (create)
- `CODEMAP.md`, `plans/README.md`

**Out of scope**:
- An interactive rounding demo and a target calculator (the owner dropped both).
- `TargetThisMonth.md` and the Legal files. Links between articles.
- `ReportingLineCalculator`, `YearlyGoalRule`, `MarkedProgressBar`, `HelpCallout` (use them as they are; if one must change, STOP).
- `CONTEXT.md`, schema files, `Hugo.xcodeproj` (the project uses file-system synchronized groups; new files in existing folders need no project edit. If a new file is not picked up by the build, STOP).

## Git workflow

- Work on `main`. One commit for the code, message style as in `git log`: `feat(help): rounding example pills and a credit limit card in help articles`. Do not push. Do not commit the plan index row; the reviewer handles it.

## Steps

### Step 1: Model the directives (Domain)

Create `Hugo/Features/Help/Domain/HelpExample.swift`:

```swift
/// A custom block an article asks for with a Markdown directive.
nonisolated enum HelpExample: Sendable, Equatable {
    /// `@RoundingExample(rule: up, minutes: 90)`
    case rounding(rule: RoundingRule, minutes: Int)
    /// `@CreditLimitExample`
    case creditLimit
}
```

In `HelpDocument.swift` add to `HelpBlock` the case `case example(id: Int, example: HelpExample)` and add `.example(let id, _)` to the id-returning pattern list in `var id`.

**Verify**: build fails only where `HelpBlockView` switches (fixed in Step 5). Do not run the build yet.

### Step 2: Parse directives

In `HelpDocumentParser.parse` change to `Document(parsing: markdown, options: .parseBlockDirectives)`. In `Builder.block(_:)` add, before `default:`:

```swift
case let directive as BlockDirective:
    return exampleBlock(directive)
```

and add the method:

```swift
private mutating func exampleBlock(_ directive: BlockDirective) -> HelpBlock? {
    var arguments: [String: String] = [:]
    for argument in directive.argumentText.parseNameValueArguments() {
        arguments[argument.name] = arguments[argument.name] ?? argument.value
    }
    let example: HelpExample
    switch directive.name {
    case "CreditLimitExample":
        example = .creditLimit
    case "RoundingExample":
        guard
            let rule = arguments["rule"].flatMap(RoundingRule.init(rawValue:)),
            let minutes = arguments["minutes"].flatMap({ Int($0) }),
            (1...600).contains(minutes)
        else { return nil }
        example = .rounding(rule: rule, minutes: minutes)
    default:
        return nil
    }
    return .example(id: makeID(), example: example)
}
```

An unknown directive name or invalid arguments returns nil, so nothing renders and nothing crashes. `block(_:)` is `mutating` already. If the swift-markdown 0.9.0 API differs (for example `parseNameValueArguments` is spelled differently or needs parameters), look it up in the package sources under DerivedData (`find ~/Library/Developer/Xcode/DerivedData -path "*swift-markdown*" -name "DirectiveArgument*.swift"`) and adapt; keep the behavior above. If unquoted values like `rule: up` do not parse in a test, write the values quoted in the Markdown and the tests (`rule: "up"`); the parser then gets the unquoted value from `argument.value`. Use whichever form passes and use it consistently in Steps 6 and 8 and CODEMAP.

Write the parser tests first (Step 7 list, parser part), run them, then continue.

**Verify**: `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests` is not runnable until Step 5 compiles; run it after Step 5.

### Step 3: Domain value types for the numbers

Create `Hugo/Features/Help/Domain/HelpRoundingExample.swift`:

```swift
import Foundation

/// The numbers in a rounding example, computed by the same calculator the
/// Submit Report screen uses so the article cannot drift from the app.
nonisolated struct HelpRoundingExample: Equatable, Sendable {
    let rule: RoundingRule
    let loggedSeconds: TimeInterval
    /// The whole hours submitted on the Field Service line.
    let submittedHours: Int
    /// The remainder moved to next month; nil unless the rule is transfer and there is a remainder.
    let transferredSeconds: TimeInterval?

    init(rule: RoundingRule, minutes: Int) {
        let line = ReportingLine(
            id: "", type: .main, name: "", iconName: "figure.walk",
            actualSeconds: TimeInterval(minutes * 60), carriedInSeconds: 0, carriedInFrom: [])
        let result = ReportingLineCalculator.compute(line, rule: rule)
        self.rule = rule
        self.loggedSeconds = line.actualSeconds
        self.submittedHours = result.submittedHours
        if case .transferred(let seconds) = result.disposition {
            self.transferredSeconds = seconds
        } else {
            self.transferredSeconds = nil
        }
    }

    var submittedSeconds: TimeInterval { TimeInterval(submittedHours) * 3_600 }
}
```

Create `Hugo/Features/Help/Domain/HelpCreditLimitExample.swift`:

```swift
import Foundation

/// The arithmetic of the "Try it" card: what counts toward the goal for one
/// month of Field Service and Credit-category hours. The rule comes from the
/// regular pioneer status, so no number is written here.
nonisolated struct HelpCreditLimitExample: Equatable, Sendable {
    var rule: YearlyGoalRule
    var fieldServiceHours: Int
    var creditHours: Int

    /// The rule for a regular pioneer (50 hours plus a 5 hour Credit allowance); nil if the status table lost it.
    static var regularPioneerRule: YearlyGoalRule? {
        PublisherStatus.status(for: "regular-pioneer")?.yearlyGoalRule
    }

    var fieldServiceSeconds: TimeInterval { TimeInterval(fieldServiceHours) * 3_600 }
    var creditSeconds: TimeInterval { TimeInterval(creditHours) * 3_600 }
    /// Everything sent on the report.
    var sentSeconds: TimeInterval { fieldServiceSeconds + creditSeconds }
    /// Counted toward the yearly goal.
    var countedSeconds: TimeInterval { rule.creditedSeconds(main: fieldServiceSeconds, separate: creditSeconds) }
    /// Sent on the report but not counted.
    var onlyReportedSeconds: TimeInterval { sentSeconds - countedSeconds }
    /// Where counting stops: the monthly goal plus the Credit allowance.
    var limitSeconds: TimeInterval { rule.monthlyGoalSeconds + rule.separateAllowanceSeconds }
    /// The bar's full width: the larger of sent time and the limit, plus 10 percent.
    var scaleSeconds: TimeInterval { max(sentSeconds, limitSeconds) * 1.1 }

    var countedFraction: Double { fraction(countedSeconds) }
    var sentFraction: Double { fraction(sentSeconds) }
    var limitFraction: Double { fraction(limitSeconds) }

    private func fraction(_ seconds: TimeInterval) -> Double {
        scaleSeconds > 0 ? seconds / scaleSeconds : 0
    }
}
```

`PublisherStatus` and `YearlyGoalRule` are `nonisolated`; the reference from a `nonisolated` static is fine. If the compiler reports isolation errors, STOP and report.

**Verify**: after Step 5, the tests in Step 7 pass.

### Step 4: The two views

Create `Hugo/Features/Help/Views/HelpRoundingExampleView.swift`: `struct HelpRoundingExampleView: View` with `let rule: RoundingRule`, `let minutes: Int`, `@Environment(\.locale) private var locale`. Build `let example = HelpRoundingExample(rule: rule, minutes: minutes)` inside `body` (cheap). Layout, as in the owner's mockup:

- Texts: `before = ServiceDurationFormatter.hoursString(from: example.loggedSeconds, locale: locale)`, `after = ServiceDurationFormatter.hoursString(from: example.submittedSeconds, locale: locale)`, and when `transferredSeconds` is non-nil `note = Text(LocalizedStringResource("help.example.rounding.transferNote", defaultValue: "+ \(transferred) next month", comment: "..."))` where `transferred` is `hoursString` of the transferred seconds.
- Content row: `Text(before).foregroundStyle(.secondary)`, `Image(systemName: "arrow.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)`, `Text(after).fontWeight(.semibold)`, then (transfer only) `note.font(.footnote).foregroundStyle(.secondary)`. All `.monospacedDigit()`. Spacing `HugoLayout.Spacing.compact`.
- Pill: `.padding(.vertical, HugoLayout.Spacing.compact)`, `.padding(.horizontal, HugoLayout.Spacing.regular)`, `.background(Color(.tertiarySystemFill), in: .capsule)`. Use `ViewThatFits(in: .horizontal)` with the row first and a `VStack(alignment: .leading, spacing: HugoLayout.Spacing.tight)` version second (with `.background(Color(.tertiarySystemFill), in: .rect(cornerRadius: HugoLayout.CornerRadius.compactCard))`) so it does not break at large text sizes. Wrap in `.frame(maxWidth: .infinity, alignment: .leading)`.
- VoiceOver: `.accessibilityElement(children: .ignore)` then `.accessibilityLabel(...)`: for rules without a transfer note `LocalizedStringResource("help.example.rounding.a11y", defaultValue: "\(spokenBefore) becomes \(spokenAfter)", comment: "...")`; with a transfer note `LocalizedStringResource("help.example.rounding.transfer.a11y", defaultValue: "\(spokenBefore) becomes \(spokenAfter), and \(spokenTransferred) moves to next month", comment: "...")`. The spoken parts come from `ServiceDurationFormatter.accessibilityString(from:locale:)` ("1 hour, 30 minutes"). Use `Text(resource)` for `.accessibilityLabel`.
- Previews: the three rules at 90 minutes plus transfer at 60 minutes, and a Danish and an `.accessibility3` preview (`.environment(\.locale, Locale(identifier: "da"))`, `.dynamicTypeSize(.accessibility3)`).

Create `Hugo/Features/Help/Views/HelpCreditLimitExampleView.swift`: `struct HelpCreditLimitExampleView: View`.

- State: `@State private var fieldServiceHours = 45`, `@State private var creditHours = 15`; `@Environment(\.locale) private var locale`; `@ScaledMetric(relativeTo: .body) private var symbolWidth = HugoLayout.Size.labelReservedIconWidth`.
- `body`: `if let rule = HelpCreditLimitExample.regularPioneerRule { content(HelpCreditLimitExample(rule: rule, fieldServiceHours: fieldServiceHours, creditHours: creditHours)) }`. Put the card in a private method or private subview taking the example value (no logic in `body`).
- Card: `HelpCallout { VStack(alignment: .leading, spacing: HugoLayout.Spacing.regular) { ... } }` (kind nil gives the secondary grouped background, `compactCard` radius and `roomy` padding). Inside, top to bottom:
  1. Eyebrow: `Text("help.example.credit.eyebrow")` with `.font(.caption.weight(.semibold))`, `.textCase(.uppercase)`, `.tracking(HugoLayout.Typography.eyebrowTracking)`, `.foregroundStyle(.secondary)`, `.accessibilityAddTraits(.isHeader)`. Strings: "Try it" / "Prøv selv".
  2. Two stepper rows through one private subview `HelpHoursStepperRow(symbol:name:hours:symbolWidth:)` with `@Binding var hours: Int`: `Stepper(value: $hours, in: 0...100, step: 1) { HStack(spacing: HugoLayout.Spacing.regular) { Image(systemName: symbol).foregroundStyle(.secondary).frame(width: symbolWidth).accessibilityHidden(true); Text(name); Spacer(minLength: HugoLayout.Spacing.compact); Text(valueText).monospacedDigit().foregroundStyle(.secondary).contentTransition(.numericText()).accessibilityHidden(true) } }` then `.accessibilityLabel(name)` and `.accessibilityValue(valueText)`. `valueText = ServiceDurationFormatter.hoursString(from: TimeInterval(hours) * 3_600, locale: locale)`. Symbols: `CategoryKindFact.systemImage(for: .main)` and `.systemImage(for: .separate)`. Names: `Text("help.example.credit.fieldService")` ("Field Service" / "Forkyndelse") and the Credit category's example name `Text(verbatim: "LDC")`.
  3. `MarkedProgressBar(filled: example.countedFraction, extended: example.sentFraction, marker: example.limitFraction, trackColor: .hugoLightTrack) { Text(LocalizedStringResource("help.example.credit.limit", defaultValue: "Limit: \(limitText)", comment: "...")).font(.caption) }` where `limitText` is the formatted `limitSeconds` (so "Limit: 55 hours"). Danish "Grænse: %@".
  4. A `VStack(spacing: HugoLayout.Spacing.compact)` of three rows separated by `Divider()`: `Text("year.header.counted.label")` with its value in `.fontWeight(.semibold)` (label and value); `Text("help.example.credit.onlyReported")` ("Only on your report" / "Kun på din rapport"); `Text("help.example.credit.sent")` ("Sent on your report" / "Sendt på din rapport"). Each row is `HStack { label; Spacer(); value.monospacedDigit().contentTransition(.numericText()) }` with `.accessibilityElement(children: .combine)`; values are `hoursString` of `countedSeconds`, `onlyReportedSeconds`, `sentSeconds`.
  5. On the content `VStack`: `.motion(Motion.value, value: example)` so number changes animate (the `.motion` modifier already respects Reduce Motion).
- Previews: default, dark (`.preferredColorScheme(.dark)`), Danish, and `.dynamicTypeSize(.accessibility3)`, each inside `ScrollView { ... .padding() }` on `Color(.systemGroupedBackground)`.

**Verify**: after Step 5, `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests` builds and passes.

### Step 5: Render the new block

In `HelpDocumentView.swift`, `HelpBlockView.body` add:

```swift
case .example(_, let example):
    switch example {
    case .rounding(let rule, let minutes):
        HelpRoundingExampleView(rule: rule, minutes: minutes)
    case .creditLimit:
        HelpCreditLimitExampleView()
    }
```

Also extend the `#Preview` sample Markdown in that file with `@RoundingExample(rule: up, minutes: 90)` and `@CreditLimitExample` on their own lines (use the quoted form there if Step 2 chose quotes).

**Verify**: `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests` → builds, existing tests pass.

### Step 6: Markdown

A directive sits on its own line with a blank line before and after.

`Hugo/Resources/Markdown/Help/Base.lproj/RoundingRule.md` and `da.lproj/RoundingRule.md`: replace each of the three "For example ..." / "For eksempel ..." sentences with, in order, under Round up, Round down, Transfer:

```
@RoundingExample(rule: up, minutes: 90)
@RoundingExample(rule: down, minutes: 90)
@RoundingExample(rule: transfer, minutes: 90)
```

(one per section, each alone as its paragraph). Keep all other wording in both languages, including the explanation sentence above each example.

`FieldServiceAndCredit.md` (both languages): add `@CreditLimitExample` as its own paragraph directly after the "### An example" / "### Et eksempel" paragraph, before `## School credit` / `## Timer fra skoler`. Keep the example paragraph.

**Verify**: `grep -c "@RoundingExample" Hugo/Resources/Markdown/Help/*.lproj/RoundingRule.md` → `3` for each file; `grep -c "@CreditLimitExample" Hugo/Resources/Markdown/Help/*.lproj/FieldServiceAndCredit.md` → `1` for each; `grep -c "For example\|For eksempel" Hugo/Resources/Markdown/Help/*.lproj/RoundingRule.md` → `0` for each.

### Step 7: Tests

In `HelpDocumentParserTests.swift` add (extend the `flatten` helper only if needed; its `default:` already covers `.example`):

- `rounding directive becomes an example block`: parse `"# T\n\n## S\n\n@RoundingExample(rule: transfer, minutes: 90)\n"`; the blocks contain exactly one `.example` with `.rounding(rule: .transfer, minutes: 90)`.
- `credit limit directive becomes an example block`: `"# T\n\n@CreditLimitExample\n"` gives `.example(_, .creditLimit)`.
- `unknown directive produces no block`: `@Nope(a: b)` between two paragraphs leaves the two paragraphs and no other block, and does not crash.
- `invalid rounding arguments produce no block` with `@Test(arguments:)`: `@RoundingExample(rule: sideways, minutes: 90)`, `@RoundingExample(rule: up, minutes: abc)`, `@RoundingExample(rule: up, minutes: 0)`, `@RoundingExample(rule: up)`, `@RoundingExample()`; each yields no `.example` block.
- Existing `everyBundledArticleParses` stays unchanged and must pass.

Create `HugoTests/Features/Help/Domain/HelpRoundingExampleTests.swift` (`struct HelpRoundingExampleTests`): at 90 minutes `.up` gives `submittedHours == 2` and `transferredSeconds == nil`; `.down` gives 1 and nil; `.transfer` gives 1 and `1_800`; at 60 minutes every rule gives 1 and nil (use `@Test(arguments: RoundingRule.allCases)`).

Create `HugoTests/Features/Help/Domain/HelpCreditLimitExampleTests.swift` (`struct HelpCreditLimitExampleTests`; get the rule with `try #require(HelpCreditLimitExample.regularPioneerRule)`): use `@Test(arguments:)` over tuples `(fieldService, credit, counted, onlyReported, sent)` in hours: `(45, 15, 55, 5, 60)`, `(60, 0, 60, 0, 60)`, `(0, 70, 55, 15, 70)`; assert seconds equal hours times 3600. Also assert: `limitSeconds` equals 55 hours; at `(45, 15)` `countedFraction < sentFraction` and `limitFraction` equals `55 * 3600 / (60 * 3600 * 1.1)` within 1e-9; at `(0, 0)` all fractions are finite and `countedFraction == 0`.

**Verify**: `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests HugoTests/HelpRoundingExampleTests HugoTests/HelpCreditLimitExampleTests` → all pass.

### Step 8: Strings

Add these keys to `Hugo/Resources/Localizable.xcstrings`, each with a `comment` (translator comment), an `en` and a `da` `stringUnit` with `"state" : "translated"`, in the same JSON shape as the neighboring `help.alert.*` entries and in alphabetical key position (placeholders `%@` for string arguments):

| Key | English | Danish | Comment (write one) |
|---|---|---|---|
| `help.example.credit.eyebrow` | Try it | Prøv selv | Small heading of the interactive example card in a help article |
| `help.example.credit.fieldService` | Field Service | Forkyndelse | Name of the Field Service example row |
| `help.example.credit.limit` | Limit: %@ | Grænse: %@ | Label at the marker on the example bar; the argument is hours such as 55 hours |
| `help.example.credit.onlyReported` | Only on your report | Kun på din rapport | Example row: time sent on the report that does not count toward the goal |
| `help.example.credit.sent` | Sent on your report | Sendt på din rapport | Example row: all time sent on the report |
| `help.example.rounding.a11y` | %1$@ becomes %2$@ | %1$@ bliver til %2$@ | Spoken text of a rounding example; arguments are durations such as 1 hour, 30 minutes |
| `help.example.rounding.transfer.a11y` | %1$@ becomes %2$@, and %3$@ moves to next month | %1$@ bliver til %2$@, og %3$@ flyttes til næste måned | Spoken text of the transfer rounding example |
| `help.example.rounding.transferNote` | + %@ next month | + %@ næste måned | Note in the transfer example pill; the argument is a duration such as 30 min |

The first-argument order matches the `defaultValue` interpolation order in the views. Reuse `year.header.counted.label` for "Counted toward goal"; do not add a duplicate. Danish word for the transfer rule stays "Overfør" as in the article.

**Verify**: `python3 -c "import json;json.load(open('Hugo/Resources/Localizable.xcstrings'))"` → no error; `grep -c "help.example" Hugo/Resources/Localizable.xcstrings` → at least `8`.

### Step 9: CODEMAP.md

Edit the `## Features/Help` section: after the syntax sentence add "Two directives, each alone on a line, draw custom blocks: `@RoundingExample(rule: up|down|transfer, minutes: 1...600)` draws an example pill from `ReportingLineCalculator`, and `@CreditLimitExample` draws the \"Try it\" credit limit card from the regular pioneer's `YearlyGoalRule`. An unknown directive or bad arguments draw nothing." Add `HelpExample`, `HelpRoundingExample` and `HelpCreditLimitExample` to the Domain list, and `HelpRoundingExampleView` and `HelpCreditLimitExampleView` to the Views list. In the task table, extend the "Add a help article" row with "; `@RoundingExample(rule:, minutes:)` and `@CreditLimitExample` add example blocks". Use the directive form (quoted or unquoted) chosen in Step 2.

**Verify**: `grep -n "CreditLimitExample" CODEMAP.md` → at least two lines.

### Step 10: Full gate

Run `Scripts/verify.sh`. Fix lint with `swift-format format -i` on the new Swift files.

**Verify**: exits 0.

## Test plan

Covered by Step 7: parser (two known directives, unknown name, five invalid argument sets), rounding example values for all three rules at 90 minutes and at a whole hour, credit arithmetic for 45/15, 60/0 and 0/70, bar fractions, and the existing bundled-article test (reads the real Markdown from `Bundle.main`, so a broken directive line there would fail it). Pattern to copy: `HugoTests/Features/Help/Domain/HelpDocumentParserTests.swift`.

## Done criteria

- [ ] `Scripts/verify.sh` exits 0
- [ ] New suites `HelpRoundingExampleTests` and `HelpCreditLimitExampleTests` exist and pass; the parser tests for the directives pass
- [ ] The three greps in Step 6 give the stated counts; `grep -rn "RoundingExample\|CreditLimitExample" Hugo/Resources/Markdown/Legal` returns nothing
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `CODEMAP.md` documents both directives
- [ ] `plans/README.md` status row updated (unless the reviewer maintains it)

Owner check (on the iPhone, after the build): the three rounding pills in English and Danish; the credit card's steppers, bar and three rows; the two symbols line up in one column; dark mode; the largest accessibility text size (pills restack, no clipped text); VoiceOver reads a pill as one sentence and each stepper adjusts in 1 hour steps.

## STOP conditions

Stop and report back (do not improvise) if:

- The code at the locations in "Current state" does not match the excerpts.
- swift-markdown 0.9.0 cannot parse `@Name(arg: value)` or `@Name` in any form after the fallback in Step 2.
- `parseBlockDirectives` changes how an existing article or legal file parses (`everyBundledArticleParses` or an existing parser test fails).
- A step's verification fails twice after a reasonable fix attempt.
- The fix needs a change to an out-of-scope file, such as `MarkedProgressBar`, `ReportingLineCalculator` or `YearlyGoalRule`.
- Swift 6 isolation errors appear that need `@MainActor` or `nonisolated(unsafe)` on a Domain type.

## Maintenance notes

- New directives: add a case to `HelpExample`, one parser case in `exampleBlock`, one view, a test, and a line in CODEMAP.md. Keep arguments to simple name/value pairs and keep unknown input silent (no block) so a typo in an article cannot crash the page.
- The credit card reads the regular pioneer rule. If statuses gain a different credit allowance, the article text ("55 hours") and the card still agree only for that status; revisit if the article starts to cover another status.
- A reviewer should check that no hours are hard-coded in the views or the Domain types, and that the example name "LDC" is the only literal in the card.
- Pills use `ServiceDurationFormatter.hoursString` ("1 hour, 30 min"), not the abbreviated "1 h 30 min" of the mockup, because it is the app's existing formatter and handles Danish. The owner may ask for the short form later.
