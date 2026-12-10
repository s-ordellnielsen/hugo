# Plan 178: Stop pager swipes from re-rendering every loaded Service Year and Planner page

> **Executor instructions**: Follow this plan step by step. Run every verification command and confirm the expected result before moving to the next step. If anything in "STOP conditions" occurs, stop and report. When done, update the status row for this plan in `plans/README.md` unless a reviewer dispatched you and told you they maintain the index.
>
> **Tier**: Medium (two pager screens plus one small shared type, no schema or CloudKit change). Runs as one Sonnet pass.
>
> **Drift check (run first)**: `git diff --stat 81de2c6..HEAD -- Hugo/Features/ServiceYear/Screens/ServiceYearView.swift Hugo/Features/ServiceYear/Views/ServiceYearPageView.swift Hugo/Features/Planner/Screens/PlannerView.swift Hugo/Features/Planner/Views/PlannerMonthPage.swift`
> If any of these changed, compare the excerpts below with the live code first; on a mismatch, STOP.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: MED (touches both pagers; scroll behavior must stay identical)
- **Depends on**: none
- **Category**: perf
- **Planned at**: commit `81de2c6`, 2026-12-10
- **Issue**: [SLN-354](https://linear.app/sebastianln/issue/SLN-354)

## Why this matters

Both pagers pass closures to their pages (`onScrolledFromTopChange`, and in the Planner `onChangeMonth`). SwiftUI cannot compare closures, so it cannot skip a page whose other inputs are unchanged. Every swipe (which sets `displayedYear` or `displayedMonth`) and every scroll past the top (which writes `scrolledPages`) re-runs the parent body and then every realized page body. `ServiceYearPageView.body` rebuilds the whole `TheocraticYearReport` and regroups school credits each time. The fix is to give pages only comparable inputs: plain values plus one stable `@Observable` reference.

## Current state

- `Hugo/Features/ServiceYear/Screens/ServiceYearView.swift` lines 8-10 hold `@State scrollPosition`, `displayedYear`, `scrolledPages: [TheocraticYear.ID: Bool]`. Line 41-43: `isScrolledFromTop` reads `scrolledPages[activeYear.id]`. Lines 86-91:
  ```swift
  ServiceYearPageView(
      year: year,
      onScrolledFromTopChange: { newValue in
          scrolledPages[year.id] = newValue
      }
  )
  ```
  Line 103: `.scrollEdgeEffectHidden(!isScrolledFromTop, for: .top)`.
- `Hugo/Features/ServiceYear/Views/ServiceYearPageView.swift`: `var onScrolledFromTopChange: ((Bool) -> Void)?` (line 6), init parameter (16-18), call in `.onScrollGeometryChange` action (81-85). Preview at line 110 builds `ServiceYearPageView(year: ReportPreviewFixtures.currentYear)`. `TheocraticYear.ID` is `Int`.
- `Hugo/Features/Planner/Screens/PlannerView.swift`, struct `PlannerPager`: `@State scrolledPages: [YearMonth: Bool]` (line 51), `isScrolledFromTop` (70), the page call at 87-95 passing `onScrolledFromTopChange: { scrolledPages[month] = $0 }`, `isActive: month == activeMonth, onChangeMonth: showMonth(offsetBy:)`, and `showMonth(offsetBy:)` (134-141) which animates `scrollPosition` (uses `reduceMotion`).
- `Hugo/Features/Planner/Views/PlannerMonthPage.swift`: properties `onScrolledFromTopChange` (line 9), `onChangeMonth` (11), init parameters (31-32, 38, 40), scroll callback (83-87), and `handleKey` calls `onChangeMonth?(-1)` / `onChangeMonth?(1)` for Command-arrows (lines 116, 119). `isActive` stays a plain `Bool` input (only two pages change it per swipe, which is correct).
- Reference convention: `@MainActor @Observable final class` types live in a `State` folder (see any file in `Hugo/Features/*/State/`, for example `Hugo/Features/Planner/State/PlanFormModel.swift`).

### Rules copied from the SwiftUI guidance (apply them)

- SwiftUI compares value-type inputs field by field and class inputs by pointer identity. A closure input is never comparable, so it defeats skipping. Remove closure inputs from page views.
- Pass a page an `@Observable` class by reference. Observation tracks per property: a view invalidates only if its `body` reads the property that changed. Pages must only call methods on the object and must not read its properties in `body`.
- `@Observable` classes are `@MainActor` and `final`. Mark stored values that views must not track with `@ObservationIgnored` (none needed here).
- Do not use `ObservableObject`, `@Published`, `@StateObject`, `@ObservedObject`. The parent owns the object with `@State private var pager = PagerScrollState<...>()`.
- Do not use `DispatchQueue.main.async`.

## Commands you will need

| Purpose | Command | Expected |
|---|---|---|
| One suite | `Scripts/test-quick.sh HugoTests/PagerScrollStateTests` | passes |
| Full gate | `Scripts/verify.sh` | exit 0 |

## Scope

**In scope**:
- `Hugo/DesignSystem/State/PagerScrollState.swift` (create; new role folder `State`, allowed by AGENTS.md section 7 because it is generic, names no feature type and both features use it)
- `HugoTests/DesignSystem/State/PagerScrollStateTests.swift` (create)
- `Hugo/Features/ServiceYear/Screens/ServiceYearView.swift`
- `Hugo/Features/ServiceYear/Views/ServiceYearPageView.swift`
- `Hugo/Features/Planner/Screens/PlannerView.swift`
- `Hugo/Features/Planner/Views/PlannerMonthPage.swift`
- `CODEMAP.md` (add the new type under DesignSystem)

**Out of scope** (must behave exactly as today): scroll position restore (`scrollPosition`, `.scrollPosition(id:)`), the `resetToken` handlers that scroll back to now, the year title animation (`withAnimation(.snappy)` on `displayedYear`, numericText transitions), the year jump strip and `jump(to:)` (plan 093), Reduce Motion handling, Planner arrow keys and Command-arrows (plan 172), drag between days (plan 170), `isActive`/keyboard focus logic, any schema.

## Steps

### Step 1: Create `PagerScrollState`

Create `Hugo/DesignSystem/State/PagerScrollState.swift`:

```swift
import Observation

/// What a horizontal pager's pages report back to their screen: whether each
/// page is scrolled away from its top, and requests to step to a neighbouring
/// page. Pages receive this object by reference, so their inputs stay
/// comparable and SwiftUI can skip pages that did not change.
@MainActor
@Observable
final class PagerScrollState<PageID: Hashable> {
    /// A request to move `offset` pages from the shown one. `id` makes two
    /// identical requests in a row still count as a change.
    struct StepRequest: Equatable {
        let offset: Int
        let id = UUID()
    }

    private(set) var scrolledFromTop: [PageID: Bool] = [:]
    private(set) var stepRequest: StepRequest?

    func isScrolledFromTop(_ page: PageID) -> Bool {
        scrolledFromTop[page] ?? false
    }

    /// Records a page's state. Skips the write when nothing changed.
    func setScrolledFromTop(_ value: Bool, for page: PageID) {
        guard isScrolledFromTop(page) != value else { return }
        scrolledFromTop[page] = value
    }

    func requestStep(by offset: Int) {
        stepRequest = StepRequest(offset: offset)
    }
}
```

Add `import Foundation` for `UUID`. Pages call only `setScrolledFromTop` and `requestStep`; only the screens read the other members.

**Verify**: `Scripts/test-quick.sh HugoTests/PagerScrollStateTests` after Step 2.

### Step 2: Test it

Create `HugoTests/DesignSystem/State/PagerScrollStateTests.swift` (Swift Testing, `import Testing`, `@testable import Hugo`, `@Test`, `#expect`). Cases: unset page reads false; `setScrolledFromTop(true, for: 3)` makes `isScrolledFromTop(3)` true and leaves page 4 false; setting back to false works; two `requestStep(by: 1)` calls in a row produce unequal `stepRequest` values. Model the file layout on any test in `HugoTests/DesignSystem/`.

**Verify**: `Scripts/test-quick.sh HugoTests/PagerScrollStateTests` -> passes.

### Step 3: Service Year page takes the pager

In `ServiceYearPageView.swift`: replace `onScrolledFromTopChange` (property, init parameter, assignment) with `let pager: PagerScrollState<TheocraticYear.ID>`; init becomes `init(year: TheocraticYear, pager: PagerScrollState<TheocraticYear.ID>)`. In the scroll action, call `pager.setScrolledFromTop(isScrolledFromTop, for: year.id)`. Do not read any pager property in `body`. Update the preview to pass `pager: PagerScrollState<TheocraticYear.ID>()`.

### Step 4: Service Year screen owns the pager

In `ServiceYearView.swift`: delete `@State scrolledPages`; add `@State private var pager = PagerScrollState<TheocraticYear.ID>()`. `isScrolledFromTop` becomes `pager.isScrolledFromTop(activeYear.id)`. The page call becomes `ServiceYearPageView(year: year, pager: pager)`. Leave `.scrollEdgeEffectHidden(!isScrolledFromTop, for: .top)`, the title, picker, `jump(to:)`, onAppear, onChange handlers unchanged.

**Verify**: `Scripts/verify.sh --verbose` builds (full gate runs in Step 7).

### Step 5: Planner page takes the pager

In `PlannerMonthPage.swift`: remove `onScrolledFromTopChange` and `onChangeMonth` (properties, init parameters, assignments). Add `let pager: PagerScrollState<YearMonth>` as an init parameter. Scroll action: `pager.setScrolledFromTop(isScrolledFromTop, for: month)`. In `handleKey` replace `onChangeMonth?(-1)` with `pager.requestStep(by: -1)` and `onChangeMonth?(1)` with `pager.requestStep(by: 1)`. Keep `isActive` as a `Bool` input and keep all other inputs (`month`, `today`, `targetSeconds`, `rule`, all comparable values). Do not read pager properties in `body`.

### Step 6: Planner pager owns the pager state

In `PlannerPager` (`PlannerView.swift`): delete `@State scrolledPages`; add `@State private var pager = PagerScrollState<YearMonth>()`. `isScrolledFromTop` becomes `pager.isScrolledFromTop(activeMonth)`. The page call drops `onScrolledFromTopChange` and `onChangeMonth` and passes `pager: pager`. Add, next to the other `onChange` modifiers:

```swift
.onChange(of: pager.stepRequest) { _, request in
    guard let request else { return }
    showMonth(offsetBy: request.offset)
}
```

Keep `showMonth(offsetBy:)` as is (it still reads `reduceMotion` and `activeMonth` fresh from the screen).

### Step 6b: Confirm pages are now skipped (required)

Both pages also build `@Query` values in `init` (`_entries = Query(filter: ...)`), and the parent re-creates them on every body pass. It is not certain that SwiftUI can compare those, so removing the closures alone may not be enough. Check it:

1. Temporarily add `let _ = Self._printChanges()` as the first line of `ServiceYearPageView.body` (inside the existing `body`, before `let report = self.report`) and of `PlannerMonthPage.body`.
2. Build and run the Debug scheme on a simulator with sample data, open the Service Year tab, swipe one year left and right, and scroll a page past the top. Do the same on the Planner tab. Read the console.
3. Expected: on a swipe, only the page that appears logs. A page that was already loaded and did not change logs nothing.
4. Remove both `_printChanges` lines.

If loaded pages still log on every swipe, STOP and report the exact log lines (for example `ServiceYearPageView: @self changed` or `_entries changed`). Do not try other fixes, such as making the page `Equatable` or moving the queries; the reviewer decides that.

### Step 7: CODEMAP and gate

Add a `PagerScrollState` line under the DesignSystem section of `CODEMAP.md` (new `State` role folder). Then run the full gate.

**Verify**: `Scripts/verify.sh` -> exit 0. `grep -rn "onScrolledFromTopChange\|onChangeMonth\|scrolledPages" Hugo` -> no matches.

## Test plan

Unit tests in Step 2 only; the rest is view wiring checked by the build and the owner on device.

## Done criteria

- [ ] `Scripts/verify.sh` exits 0
- [ ] `grep -rn "onScrolledFromTopChange\|onChangeMonth\|scrolledPages" Hugo` returns nothing
- [ ] `ServiceYearPageView` and `PlannerMonthPage` have no closure inputs
- [ ] Step 6b: loaded pages no longer log on a swipe, and no `_printChanges` line is left in the code
- [ ] Only in-scope files changed (`git status`)
- [ ] `plans/README.md` row updated (unless the reviewer maintains it)

## Owner check (on device, not covered by verify.sh)

Swipe both the Service Year and Planner pagers, and scroll a page past the top and back: the toolbar edge effect must appear and disappear as before, the year title must still animate, the swipe must feel the same, and Command-left/right (hardware keyboard) must still change Planner month.

## STOP conditions

- Excerpts do not match the live code.
- `PagerScrollState` generic `@Observable` class fails to compile under the project's strict concurrency after one fix attempt.
- A fix needs a page to read a pager property in `body`, or touches an out-of-scope file.
- Verification fails twice after a reasonable fix.

## Maintenance notes

- Any new input to a page must be a value or a stable reference, never a closure.
- Reviewers: check that pages only call pager methods and never read `scrolledFromTop` or `stepRequest`.
- Deferred: caching `TheocraticYearReport` per page (previously rejected as not worth it, see README rejected list).
