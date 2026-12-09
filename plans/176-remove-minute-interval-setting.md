# Plan 176: Remove the minute interval setting and use the duration dial in Edit Entry and the plan form

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving on. If
> anything in "STOP conditions" happens, stop and report. Do not improvise.
> When done, update this plan's row in `plans/README.md`, unless a reviewer
> dispatched you and said they maintain the index.
>
> **Drift check (run first)**:
> `git diff --stat b92d9da..HEAD -- Hugo/Features/Entries Hugo/Features/Planner Hugo/Features/Settings Hugo/Domain Hugo/DesignSystem Hugo/Resources HugoTests CODEMAP.md`
> Expected: no output. Any output: compare the "Current state" excerpts with
> the live code and STOP on a mismatch.

## Status

- **Priority**: P3
- **Effort**: M + owner
- **Risk**: LOW. No schema or CloudKit schema change. The only data touched is a UserDefaults key that nothing will read.
- **Depends on**: none (the duration dial is already on main: 39874e8, 986d2e8, b92d9da)
- **Category**: tech-debt
- **Planned at**: commit `b92d9da`, 2026-12-09
- **Issue**: [SLN-352](https://linear.app/sebastianln/issue/SLN-352)

**Tier**: Large, because it spans Settings, Entries and Planner and removes a setting that syncs through iCloud key-value storage (AGENTS.md section 9).

## Why this matters

The Add Entry screen now has a duration dial (5-minute steps, hold to zoom to
1 minute) and a typed readout, so a user-chosen step size no longer helps
anyone. Edit Entry and the plan form still use the old wheel picker and still
read the "Minute Interval" setting. This plan moves both to the dial, removes the
setting everywhere (UI, sync, key, strings, privacy text), and deletes the wheel
picker and its helpers. The result is one duration control across the app and
one setting less to explain.

## Current state

- `Hugo/Features/Entries/Views/DurationInput.swift`: the new control. Today:
  ```swift
  struct DurationInput: View {
      @Binding var duration: TimeInterval
      @Binding var isTyping: Bool
      let maxDuration: TimeInterval
      ...
      init(duration: Binding<TimeInterval>, isTyping: Binding<Bool>, maxDuration: TimeInterval) {
          _duration = duration
          _isTyping = isTyping
  ```
  The preview at the bottom of the file passes `isTyping: $isTyping`.
- `Hugo/Features/Entries/Screens/AddEntryView.swift` (the pattern to copy; do not edit it):
  ```swift
  Section("entry.duration.label") {
      DurationInput(duration: $form.durationInSeconds, isTyping: $isTypingDuration, maxDuration: Self.maxDuration)
      // DurationInput pads itself inside its swipe area.
      .listRowInsets(EdgeInsets())
  }
  ```
  `AddEntryView` uses `isTyping` to freeze its fitted sheet height while the keyboard is up. Edit Entry and the plan form have no fitted height, so they do not need it.
- `Hugo/Features/Entries/Screens/EntryDetailView.swift`: line 7 `@AppStorage(UserDefaultsKeys.durationMinuteInterval) private var durationMinuteInterval = 1`, and in the first `Section`:
  ```swift
  DurationWheelPicker(
      duration: $entry.duration,
      minuteInterval: durationMinuteInterval,
      maxDuration: max(24 * 60 * 60, entry.duration)
  )
  ```
  Callers present it in a sheet with `.presentationDetents([.medium, .large])` (`PlannerDaySheet`, `OverviewListView`) or push it (`MonthEntriesSection`).
- `Hugo/Features/Planner/Screens/PlanFormView.swift`: line 7 has the same `@AppStorage`, and:
  ```swift
  Section("entry.duration.label") {
      DurationWheelPicker(
          duration: $form.durationInSeconds,
          minuteInterval: durationMinuteInterval,
          maxDuration: 24 * 60 * 60
      )
  }
  ```
  It is presented as a plain sheet (`PlannerDaySheet`) and in a popover (`PlannerMonthPage`). It also uses `HugoLayout.Size.addEntryCompactSheetHeight` for the start-time sheet; that token stays.
- `Hugo/Features/Settings/Screens/GeneralSettingsView.swift`: line 4 the `@AppStorage`, and a second `Section { Picker(selection: $durationMinuteInterval) { ... } }` with keys `settings.duration.minute-interval`, `.1`, `.5`, `.15`.
- `Hugo/Features/Settings/Domain/SyncedSettings.swift`: `UserDefaultsKeys.durationMinuteInterval,` in `keys`.
- `Hugo/Domain/UserDefaultsKeys.swift`: `static let durationMinuteInterval = "durationMinuteInterval"` (with a blank line around it).
- `HugoTests/Features/Settings/Services/SettingsSyncServiceTests.swift`, test `startSendsSettingsOnlyThisDeviceHas`, lines 43 and 48 use the key:
  ```swift
  defaults.set(5, forKey: UserDefaultsKeys.durationMinuteInterval)
  ...
  #expect(cloud.values[UserDefaultsKeys.durationMinuteInterval] as? Int == 5)
  ```
- Files that become unused: `Hugo/Features/Entries/Views/DurationWheelPicker.swift`, `Hugo/Features/Entries/Domain/DurationWheelRange.swift`, `Hugo/Features/Entries/Domain/DurationWheelAccessibility.swift`, `HugoTests/Features/Entries/Domain/DurationWheelRangeTests.swift`, `HugoTests/Features/Entries/Domain/DurationWheelAccessibilityTests.swift`. The Xcode project uses file-system synchronized groups, so deleting files needs no `.pbxproj` edit (`grep -c DurationWheel Hugo.xcodeproj/project.pbxproj` prints 0).
- `Hugo/DesignSystem/Theme/Theme.swift` lines 37-38: `durationPickerComponentWidth` and `durationPickerHeight` are used only by the wheel picker.
- `Hugo/Resources/Localizable.xcstrings`: four keys `settings.duration.minute-interval`, `.1`, `.15`, `.5` sit next to each other (alphabetical), directly before `"settings.group.settings.category"`.
- Privacy policy text mentions the setting: `Hugo/Resources/Markdown/Legal/Base.lproj/PrivacyPolicy.md` line 29 ("... your settings under General (Planner, Service Year and the minute interval)") and `Hugo/Resources/Markdown/Legal/da.lproj/PrivacyPolicy.md` line 29 ("... dine indstillinger under Generelt (Planlæg, Tjenesteår og minutinterval)"). No Help markdown mentions it. `README.md` and `AGENTS.md` do not mention it.
- `CODEMAP.md` line 48 lists `DurationWheelPicker` and says the dial components "replace the wheel in `AddEntryView`".
- Vocabulary: none new. Use "Entry" and "Plan" as in `CONTEXT.md`.

## Decisions (already made, do not revisit)

- **Stored values**: a `durationMinuteInterval` value already in local UserDefaults or in iCloud key-value storage is left in place, unread. Removing the key from `SyncedSettings` simply stops mirroring it. A stale value is harmless, and writing cleanup code for one integer is not worth it. Do not add migration or deletion code.
- **`isTyping` API**: give `DurationInput` a default, `isTyping: Binding<Bool> = .constant(false)`. Writing to a constant binding does nothing, so Edit Entry and the plan form just omit the argument. `AddEntryView` keeps passing its own binding.
- **`maxDuration`**: Edit Entry keeps `max(24 * 60 * 60, entry.duration)` so an existing entry longer than 24 hours is not clamped. The plan form keeps 24 hours (a plan is one day). The dial supports any maximum.
- **Row setup**: both callers copy AddEntryView's `.listRowInsets(EdgeInsets())` on the `DurationInput`.
- **Theme**: delete `durationPickerComponentWidth` and `durationPickerHeight`. Keep `addEntryCompactSheetHeight` (used by `AddEntryView` and `PlanFormView` for the time sheet).

## Commands you will need

| Purpose | Command | Expected on success |
|---|---|---|
| One suite | `Scripts/test-quick.sh HugoTests/SettingsSyncServiceTests` | pass |
| Full gate | `Scripts/verify.sh` | exit 0 |

## Scope

**In scope**:
- `Hugo/Features/Entries/Views/DurationInput.swift`
- `Hugo/Features/Entries/Screens/EntryDetailView.swift`
- `Hugo/Features/Planner/Screens/PlanFormView.swift`
- `Hugo/Features/Settings/Screens/GeneralSettingsView.swift`
- `Hugo/Features/Settings/Domain/SyncedSettings.swift`
- `Hugo/Domain/UserDefaultsKeys.swift`
- `Hugo/DesignSystem/Theme/Theme.swift`
- `Hugo/Resources/Localizable.xcstrings`
- both `PrivacyPolicy.md` files named above
- `HugoTests/Features/Settings/Services/SettingsSyncServiceTests.swift`
- the five files to delete (listed above)
- `CODEMAP.md`, `plans/README.md`

**Out of scope**:
- `AddEntryView`, `DurationDial*`, `DurationReadout`, `TypedDuration`, `EntryTimePickerView`.
- `AddEntryFormModel.minuteInterval` (a private constant that rounds the start time; unrelated to the setting).
- Any schema, `VersionedSchema` or CloudKit change.
- Cleanup code for stored values (see Decisions).

## Git workflow

- Work on `main`. Commit per step or at the end, Conventional Commits, for example `refactor(settings): remove the minute interval setting`.
- Do NOT push.

## Steps

### Step 1: Let `DurationInput` run without an `isTyping` binding

In `DurationInput.swift`, change the initializer signature to
`init(duration: Binding<TimeInterval>, isTyping: Binding<Bool> = .constant(false), maxDuration: TimeInterval)`.
Update the doc comment's last sentence to say `isTyping` is optional. Leave the preview as is.

**Verify**: `grep -n "isTyping: Binding<Bool> = .constant(false)" Hugo/Features/Entries/Views/DurationInput.swift` prints one line.

### Step 2: Move Edit Entry to `DurationInput`

In `EntryDetailView.swift`: delete the `@AppStorage(UserDefaultsKeys.durationMinuteInterval)` line. Replace the `DurationWheelPicker(...)` call with:
```swift
DurationInput(
    duration: $entry.duration,
    maxDuration: max(24 * 60 * 60, entry.duration)
)
// DurationInput pads itself inside its swipe area.
.listRowInsets(EdgeInsets())
```
Leave the section's `header: { titleHeader }` untouched.

**Verify**: `grep -n "DurationWheelPicker\|durationMinuteInterval" Hugo/Features/Entries/Screens/EntryDetailView.swift` prints nothing.

### Step 3: Move the plan form to `DurationInput`

In `PlanFormView.swift`: delete the `@AppStorage(UserDefaultsKeys.durationMinuteInterval)` line. Replace the `DurationWheelPicker(...)` call (inside `Section("entry.duration.label")`) with:
```swift
DurationInput(duration: $form.durationInSeconds, maxDuration: 24 * 60 * 60)
    // DurationInput pads itself inside its swipe area.
    .listRowInsets(EdgeInsets())
```

**Verify**: `grep -n "DurationWheelPicker\|durationMinuteInterval" Hugo/Features/Planner/Screens/PlanFormView.swift` prints nothing.

### Step 4: Remove the setting from Settings, sync, keys and strings

1. `GeneralSettingsView.swift`: delete the `@AppStorage(UserDefaultsKeys.durationMinuteInterval)` line and the whole second `Section { Picker ... }` block. The first `Section` (planner target) stays.
2. `SyncedSettings.swift`: delete the `UserDefaultsKeys.durationMinuteInterval,` line.
3. `UserDefaultsKeys.swift`: delete `static let durationMinuteInterval = ...` and one of the two surrounding blank lines so only one blank line remains.
4. `Localizable.xcstrings`: delete the four contiguous entries `settings.duration.minute-interval`, `...-interval.1`, `...-interval.15`, `...-interval.5` without reformatting anything else:
   `sed -i '' '/^    "settings.duration.minute-interval" : {$/,/^    "settings.group.settings.category" : {$/{/^    "settings.group.settings.category" : {$/!d;}' Hugo/Resources/Localizable.xcstrings`
   then confirm with `git diff --stat Hugo/Resources/Localizable.xcstrings` that only deletions (about 64 lines) appear and `python3 -c "import json;json.load(open('Hugo/Resources/Localizable.xcstrings'))"` exits 0.
5. Both `PrivacyPolicy.md` files, line 29: English "your settings under General (Planner, Service Year and the minute interval)" becomes "your settings under General (Planner and Service Year)". Danish "dine indstillinger under Generelt (Planlæg, Tjenesteår og minutinterval)" becomes "dine indstillinger under Generelt (Planlæg og Tjenesteår)".
6. `SettingsSyncServiceTests.swift`, test `startSendsSettingsOnlyThisDeviceHas`: use `UserDefaultsKeys.plannerExtraHours` instead of `durationMinuteInterval` on both lines (it is an `Int` synced key).

**Verify**: `grep -rn "durationMinuteInterval\|minute-interval" Hugo HugoTests HugoWidget` prints nothing, and `Scripts/test-quick.sh HugoTests/SettingsSyncServiceTests` passes.

### Step 5: Delete the wheel picker and its helpers

`git rm` the five files listed under "Files that become unused". In `Theme.swift` delete `durationPickerComponentWidth` and `durationPickerHeight` (keep `addEntryCompactSheetHeight`).

**Verify**: `grep -rn "DurationWheel\|DurationPickerRepresentable\|durationPicker" Hugo HugoTests HugoWidget` prints nothing.

### Step 6: Update CODEMAP.md

Line 48: remove `DurationWheelPicker`, and replace the second sentence with: "`DurationInput` (typing), `DurationDial` (swipe area, hold to zoom), `DurationDialTicks` (tick drawing) and `DurationReadout` (hours and minutes) are the duration control in Add Entry, Edit Entry and the Planner's plan form." Check that no other `CODEMAP.md` line mentions the wheel or the setting (`grep -n -i "wheel\|minute interval" CODEMAP.md`).

**Verify**: that grep prints nothing.

### Step 7: Full gate

Run `Scripts/verify.sh`.

**Verify**: exit 0.

## Test plan

No new tests: removing the setting needs none beyond the edited sync test, and the deleted suites tested only deleted code. `Scripts/verify.sh` must show the suite count dropping only by the two deleted suites.

## Done criteria

- [ ] `Scripts/verify.sh` exits 0
- [ ] `grep -rn "durationMinuteInterval\|minute-interval\|DurationWheel\|durationPicker" Hugo HugoTests HugoWidget CODEMAP.md` prints nothing
- [ ] `grep -rn -i "minutinterval\|minute interval" Hugo/Resources README.md AGENTS.md CODEMAP.md` prints nothing
- [ ] `EntryDetailView` and `PlanFormView` both call `DurationInput` with `.listRowInsets(EdgeInsets())`
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` row updated

## Owner checks (after the build)

- Edit Entry from the Overview, from the Planner day sheet and from a month's entry list: swipe, hold to zoom, and type the time. Confirm the number pad does not cover the dial in the medium-height sheet (if it does, report it; the fix would be a larger detent while typing).
- Edit an existing entry longer than 24 hours: the dial opens at its value.
- Add and edit a plan on iPhone and in the iPad popover.
- Settings > General shows only the Planner target.

## STOP conditions

Stop and report if:

- The drift check shows changes, or the excerpts above do not match the live code.
- `DurationWheelPicker` or `DurationWheelRange` is still referenced after step 5 by a file not named in this plan.
- The `sed` in step 4 deletes more than the four string entries, or the catalog no longer parses as JSON.
- `Scripts/verify.sh` fails twice after a reasonable fix.

## Maintenance notes

- Older builds still sync `durationMinuteInterval` through iCloud for a while; newer builds ignore it. A leftover value in iCloud key-value storage is harmless.
- Deferred: a larger sheet detent while typing in Edit Entry, only if the owner check shows the keyboard covers the dial.
