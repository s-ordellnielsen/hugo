# Plan 183: Replace the Settings button and the tab roots' Help question mark with one ellipsis Tab menu

> **Executor instructions**: Follow this plan step by step. Run every verification command and confirm the expected result before moving on. If anything in "STOP conditions" happens, stop and report. Do not improvise. When done, update this plan's row in `plans/README.md` unless a reviewer dispatched you and said they maintain the index. You cannot load skills; every rule you need is copied below.
>
> **Drift check (run first)**: `git diff --stat fb38d75..HEAD -- Hugo/Features/Settings Hugo/Features/Help Hugo/Features/Overview/Screens/OverviewView.swift Hugo/Features/ServiceYear/Screens/ServiceYearView.swift Hugo/Features/Planner/Screens/PlannerView.swift`
> Expected: no output. Any output: compare the excerpts below with the live code; on a mismatch, STOP.

## Status

- **Priority**: P2
- **Effort**: M + owner (the owner checks the three tabs on a device)
- **Tier**: Large. It spans features (Overview, Service Year, Planner, Settings, Help) and adds a feature folder, though there is no schema, CloudKit or `TheocraticYear` change. Runs on the Haiku `plan-executor`, then a review of the full diff.
- **Risk**: LOW. Toolbar chrome only.
- **Depends on**: none
- **Category**: direction
- **Planned at**: commit `fb38d75`, 2026-12-11
- **Issue**: not created. The planning agent had no Linear tool. Create it in team SLN, project "Hugo – V1.0", status Backlog, labels Improvement + Settings, estimate 3, priority Medium, then put the link here and in `plans/README.md`.

## Why this matters

On the three tab roots the toolbar has a person icon (Settings, compact width only) and, on two of them, a question mark (Help). The person icon does not say "Settings", the Overview has no help, and the controls differ between tabs. After this plan Overview, Planner and Service Year each show one ellipsis menu: page-specific items first, then a Help submenu (this tab's articles, then "All Help Articles") and, at compact width, a Settings item. A page adds its own items by passing a closure, so the owner can later add "hand-enter a report" to Service Year without touching the menu itself.

## Decisions (owner, 2026-12-11)

- The menu is `TabMenu`, icon `ellipsis`, VoiceOver label "More" (existing key `common.more`).
- It appears ONLY on the three tab roots: Overview, Planner, Service Year. Service Year detail, Settings > Report, Categories list, Add Category and Submit Report keep their question-mark `HelpMenu` unchanged. `HelpMenu` stays in `Features/Help`. Nothing changes in those five files.
- Standard items: Help (submenu) and Settings (symbol `switch.2`, same as `AppTab.settings`). Settings shows only at compact width, where `SettingsButton` showed. At regular width the sidebar has the Settings tab, so the menu has only Help.
- Help submenu: the tab's `HelpArticle` array (a `Button` each, opening `HelpView(for:)` in a sheet, the same as `HelpMenu` does), then a `Divider`, then "All Help Articles". With no articles (Overview) it holds only that last item and no divider.
- "All Help Articles" opens `HelpArticleListView` in a sheet with its own `NavigationStack`, an `xmark` close button, and articles pushed inside it. Settings > Help keeps pushing `HelpArticleListView`.
- Required extensibility: each page can pass its own items, shown above the standard items with a `Divider` between them. Service Year is the intended first user (the backfill item itself is NOT part of this plan).

Decided by the planning agent (the owner can change these in review):

- **Home: new feature folder `Hugo/Features/TabMenu`.** The menu uses `Help` types and `SettingsView`. Putting it in `Settings` would make the tabs depend on `Settings` for a toolbar button and `Help` would be wrong too; `DesignSystem` is forbidden because it names `HelpArticle`. A small folder with `Domain` and `Views` keeps dependencies one-way (TabMenu uses Help and Settings; they never use TabMenu).
- **No `CONTEXT.md` term.** "Tab menu" is interface chrome, not a domain concept. `CODEMAP.md` is updated.
- **No nested sheets.** The menu lives only on tab roots, which are not sheets, so the project's "nested sheets hitch" rule does not apply. The article sheet, all-help sheet and Settings sheet are all first-level sheets.
- **Pushed pages must not duplicate `@AppStorage`** (project memory). `TabMenu` reads no `@AppStorage`. The Settings item presents `SettingsView(showDismiss: true)` as a sheet in its own `NavigationStack`, exactly as `SettingsButton` does today, so nothing is pushed.

## Current state

- `Hugo/Features/Settings/Views/SettingsButton.swift`: person.fill button, shows only when `sizeClass == nil || sizeClass == horizontalSizeClass`; its sheet is `NavigationStack { SettingsView(showDismiss: true) }.presentationDetents([.large])`. To be deleted.
- `Hugo/Features/Help/Views/HelpMenu.swift`: stays. It is used by five other screens. Do not edit it.
- `Hugo/Features/Help/Screens/HelpArticleListView.swift`: `List(HelpArticle.allCases)` with `NavigationLink { HelpView(for:presentation: .pushed) }` rows, `.readableListWidth()`, `.editorialNavigationTitle("help.menu.label")`. Its doc comment says "pushed from Settings".
- `Hugo/Features/Settings/Screens/SettingsView.swift` has `var showDismiss: Bool = false` and, in `.toolbar`, a `Button(role: .cancel) { dismiss() }` in `.cancellationAction` when set. Copy that pattern. Line 136, `NavigationLink(destination: HelpArticleListView())`, stays.
- `Hugo/Features/Help/Screens/HelpView.swift`: its sheet presentation uses `Button(role: .close) { dismiss() }` (renders the xmark icon) in `.topBarTrailing`. Copy this for the list's close button.
- `HelpArticle` (`Hugo/Features/Help/Domain/HelpArticle.swift`): `title: LocalizedStringResource`, `systemImage`, `Identifiable`, `Sendable`, `CaseIterable`; arrays `year`, `planner`, and others.
- Call sites (verified with `grep -rn "SettingsButton" Hugo`):
  - `OverviewView.swift:118-122`: `.toolbar { ToolbarItem { SettingsButton(sizeClass: .compact) } }`
  - `ServiceYearView.swift:132-138`: `ToolbarItem { HelpMenu(articles: HelpArticle.year) }`, `ToolbarSpacer(.fixed)`, `ToolbarItem { SettingsButton(sizeClass: .compact) }` (the year title/picker `ToolbarItem` above them stays)
  - `PlannerView.swift:109-115`: same shape with `HelpArticle.planner`
- Strings in `Hugo/Resources/Localizable.xcstrings`: `common.more` en "More" / da "Mere"; `help.menu.label` en "Help" / da "Hjælp" (its comment says "The question-mark menu in the toolbar"; still mostly true, you extend it in Step 4); `settings.title` en "Settings" / da "Indstillinger". Each entry has `comment` and `localizations` with `da` and `en` `stringUnit`s, `"state" : "translated"`.
- `HugoTests/Features/Help/Domain/HelpArticleTests.swift`: the structural pattern for tests (Swift Testing, `@testable import Hugo`, `struct ...Tests`).

## Rules copied from the skills (follow these)

- SwiftUI only, no `ObservableObject`/`@Published`/`@StateObject`/`@ObservedObject`. Local presentation state is `@State`. No `DispatchQueue`.
- Pure logic goes in `nonisolated` value types in a `Domain` folder; views stay visual. Project default isolation is MainActor, so mark pure types `nonisolated` (as `HelpArticle` is).
- Localization: literal keys in `Text("key")`, `Label("key", systemImage:)` and `Menu("key", systemImage:)` are localized automatically. For a `LocalizedStringResource` (such as `HelpArticle.title`) use `Text(article.title)`. Every new key gets English and Danish in `Localizable.xcstrings` with a translator comment.
- Toolbar buttons and menu items use icons (`systemImage`).
- `ForEach` over `Identifiable` items, never `id: \.self` on indices.
- 4-space indentation, no tabs. Every Swift file lives in a role folder (`Domain`, `Views`), no nesting.

## Commands you will need

| Purpose | Command | Expected |
|---|---|---|
| One suite | `Scripts/test-quick.sh HugoTests/TabMenuItemTests` | all pass |
| Full gate | `Scripts/verify.sh` | exit 0 |

## Scope

**In scope**:
- Create `Hugo/Features/TabMenu/Domain/TabMenuItem.swift`, `Hugo/Features/TabMenu/Views/TabMenu.swift`
- Create `HugoTests/Features/TabMenu/Domain/TabMenuItemTests.swift`
- Edit `OverviewView.swift`, `ServiceYearView.swift`, `PlannerView.swift`, `HelpArticleListView.swift`, `Hugo/Resources/Localizable.xcstrings`, `CODEMAP.md`, `plans/README.md`
- Delete `SettingsButton.swift`

**Out of scope**:
- `HelpMenu.swift` and the five screens that use it (`ServiceYearDetailView`, `ReportSettingsView`, `CategoryListView`, `AddCategoryView`, `SubmitReportView`).
- `AppRootView.swift` and its `isShowingSettingsSheet` sheet (the Cmd-comma command path stays).
- The Settings > Help row, `HelpView`, the Markdown articles, `AppTab`.
- The "hand-enter a report" item itself (only the hook for it).

## Steps

### Step 1: Model the menu content (pure logic)

Create `Hugo/Features/TabMenu/Domain/TabMenuItem.swift`:

```swift
import SwiftUI

/// The standard entries of the Tab menu, after any items a page adds itself.
/// To add a standard entry, add a case, return it from `items(...)`, and draw
/// it in `TabMenu`. Items for one page only go through `TabMenu`'s closure.
nonisolated enum TabMenuItem: Equatable, Identifiable, Sendable {
    /// A submenu with this tab's articles and, last, all articles.
    case help(articles: [HelpArticle])
    case settings

    var id: String {
        switch self {
        case .help: "help"
        case .settings: "settings"
        }
    }

    /// Settings shows only at compact width: at regular width the sidebar has a
    /// Settings tab (`AppTab.settings` is `.sidebarOnly`).
    static func items(
        helpArticles: [HelpArticle],
        horizontalSizeClass: UserInterfaceSizeClass?
    ) -> [TabMenuItem] {
        var items: [TabMenuItem] = [.help(articles: helpArticles)]
        if horizontalSizeClass == .compact {
            items.append(.settings)
        }
        return items
    }
}

/// What the Tab menu presents in its sheet. One `.sheet(item:)` serves all three.
nonisolated enum TabMenuSheet: Equatable, Identifiable, Sendable {
    case article(HelpArticle)
    case allHelp
    case settings

    var id: String {
        switch self {
        case .article(let article): "article-\(article.id)"
        case .allHelp: "allHelp"
        case .settings: "settings"
        }
    }
}
```

**Verify**: continue; this compiles in Step 2.

### Step 2: Build the view

Create `Hugo/Features/TabMenu/Views/TabMenu.swift`:

```swift
import SwiftUI

/// The ellipsis menu in the toolbar of a tab root. A page's own items come
/// first (passed as `pageItems`), then a divider, then Help and, at compact
/// width, Settings.
struct TabMenu<PageItems: View>: View {
    let helpArticles: [HelpArticle]
    private let pageItems: (() -> PageItems)?

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var presentedSheet: TabMenuSheet?

    init(helpArticles: [HelpArticle], @ViewBuilder pageItems: @escaping () -> PageItems) {
        self.helpArticles = helpArticles
        self.pageItems = pageItems
    }

    var body: some View {
        Menu {
            if let pageItems {
                pageItems()
                Divider()
            }
            ForEach(TabMenuItem.items(helpArticles: helpArticles, horizontalSizeClass: horizontalSizeClass)) { item in
                switch item {
                case .help(let articles): helpSubmenu(articles)
                case .settings:
                    Button { presentedSheet = .settings } label: {
                        Label("settings.title", systemImage: "switch.2")
                    }
                }
            }
        } label: {
            Label("common.more", systemImage: "ellipsis")
        }
        .sheet(item: $presentedSheet) { sheet in
            // article: HelpView(for: article.resourceName)
            // allHelp: NavigationStack { HelpArticleListView(showDismiss: true) }
            // settings: NavigationStack { SettingsView(showDismiss: true) }.presentationDetents([.large])
        }
    }
}

extension TabMenu where PageItems == EmptyView {
    /// A tab with no items of its own.
    init(helpArticles: [HelpArticle]) {
        self.helpArticles = helpArticles
        self.pageItems = nil
    }
}
```

Fill in the `.sheet` body with a `switch sheet` returning the three views in the comments. Details:
- `helpSubmenu(_ articles:)`: `Menu { ForEach(articles) { article in Button { presentedSheet = .article(article) } label: { Label { Text(article.title) } icon: { Image(systemName: article.systemImage) } } }; if !articles.isEmpty { Divider() }; Button { presentedSheet = .allHelp } label: { Label("help.menu.all", systemImage: "books.vertical") } } label: { Label("help.menu.label", systemImage: "questionmark.circle") }`
- Because `pageItems` is `let`, the extension init (which sets `self.pageItems = nil`) may need the property declared as `private let` with both inits in the same type body; if Swift rejects assigning in an extension of a generic type, move both inits into the struct body and keep the `where PageItems == EmptyView` constraint on the second via `extension` only for the signature. If that still fails, STOP and report.
- A page passes only non-empty `pageItems` (always at least one `Button` or `Menu`), so the divider never stands alone. Document this in the doc comment.
- Add a `#Preview` in a `NavigationStack` with `.toolbar { ToolbarItem { TabMenu(helpArticles: HelpArticle.year) { Button("Example", systemImage: "plus") {} } } }` and `.modelContainer(.preview)` (the AGENTS.md preview rule; `SettingsView` needs the container). Use `Text(verbatim:)`/`Button(verbatim:)`-free strings only in previews, or `verbatim:` to avoid new catalog keys.

**Verify**: `Scripts/test-quick.sh HugoTests/HelpArticleTests` builds and passes.

### Step 3: Let the all-help list be a sheet

Edit `HelpArticleListView.swift`: add `@Environment(\.dismiss) private var dismiss`, `var showDismiss: Bool = false`, and:

```swift
.toolbar {
    if showDismiss {
        ToolbarItem(placement: .topBarTrailing) {
            Button(role: .close) { dismiss() }
        }
    }
}
```

Change the doc comment to "Every help article in one list. Pushed from Settings, and shown in a sheet from the Tab menu." Settings' `NavigationLink(destination: HelpArticleListView())` stays unchanged.

**Verify**: `Scripts/test-quick.sh HugoTests/HelpArticleTests` passes.

### Step 4: Strings

In `Localizable.xcstrings`, in alphabetical position after `help.menu.label`, add key `help.menu.all`: en "All Help Articles", da "Alle hjælpeartikler", comment "Last item of the Help submenu in the Tab menu: opens the list of every help article.", state `translated`, same JSON shape as the neighbors. Change the `help.menu.label` comment to: "The Help submenu in the Tab menu, the question-mark menu on other screens, the Help row in Settings and the title of the list of all help articles. VoiceOver reads it." Do not change `common.more` or `settings.title`.

**Verify**: `python3 -c "import json;json.load(open('Hugo/Resources/Localizable.xcstrings'))"` exits 0.

### Step 5: Switch the three call sites

- `OverviewView.swift`: `ToolbarItem { TabMenu(helpArticles: []) }`
- `ServiceYearView.swift`: replace the `HelpMenu` item, the `ToolbarSpacer(.fixed)` and the `SettingsButton` item with one `ToolbarItem { TabMenu(helpArticles: HelpArticle.year) }`. Keep the title/picker item above them.
- `PlannerView.swift`: the same with `HelpArticle.planner`.

**Verify**: `grep -rn "SettingsButton" Hugo | grep -v "Settings/Views/SettingsButton.swift"` prints nothing; `grep -rn "HelpMenu(" Hugo/Features/Overview Hugo/Features/Planner` prints nothing; `grep -n "HelpMenu(" Hugo/Features/ServiceYear/Screens/ServiceYearView.swift` prints nothing (the detail screen keeps its own).

### Step 6: Delete the old button and update docs

`git rm Hugo/Features/Settings/Views/SettingsButton.swift` (if `Settings/Views/` is then empty, leave no empty folder). Edit `CODEMAP.md`: add `## Features/TabMenu` ("The ellipsis toolbar menu on the Overview, Planner and Service Year tab roots: page items passed by the tab, then Help and Settings. `TabMenuItem` and `TabMenuSheet` (Domain), `TabMenu` (Views). Tests: `HugoTests/Features/TabMenu/`."); add a task-table row "Add an item to a tab's menu | the tab's `TabMenu(helpArticles:) { ... }` call; a standard item for every tab: `Hugo/Features/TabMenu/Domain/TabMenuItem.swift` then `Views/TabMenu.swift`"; remove any `SettingsButton` mention; in `## Features/Help` append to `HelpArticleListView`'s note: "and the Tab menu's all-help sheet". Keep `HelpMenu` listed.

**Verify**: `grep -rn "SettingsButton" Hugo CODEMAP.md AGENTS.md CONTEXT.md` prints nothing.

### Step 7: Tests

Create `HugoTests/Features/TabMenu/Domain/TabMenuItemTests.swift` (Swift Testing, pattern from `HelpArticleTests.swift`, `struct TabMenuItemTests`):
1. Compact width, `HelpArticle.year`: `items == [.help(articles: HelpArticle.year), .settings]` (Help first).
2. Regular width: only `.help`.
3. `horizontalSizeClass: nil`: only `.help`.
4. Empty articles (Overview): the first item is `.help(articles: [])`.
5. `TabMenuSheet` ids are unique across `.allHelp`, `.settings` and `.article(x)` for every `HelpArticle`.

**Verify**: `Scripts/test-quick.sh HugoTests/TabMenuItemTests` passes.

### Step 8: Gate

Run `Scripts/verify.sh`.

## How Service Year adds its own item later (illustration only, do NOT implement)

When the owner adds backfilling, the only change is at the call site in `ServiceYearView.swift`:

```swift
ToolbarItem {
    TabMenu(helpArticles: HelpArticle.year) {
        Button("year.menu.handEnterReport", systemImage: "square.and.pencil") {
            isHandEnteringReport = true   // state and sheet live in ServiceYearView
        }
    }
}
```

The item appears above a divider, then Help and Settings. Several items, a nested `Menu`, or `if` conditions all work inside the closure, as long as it never produces nothing (the divider would then stand alone). `TabMenu` and `TabMenuItem` need no change.

## Done criteria

- [ ] `Scripts/verify.sh` exits 0
- [ ] `grep -rn "SettingsButton" Hugo` prints nothing and the file is deleted
- [ ] `HelpMenu.swift` and its five other call sites are unchanged (`git diff --stat` shows none of them)
- [ ] `help.menu.all` exists with en and da values
- [ ] `CODEMAP.md` lists `Features/TabMenu`
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` row updated
- [ ] Owner checks (not machine-checkable), reported as pending in your final message: on the iPhone the ellipsis menu on Overview, Planner and Service Year shows Help then Settings; Overview's Help submenu holds only "All Help Articles"; the all-help sheet opens, pushes an article and closes with the xmark; Settings opens as before; on the iPad (regular width) the three tabs show only Help and the other five screens still show their question mark.

## STOP conditions

- The call-site excerpts above do not match the live code.
- `TabMenu` cannot present its sheet from inside a toolbar `Menu` (the sheet never appears). Do not move sheets to the call sites; report.
- The generic `TabMenu` with an `EmptyView` convenience init will not compile after the fallback in Step 2.
- `Scripts/verify.sh` fails twice after a reasonable fix.

## Maintenance notes

- A page's own items go through the closure; a new item for every tab goes into `TabMenuItem`, `items(...)`, the view and a test row.
- If the menu is ever wanted on a pushed page or sheet, revisit the nested-sheet rule (project memory: prefer push) and the `@AppStorage` rule before adding it.
