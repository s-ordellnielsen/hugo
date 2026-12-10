# Plan 179: Render help pages with Hugo's own Markdown renderer

> **Executor instructions**: Follow this plan step by step. Run every verification command and confirm the expected result before moving to the next step. If anything in "STOP conditions" occurs, stop and report. When done, update the status row for this plan in `plans/README.md` unless a reviewer dispatched you and told you they maintain the index.
>
> **Tier**: Medium (the Help feature plus one dependency swap and one DesignSystem modifier, no schema or CloudKit change). Runs as one Sonnet pass.
>
> **Drift check (run first)**: `git diff --stat 5b890c0..HEAD -- Hugo/Features/Help Hugo/DesignSystem/Modifiers/EditorialNavigationTitle.swift Hugo/Resources/Markdown Hugo.xcodeproj/project.pbxproj`
> If any of these changed, compare the excerpts below with the live code first; on a mismatch, STOP.

## Status

- **Priority**: P2
- **Effort**: M + owner
- **Risk**: LOW (one screen; the Privacy Policy and Terms of Use also use it)
- **Depends on**: none
- **Category**: ui
- **Planned at**: commit `5b890c0`, 2026-12-10
- **Issue**: [SLN-356](https://linear.app/sebastianln/issue/SLN-356)
- **Result**: DONE in fd3ba8a, 2026-12-10, owner check passed on the iPhone. Deviations: the package swap is in the same commit as the code (neither builds alone); links are underlined, because the app tint is `.primary`; the lead paragraph gets `regular` extra bottom padding; the bundled-file test walks the app bundle instead of the source tree (the `#filePath` version hung in the simulator).

## Why this matters

Help pages render through MarkdownUI's default theme and look unlike the rest of Hugo. MarkdownUI is in maintenance mode, styles text through its own type system, and cannot place a custom block (later: interactive views) inside an article. We keep Markdown as the writing format, parse it with Apple's `swift-markdown`, and render the parsed blocks with our own SwiftUI views and `HugoLayout` tokens.

The owner approved the look from a simulator mockup on 2026-12-10 (style A, "Article"). Screenshots: https://claude.ai/artifact/QUVuDEdiwkmBNsT5NhCksY

Interactive blocks (`@Directive` syntax) and links between articles are **out of scope**. A later plan adds them.

## Current state

- `Hugo/Features/Help/Screens/HelpView.swift`: `import MarkdownUI`. `init(for resourceName: String, bundle: Bundle = .main, presentation: Presentation = .sheet)`. `.sheet` wraps `page` in a `NavigationStack` with a `Button(role: .close)`; `.pushed` applies `.navigationBarTitleDisplayMode(.inline)`. `page` switches on `ContentState` (`.loading` → `ProgressView`, `.loaded(content: String)` → `ScrollView { Markdown(content).frame(maxWidth: .infinity, alignment: .leading).padding() }`, `.unavailable` → `ContentUnavailableView("help.unavailable.title", …)`), with `.background(Color(.systemGroupedBackground))` and `.task(id: loadID) { await loadContent() }`. `loadContent()` reads the `.md` file in `Task.detached(priority: .utility)` and logs failures with `Logger` category "Help". No navigation title is set today; the `#` line renders as body text.
- Callers (unchanged by this plan): `HelpMenu` (sheet), `HelpArticleListView` (pushed), `SettingsView` lines 150 and 155 (pushed, for `LegalPage.privacyPolicy` and `.termsOfUse`).
- Markdown files: `Hugo/Resources/Markdown/Help/{Base,da}.lproj/{TargetThisMonth,FieldServiceAndCredit,RoundingRule}.md` and `Hugo/Resources/Markdown/Legal/{Base,da}.lproj/{PrivacyPolicy,TermsOfUse}.md`. Together they use: one `#` title, `##`, `###` (once), paragraphs, `-` bullet lists, `**bold**`, and one `[text](mailto:…)` link in each legal file.
- `Hugo/DesignSystem/Modifiers/EditorialNavigationTitle.swift`: `editorialNavigationTitle(_:)` sets `navigationTitle`, inline display mode, and a `.principal` toolbar item showing a private `EditorialNavigationTitle` view (serif headline, bold, `lineLimit(1)`, `minimumScaleFactor(0.75)`, `.dynamicTypeSize(...DynamicTypeSize.xxxLarge)`, `.accessibilityShowsLargeContentViewer()`).
- Package: `Hugo.xcodeproj/project.pbxproj` references `XCRemoteSwiftPackageReference "swift-markdown-ui"` (id `E02102A2302624F200108377`, line ~1053) and product `MarkdownUI` (id `E02102A3302624F200108377`, line ~1064), linked into the app target only (build file `E02102A4302624F200108377`). `README.md` line 74: "The only Swift package dependency is MarkdownUI, used by the help screen."
- Tokens: `HugoLayout.Spacing` (`tight` 4, `compact` 8, `regular` 12, `spacious` 16, `roomy` 20, `section` 32), `HugoLayout.CornerRadius.compactCard` (24), `HugoLayout.Size.labelReservedIconWidth` (24), `Color.hugoAccent`, `Motion.value` (`.smooth(duration: 0.25)`), `.readableContentWidth()`.
- Reference for side margins that narrow at accessibility sizes: `Hugo/Features/Onboarding/Views/OnboardingPageLayout.swift` (`sideMargin`).

## The look (approved)

- Page background `Color(.systemGroupedBackground)`. Cards (alerts and quotes) `Color(.secondarySystemGroupedBackground)`, `.rect(cornerRadius: HugoLayout.CornerRadius.compactCard)`, padding `HugoLayout.Spacing.roomy`, full width.
- Content column: horizontal padding `roomy`, `spacious` when `dynamicTypeSize.isAccessibilitySize`; vertical padding `regular`; `.readableContentWidth()` on the content inside the `ScrollView`.
- Title (the `#` heading): in the page as `.font(.system(.largeTitle, design: .serif, weight: .bold))`, `.isHeader` trait. Also the navigation title. The bar shows the serif title only after the page title has scrolled under the bar, fading with `Motion.value`.
- Lead: if the first block of the document (before any `##`) is a paragraph, show it in `.title3` with `.secondary` foreground.
- `##`: `.system(.title2, design: .serif, weight: .bold)`. `###`: `.system(.title3, design: .serif, weight: .bold)`. Both `.isHeader`. `####` and deeper render like `###`.
- Body: `.body`, SF Pro (the system font). Bold, italic, inline code and links come from the inline Markdown.
- Spacing: sections (`##` blocks) `section` apart; blocks inside a section `regular` apart; a `###` gets `compact` extra top padding.
- Bullet list: a `hugoAccent` filled circle, 7 pt scaled with `@ScaledMetric(relativeTo: .body)`, aligned to the text's first baseline, `regular` gap to the text, items `compact` apart, hidden from VoiceOver. Ordered list: the number and a period, `.monospacedDigit()`, `.secondary`, in a column of `@ScaledMetric` width so text lines up. Nested lists indent by the same marker width.
- Plain `>` quote: a card with the quote's blocks, no symbol.
- GitHub alerts, `> [!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]`, `[!CAUTION]` (marker case-insensitive): a card with the symbol on the leading side, a `.headline` title, and the content below the title in `.body`.

  | Kind | Symbol | Color | Title key | English | Danish |
  |---|---|---|---|---|---|
  | note | `info.circle.fill` | `.hugoAccent` | `help.alert.note` | Note | Bemærk |
  | tip | `lightbulb.fill` | `.hugoAccent` | `help.alert.tip` | Tip | Tip |
  | important | `exclamationmark.circle.fill` | `.hugoAccent` | `help.alert.important` | Important | Vigtigt |
  | warning | `exclamationmark.triangle.fill` | `.orange` | `help.alert.warning` | Warning | Advarsel |
  | caution | `exclamationmark.octagon.fill` | `.red` | `help.alert.caution` | Caution | Forsigtig |

  Symbol `.font(.title3)` in a frame of `@ScaledMetric(relativeTo: .title3)` width `HugoLayout.Size.labelReservedIconWidth`, so text in all alerts lines up. `HStack(alignment: .firstTextBaseline, spacing: regular)`; title and content in a `VStack(alignment: .leading, spacing: tight)`. The card is one VoiceOver element (`.accessibilityElement(children: .combine)`), symbol hidden.
- Thematic break (`---`): `Divider()`.
- Anything else (tables, code blocks, images, HTML): render its plain text as a paragraph, so no text disappears.

## Steps

### 1. Swap the package

Replace MarkdownUI with `https://github.com/swiftlang/swift-markdown` (product `Markdown`), "Up to Next Minor" from its latest release tag (swift-markdown is pre-1.0, so check the tags with `git ls-remote --tags https://github.com/swiftlang/swift-markdown`). Edit `project.pbxproj` in place: keep the three object ids, change `repositoryURL`, the `requirement` block, the `productName` (`Markdown`) and the `/* … */` comments. Then run `xcodebuild -resolvePackageDependencies -project Hugo.xcodeproj -scheme Debug` and confirm `Package.resolved` lists `swift-markdown` and `swift-cmark` and no longer lists `swift-markdown-ui` or its dependencies (`networkimage`, `swift-cmark` from gonzalezreal if present).

Update `README.md` line 74 to: "The only Swift package dependency is swift-markdown (Apple), which parses the help and legal pages."

### 2. Domain: the parsed document

New `Hugo/Features/Help/Domain/HelpDocument.swift`, all `nonisolated`, `Sendable`, `Equatable`:

```swift
nonisolated struct HelpDocument: Sendable, Equatable {
    /// The text of the first `#` heading, or nil if the file has none.
    var title: String?
    /// Blocks before the first `##`, then one section per `##`.
    var sections: [HelpSection]
}

nonisolated struct HelpSection: Identifiable, Sendable, Equatable {
    let id: Int
    var heading: AttributedString?   // nil for the leading section
    var blocks: [HelpBlock]
}

nonisolated enum HelpBlock: Identifiable, Sendable, Equatable {
    case paragraph(id: Int, text: AttributedString)
    case subheading(id: Int, text: AttributedString)      // ### and deeper
    case list(id: Int, ordered: Bool, startIndex: Int, items: [HelpListItem])
    case quote(id: Int, blocks: [HelpBlock])
    case alert(id: Int, kind: HelpAlertKind, blocks: [HelpBlock])
    case divider(id: Int)
    var id: Int { … }
}

nonisolated struct HelpListItem: Identifiable, Sendable, Equatable {
    let id: Int
    var blocks: [HelpBlock]
}

nonisolated enum HelpAlertKind: String, CaseIterable, Sendable {
    case note, tip, important, warning, caution
    var title: LocalizedStringResource { … }   // keys from the table above, with translator comments
    var systemImage: String { … }
}
```

Ids are a counter the parser increments for every section, block and list item, so `ForEach` gets stable, unique ids. Do not use array indices as ids. Keep the color out of Domain: the view maps `HelpAlertKind` to a `Color`.

Add the five `help.alert.*` keys to `Hugo/Resources/Localizable.xcstrings` with English and Danish values from the table, and comments such as "Title of a note box in a help article."

### 3. Domain: the parser

New `Hugo/Features/Help/Domain/HelpDocumentParser.swift`: `nonisolated enum HelpDocumentParser { static func parse(_ markdown: String) -> HelpDocument }`, using `import Markdown` and `Document(parsing: markdown)`.

- The first level-1 `Heading` sets `title` (its `plainText`) and is not rendered. Any later level-1 heading is treated as level 2.
- Each level-2 heading starts a new `HelpSection` with `heading` set; blocks before the first one go into a leading section with `heading == nil`. Omit the leading section if it has no blocks.
- Inline content becomes an `AttributedString` built by walking the inline children: `Text` appends its string; `Strong` adds `inlinePresentationIntent .stronglyEmphasized`; `Emphasis` adds `.emphasized`; `InlineCode` adds `.code`; `Link` sets `.link` to its destination URL; `SoftBreak` appends a space; `LineBreak` appends `"\n"`; anything else appends its `plainText`. Nested styles combine (bold inside a link keeps both).
- Alerts: a `BlockQuote` is an alert when the plain text of its first `Paragraph`, up to the first `SoftBreak` or `LineBreak`, trimmed, matches `[!KIND]` for one of the five kinds, ignoring case. Compare against the concatenated text, not a single `Text` node: cmark splits `[` and `]` into separate text nodes. Drop the marker and the break after it from that paragraph; if nothing is left, drop the paragraph. The remaining blocks are the alert's content. Any other `BlockQuote`, including `[!UNKNOWN]`, is a `.quote`.
- `ListItem` children become `HelpListItem.blocks`, so nested lists work. `OrderedList.startIndex` becomes `startIndex` (1 for unordered).
- `ThematicBreak` → `.divider`. Any other block → `.paragraph` with the block's plain text (use `format()` for a `Table` or `CodeBlock` if `plainText` is empty).

### 4. DesignSystem: hide the editorial title until needed

In `EditorialNavigationTitle.swift`, add an overload parameter `isVisible: Bool = true` to both `editorialNavigationTitle` functions and pass it to `EditorialNavigationTitle`, which applies `.opacity(isVisible ? 1 : 0)` and `.accessibilityHidden(!isVisible)`. Existing callers do not change. Update the doc comment: help pages use it with `isVisible` so the bar shows the title once the page title has scrolled away.

### 5. Views

New `Hugo/Features/Help/Views/HelpDocumentView.swift`: `struct HelpDocumentView: View { let document: HelpDocument; … }`. It shows the page title (if any), then `ForEach(document.sections)`; each section shows its heading and `ForEach(section.blocks) { HelpBlockView(block: $0, isLead: …) }`. Lead rule: the first block of the first section, when that section has no heading and the block is a `.paragraph`. Put `HelpBlockView` (a `switch` over `HelpBlock`, recursive for list items, quotes and alerts) and the list row views in the same file as private structs; factor each case into its own small `View` struct rather than one large `@ViewBuilder` function.

`HelpDocumentView` reports the page title's height with `onGeometryChange(for: CGFloat.self)` through a `Binding<CGFloat>` or a closure-free value the screen can read. Simplest: the screen owns the `ScrollView` and passes `titleHeight` back by `@Binding`.

New `Hugo/Features/Help/Views/HelpCallout.swift`: the card used by `.quote` (no symbol) and `.alert` (symbol, title). It takes an optional `HelpAlertKind` and the content as a `@ViewBuilder`. The `HelpAlertKind` → `Color` mapping lives here (`.hugoAccent` for note, tip, important; `.orange` for warning; `.red` for caution).

Rules for these views:
- `Text(attributedString)` for inline text, `.fixedSize(horizontal: false, vertical: true)` on multi-line text.
- Use `LocalizedStringResource` from `HelpAlertKind.title` via `Text(kind.title)`. No hard-coded user-facing strings.
- Use `.leading`/`.trailing`, never left/right.
- No `AnyView`. No `GeometryReader`.
- Previews: a `#Preview` that parses a short sample string containing every block type, including all five alerts and a plain quote.

### 6. Screen

Rewrite `HelpView.swift`:
- Remove `import MarkdownUI`. `ContentState.loaded` holds a `HelpDocument`. Parse inside the existing detached task, right after reading the file (`HelpDocumentParser.parse(content)`).
- `.loaded`: `ScrollView { HelpDocumentView(document:, titleHeight: $titleHeight).padding(.horizontal, sideMargin).padding(.vertical, HugoLayout.Spacing.regular).readableContentWidth() }` with `.onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > titleHeight } action: { _, isPastTitle in withAnimation(Motion.value) { showsBarTitle = isPastTitle } }`.
- Title: when loaded and `document.title` is non-nil, apply `.editorialNavigationTitle(title, isVisible: showsBarTitle)`. This sets `navigationTitle` too, so the back-button menu and VoiceOver keep the title. Keep the sheet's close button.
- Keep `.background(Color(.systemGroupedBackground))`, the `.task(id: loadID)`, the logger and the unavailable state.

### 7. Content

In `Hugo/Resources/Markdown/Help/Base.lproj/RoundingRule.md` and `da.lproj/RoundingRule.md`, replace the `## Important` section (heading plus its three paragraphs) with an `> [!IMPORTANT]` alert holding the same three paragraphs, each prefixed with `> ` and separated by `>` lines. Do not change any wording. No other content changes.

### 8. Tests

New `HugoTests/Features/Help/Domain/HelpDocumentParserTests.swift` (Swift Testing). Cover:
- The `#` heading becomes `title` and is not in any section; a file without `#` has `title == nil`.
- Blocks before the first `##` form a leading section with `heading == nil`; each `##` starts a section; `###` becomes `.subheading`.
- `**bold**` carries `.stronglyEmphasized`; `[text](mailto:a@b.c)` carries `.link`.
- Bullet and ordered lists, including a nested list and an ordered list starting at 3.
- Each of the five alert markers, in upper and lower case, with content on the following lines; a marker alone in its quote; `> [!UNKNOWN]` stays a `.quote`; a plain quote is a `.quote`.
- A fenced code block becomes a `.paragraph` containing its code text.
- All ids in a parsed document are unique.
- Every help and legal Markdown file in the app bundle (`Bundle.main`, both localizations, enumerate `.md` resources under each `.lproj`) parses to a document with a non-nil title and at least one section. If the test bundle cannot reach the files this way, read them from the source tree with `#filePath` instead.

### 9. Docs

Update `CODEMAP.md` "Features/Help": add `HelpDocument` and `HelpDocumentParser` (Domain), `HelpDocumentView` and `HelpCallout` (Views); say the files are Markdown parsed by swift-markdown, and list the supported syntax: `#` title, `##`/`###`, paragraphs, lists, bold/italic/code/links, `>` quotes as cards, GitHub alerts (`> [!NOTE]` and the other four). Update the "Add a help article" task row to mention the alert syntax.

## Verification

1. `Scripts/test-quick.sh HugoTests/HelpDocumentParserTests` passes.
2. `grep -rn "MarkdownUI" Hugo HugoTests README.md CODEMAP.md` returns nothing.
3. `Scripts/verify.sh` exits 0.
4. Commit on `main` with semantic messages, for example `build(help): replace MarkdownUI with swift-markdown` and `feat(help): own renderer with serif headings and alert cards`.

## STOP conditions

- `swift-markdown` fails to build under the project's Swift 6 settings, or needs a build setting change on the app target.
- The parser cannot tell alert markers apart without editing the Markdown files beyond step 7.
- `verify.sh` fails for a reason outside the files this plan touches.

## Owner checks (on device)

- Open each help article from Settings > Help and from a help menu (sheet): serif title in the page, title fades into the bar on scroll, close button works in the sheet.
- RoundingRule shows the Important alert card, in English and Danish.
- Privacy Policy and Terms of Use: the email link opens Mail.
- Largest accessibility text size: margins narrow, alert text still lines up, nothing clips.
- Dark mode.
