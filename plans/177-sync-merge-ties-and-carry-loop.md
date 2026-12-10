# Plan 177: Stop sync merges from deleting tied placeholder reports and from looping on carried-in entries

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving on. If
> anything in "STOP conditions" happens, stop and report. Do not improvise.
> When done, update this plan's row in `plans/README.md`, unless a reviewer
> dispatched you and said they maintain the index.
>
> **Drift check (run first)**:
> `git diff --stat 81de2c6..HEAD -- Hugo/Persistence HugoTests/Persistence`
> Expected: no output. Any output: compare the "Current state" excerpts with
> the live code and STOP on a mismatch.

## Status

- **Priority**: P2
- **Effort**: M + owner
- **Risk**: MED. The change deletes synced rows; a wrong survivor rule can lose carried-in time. Every choice below favors keeping rows when unsure.
- **Depends on**: none
- **Category**: bug
- **Planned at**: commit `81de2c6`, 2026-12-10
- **Issue**: [SLN-355](https://linear.app/sebastianln/issue/SLN-355)

**Tier**: Large, because it changes CloudKit sync merge logic that every device runs on every import (AGENTS.md section 9). No schema change.

## Why this matters

`SyncDeduplicator` runs on every device after every CloudKit import, and each
rule must pick the same survivor on every device from synced attributes only
(AGENTS.md section 8). Two rules break that. (1) Duplicate placeholder reports
with equal `entriesCutoff` are ordered by fetch order, so two devices can each
keep a different one and delete the other: the month then has no report row
and the carried-in entries lose `sourceSubmission`. (2) Duplicate carried-in
entries are replaced by a new entry whose synced attributes are identical on
every device, so two devices that merge at the same time each insert one, see a
duplicate again, and merge again (CloudKit churn that stops only by luck).

## Current state

All in `Hugo/Persistence/SyncDeduplicator.swift` (`@MainActor struct`, run by `SyncDeduplicationScheduler` from `Hugo/App/AppRootView.swift`).

Report merge, `mergeDuplicateMonthlyReports()`: the tie guard only runs for submitted winners:

```swift
            let winnerIsSubmitted = winner.isSubmitted
            if winnerIsSubmitted {
                let tied = group.contains { other in
                    other !== winner
                        && other.isSubmitted
                        && other.submittedDate == winner.submittedDate
                        && other.entriesCutoff == winner.entriesCutoff
                }
                if tied { continue }
            }
```

`SubmittedReportSelection.shouldPrefer` (`Hugo/Persistence/SubmittedReportSelection.swift`) returns false for equal `entriesCutoff`, so for placeholders the winner is whichever row the fetch returned first. `submittedDate` is nil for placeholders (see `Hugo/Persistence/SubmittedReport+Submission.swift`), so `nil == nil` is true for two placeholders. The V14 `SubmittedReport` has no synced attribute that is both reliable on placeholders and cheap to compare (they hold migration defaults), so the rule is: if the winner ties with another row on `submittedDate` and `entriesCutoff`, skip the group, exactly as the submitted case does.

Carry merge, `mergeDuplicateCarryEntries()`: groups entries by `(sourceReportYear, sourceReportMonth, sourceReportingLineID ?? "")`, picks `template = group.min { templatePrecedes(...) }`, deletes every entry in the group, inserts one `replacement` copying `template.date`, `duration`, `storedTracker`, `createdAt` and pointing at `canonical[key.month]`. Two devices that do this at once insert two replacements identical in every synced attribute. `templatePrecedes` orders by "linked to canonical report", then `createdAt` newest first, `duration` larger first, `date` earlier first. The canonical-report criterion depends on `SubmittedReportSelection.canonicalByMonth`, which depends on fetch order when reports tie. Once the report tie guard also covers placeholders, tied reports stay in the store, so this criterion could make two devices pick different survivors. It must go.

Why the tie-breaker is `Entry.date`, not `Entry.createdAt` (verified by reading every reader, 2026-12-10): the only readers of `Entry.createdAt` are `ServiceMonth.isUnreported` (`Hugo/Features/Reports/Domain/ServiceMonth.swift:44`) and `ServiceMonth.unreportedChange` (line 143), which flag an entry newer than the month's `entriesCutoff` as an unreported change, and `ReportSubmissionService.submit` (line 34), which stores the max `createdAt` as the next cutoff. A carried-in entry lives in the month after its source report, so changing its `createdAt` can raise a false "new entries" flag. Do not change `createdAt`. `Entry.date` of a carried-in entry is `YearMonth.carriedInDate` (midday on the 1st). Readers only use its month (`repairCarryEntryDates` compares months; totals group by month), so shifting it by 1 to 59 seconds changes nothing a user sees. Keep the shift under a minute: plan 049 dates carried-in entries at midday so a time-zone change cannot move them to another day, and a larger shift would eat into that margin.

Existing tests in `HugoTests/Persistence/SyncDeduplicatorTests.swift` (Swift Testing, `makeContext()`, `makeReport(...)`, `makeCarry(...)` helpers). Model new tests on them.

Vocabulary from `CONTEXT.md`: **Placeholder report**, **Carried-in entry**. Use these words in names and comments.

Rules copied from skills (the executor cannot load them):
- Types with time- or randomness-dependent logic take it as an initializer or method parameter with a production default; tests pass fixed values.
- `SyncDeduplicator` is `@MainActor`; keep it that way. No `DispatchQueue`, no unstructured `Task`.
- Tests: Swift Testing (`import Testing`, `@Test`, `#expect`, `try #require`), `InMemoryModelContainer.make()`. Use 4-space indentation, no tabs.

## Commands you will need

| Purpose | Command | Expected on success |
|---|---|---|
| One suite while working | `Scripts/test-quick.sh HugoTests/SyncDeduplicatorTests` | all pass |
| Commit gate | `Scripts/verify.sh` | exit 0 |

## Scope

**In scope**:
- `Hugo/Persistence/SyncDeduplicator.swift`
- `HugoTests/Persistence/SyncDeduplicatorTests.swift`
- `CODEMAP.md` only if a listed path or key type changes (it should not)

**Out of scope**:
- Any schema, `SubmittedReportSelection`, `ReportSubmissionService` or `ServiceMonth` change.
- Any change to `Entry.createdAt` handling.
- `mergeDuplicateCategories()`, `repairCarryEntryDates`, `normalizePlaceholderReports`.
- `plans/README.md` is already updated by the planner; only change this plan's status cell.

## Git workflow

Work on `main`. One commit per step group is fine; message style is Conventional Commits, for example `fix(sync): keep tied placeholder reports instead of deleting both`. Do not push.

## Steps

### Step 1: Extend the report tie guard to placeholders

In `mergeDuplicateMonthlyReports()` replace the `winnerIsSubmitted`-only guard by one that always runs:

```swift
            // Rows that tie cannot be ordered safely: two devices could each
            // keep a different one and together delete both. This covers
            // placeholder reports too (equal cutoff, no submission date).
            let tied = group.contains { other in
                other !== winner
                    && other.submittedDate == winner.submittedDate
                    && other.entriesCutoff == winner.entriesCutoff
            }
            if tied { continue }
```

Keep `let winnerIsSubmitted = winner.isSubmitted` for the later "donor lines" block (`if winnerIsSubmitted, winner.reportingLines.isEmpty, ...`). A submitted winner can only tie with submitted rows (a placeholder never wins over a submitted row, and a placeholder's `submittedDate` is nil), so dropping the `other.isSubmitted` condition is equivalent for submitted winners.

**Verify**: `Scripts/test-quick.sh HugoTests/SyncDeduplicatorTests` still passes (existing `identicalRealReportsAreKept`, `realSubmissionReplacesPlaceholder`).

### Step 2: Add a fetch-order-independent carry ordering

Replace `templatePrecedes(_:_:canonicalReport:)` with a static function that has no report parameter and no canonical criterion:

```swift
    /// Latest `createdAt`, larger duration, earlier date. Synced attributes
    /// only, so every device orders a group the same way.
    private static func carryPrecedes(_ a: Entry, _ b: Entry) -> Bool {
        if a.createdAt != b.createdAt { return a.createdAt > b.createdAt }
        if a.duration != b.duration { return a.duration > b.duration }
        return a.date < b.date
    }
```

Update the doc comment accordingly. Do not leave `templatePrecedes` behind.

### Step 3: Rewrite the carry merge: keep a unique survivor, break exact ties with a jittered date

Change the signature to take the tie-breaker as a parameter with a production default:

```swift
    @discardableResult
    func mergeDuplicateCarryEntries(
        tieBreakOffset: () -> TimeInterval = { TimeInterval(Int.random(in: 1...59)) }
    ) throws -> Int
```

Inside the `for (key, group) in duplicated` loop (keep the grouping code and the `canonical` fetch above it as is):

```swift
            let sorted = group.sorted(by: Self.carryPrecedes)
            let report = canonical[key.month]

            if Self.carryPrecedes(sorted[0], sorted[1]) {
                // One row clearly comes first on every device: keep it, delete
                // the rest. Both devices delete the same rows, so nothing loops.
                let survivor = sorted[0]
                if survivor.sourceSubmission == nil, let report {
                    survivor.sourceSubmission = report
                }
                for loser in sorted.dropFirst() { context.delete(loser) }
                removed += sorted.count - 1
                continue
            }

            // The top rows are identical in every synced attribute, so no device
            // can tell which to keep. Delete the whole group and insert one
            // replacement whose date is a few seconds later than the template.
            // Two devices that do this at once insert two different rows, and the
            // next merge keeps the one with the earlier date on both devices.
            // Never change `createdAt`: unreported-change detection reads it.
            let template = sorted[0]
            let submission = template.sourceSubmission ?? report
            let replacement: Entry
            if let submission {
                replacement = Entry(
                    date: template.date.addingTimeInterval(tieBreakOffset()),
                    duration: template.duration,
                    tracker: nil,
                    source: (submission: submission, lineID: key.lineID)
                )
            } else {
                replacement = Entry(
                    date: template.date.addingTimeInterval(tieBreakOffset()),
                    duration: template.duration, tracker: nil)
                replacement.sourceReportYear = key.month.year
                replacement.sourceReportMonth = key.month.month
                replacement.sourceReportingLineID = key.lineID
            }
            replacement.storedTracker = template.storedTracker
            replacement.createdAt = template.createdAt
            for entry in group { context.delete(entry) }
            context.insert(replacement)
            removed += group.count - 1
```

Call `tieBreakOffset()` once per replacement (store it in a local `let offset` and use it in both branches instead of calling twice). Keep the final `try context.save()` and `return removed`. The single-device `run()` call keeps the default; nothing else calls this method with arguments.

**Verify**: `Scripts/test-quick.sh HugoTests/SyncDeduplicatorTests` passes. If `entryLinkedToCanonicalReportIsTheTemplate` fails only because it relied on the canonical-first rule, check that its two entries differ in `duration` (1200 vs 1800, same `createdAt`): the 1800 row still wins on duration, so it should pass unchanged. If not, STOP.

### Step 4: Tests for tied placeholder reports

Add to `SyncDeduplicatorTests`, near the other report tests:

1. `tiedPlaceholderReportsAreKept`: two placeholders (`submittedAt: .distantPast`, same month, `entriesClosedAt: early`), each with one carry entry via `makeCarry`. Run `mergeDuplicateMonthlyReports()`. Expect removed 0, 2 reports, and each carry entry's `sourceSubmission` still non-nil.
2. `placeholdersWithDifferentCutoffsStillMerge`: cutoffs `early` and `late`. Expect removed 1 and the survivor's `entriesCutoff == late`.
3. `tiedPlaceholdersNeverEndWithNoRows`: build two contexts (`makeContext()` twice) with the same two tied placeholders inserted in opposite order. Run the merge on both. Expect each context still has 2 reports (no group ends with zero rows).

### Step 5: Tests for carried-in entries (two-device simulation)

Add a private helper in the test file that builds one context holding a report and N identical carry entries (use `makeReport` and `makeCarry` with the default `createdAt`, `duration`, same `date`). Add a second helper `combine(_ results: [[Entry]], report:, into context:)` that creates, in a fresh context with one report, a copy of each given entry (same `date`, `duration`, `createdAt`, `lineID`) to model "both devices' rows arrive on one device".

Tests:
1. `uniqueCarrySurvivorStaysInPlace`: two carry entries with different `createdAt`. After the merge the surviving object is the one with the later `createdAt` (identity `===`), removed == 1, `createdAt` and `date` unchanged.
2. `tiedCarryEntriesBecomeOneEntryWithAShiftedDate`: two identical entries, call `mergeDuplicateCarryEntries(tieBreakOffset: { 5 })`. Expect one entry, `date == original.addingTimeInterval(5)`, `createdAt == original createdAt`, `duration` unchanged, `sourceSubmission === report`.
3. `twoDevicesConvergeOnOneCarryEntry`: device A and B each start with the same two identical entries (two contexts). Run A with `{ 5 }` and B with `{ 9 }`. Combine both results (two entries, dates +5 and +9) into a third context. Run the merge there with any offset. Expect one entry with date +5 (the earlier date). Run it again: removed == 0 and the count stays 1. Run a third time: removed == 0.
4. `carryMergeDoesNotDependOnInsertionOrder`: build the same group of three entries (two identical, one with a smaller `duration`) in forward and reversed insertion order in two contexts. Run each with `{ 7 }`. Expect both end with one entry having equal `date`, `duration` and `createdAt`.
5. `tiedReportsDoNotChangeWhichCarryEntrySurvives`: two tied placeholder reports, entry 1 (`createdAt` later) linked to report 1, entry 2 to report 2, same line. After `mergeDuplicateCarryEntries()` the survivor is the entry with the later `createdAt` no matter which report is first in the fetch. Run with the reports inserted in both orders and compare.

Keep the existing carry tests. `identicalCarryEntriesCollapseToOne` and `runIsIdempotent` now go through the tie branch with the default random offset; they assert counts, duration, line ID and `sourceSubmission`, none of which depend on the offset. If `runIsIdempotent` fails because `repairCarryEntryDates` moves a date across a month boundary, pass `calendar: utc` is not possible through `run()`, so instead call the individual merge methods in the test with fixed offsets and leave `run()` out of that test. Do not change production code to fit a test.

**Verify**: `Scripts/test-quick.sh HugoTests/SyncDeduplicatorTests` passes with the new tests listed.

### Step 6: Update the doc comments

Update the doc comment of `mergeDuplicateCarryEntries` to say: keeps a unique survivor in place; on an exact tie replaces the group with one entry whose `date` is shifted by `tieBreakOffset` seconds; never touches `createdAt` (unreported-change detection). Update the `mergeDuplicateMonthlyReports` doc to say tied rows, submitted or placeholder, are kept.

### Step 7: Run the gate

**Verify**: `Scripts/verify.sh` exits 0.

## Test plan

See steps 4 and 5. Structural pattern: the existing tests in `HugoTests/Persistence/SyncDeduplicatorTests.swift`. The convergence test is the regression test for the loop: it fails on the old code because the old replacements are identical, so the combined context would collapse to a new replacement forever (the third run would still report removed > 0 when two identical replacements exist).

## Done criteria

- [ ] `Scripts/verify.sh` exits 0
- [ ] New tests in `SyncDeduplicatorTests` exist and pass: tied placeholders kept, different cutoffs merged, no-empty-group simulation, unique survivor in place, tied entries shifted, two-device convergence with a third run removing nothing, insertion-order independence
- [ ] `grep -n "templatePrecedes\|canonicalReport" Hugo/Persistence/SyncDeduplicator.swift` returns no matches
- [ ] `grep -n "createdAt" Hugo/Persistence/SyncDeduplicator.swift` shows no assignment that changes a carried-in entry's `createdAt` except copying the template's value
- [ ] Only the in-scope files are modified (`git status`)
- [ ] This plan's row in `plans/README.md` is updated

## Owner check (needs two devices)

Use the iPhone and the iPad on the same iCloud account. Install a Hugo Dev build on both. Do not install from Xcode over the TestFlight app: that moves it to the Development CloudKit environment and merges it with Hugo Dev, so rehearse on Hugo Dev.

1. On both devices open the same month that has hours and no submitted report. Put the iPad in Airplane Mode.
2. On the iPhone, submit the month with a transfer on the main line (leave a remainder to carry). On the iPad (still offline), submit the same month with the same transfer.
3. Turn Airplane Mode off and open Hugo on both. Both devices now hold two carried-in entries for the same month and line.
4. Watch the next month's carried-in time on both devices for a minute. Expected: it shows the carried time once (not doubled), settles after one or two updates, and does not flicker or change again. The Year tab does not mark the next month as having unreported changes.
5. Repeat with two placeholder reports if you have an old upgraded month: the month must never lose its report row.

## STOP conditions

Stop and report (do not improvise) if:

- The code in "Current state" does not match the live files.
- A new or existing test fails twice after a reasonable fix.
- You find a reader of `Entry.date` for carried-in entries that depends on the time of day (for example a sort users see or a day total), or any reader that makes a 1 to 59 second shift visible. The date-shift tie-breaker is then unsafe: report the reader, the options and stop.
- The fix seems to need a new synced attribute or a schema change.
- A step needs a file outside the in-scope list.

## Maintenance notes

- Any new merge rule must choose its survivor from synced attributes only and never from fetch order. If rows cannot be told apart, either keep them or replace them with rows that can.
- The jittered date is a deliberate tie-breaker: two devices pick different offsets, so the next round has a unique, earlier-date survivor. The chance of equal offsets is 1 in 59 and only costs one more round. Do not widen the range: the midday date of plan 049 needs its margin.
- Deferred: placeholder reports that tie stay as duplicates forever; they carry no hours, and the canonical report choice for display remains arbitrary between them. A later plan could order them by more fields if that ever shows.
