import SwiftUI

/// A parsed help page: the page title, then each section. The screen owns the
/// scroll view and reads `titleHeight` to know when the title has scrolled
/// under the navigation bar.
/// Spacing of a help page. Articles are read, not scanned, so they get more
/// room than a list or a form.
private enum HelpSpacing {
    /// Between the page title and the first section.
    static let belowTitle = HugoLayout.Spacing.section + HugoLayout.Spacing.compact
    /// Between two sections.
    static let betweenSections = HugoLayout.Spacing.section + HugoLayout.Spacing.regular
    /// Between blocks of a section, and between a heading and its first block.
    static let betweenBlocks = HugoLayout.Spacing.spacious
    /// Extra room above and below a card, so it stands apart from the text.
    static let aroundCard = HugoLayout.Spacing.compact
    /// Extra leading between the lines of a paragraph.
    static let betweenLines = HugoLayout.Spacing.tight / 2
    /// Between the items of a list.
    static let betweenListItems = HugoLayout.Spacing.regular
}

struct HelpDocumentView: View {
    let document: HelpDocument
    @Binding var titleHeight: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: HelpSpacing.belowTitle) {
            if let title = document.title {
                Text(title)
                    .font(.system(.largeTitle, design: .serif, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.height
                    } action: { height in
                        titleHeight = height
                    }
            }

            VStack(alignment: .leading, spacing: HelpSpacing.betweenSections) {
                ForEach(Array(document.sections.enumerated()), id: \.element.id) { offset, section in
                    HelpSectionView(section: section, hasLead: offset == 0)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct HelpSectionView: View {
    let section: HelpSection
    let hasLead: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: HelpSpacing.betweenBlocks) {
            if let heading = section.heading {
                Text(heading)
                    .font(.system(.title2, design: .serif, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ForEach(Array(section.blocks.enumerated()), id: \.element.id) { offset, block in
                HelpBlockView(
                    block: block,
                    isLead: hasLead && section.heading == nil && offset == 0
                )
            }
        }
    }
}

private struct HelpBlockView: View {
    let block: HelpBlock
    var isLead = false

    var body: some View {
        switch block {
        case .paragraph(_, let text):
            HelpParagraphView(text: text, isLead: isLead)

        case .subheading(_, let text):
            Text(text)
                .font(.system(.title3, design: .serif, weight: .bold))
                .accessibilityAddTraits(.isHeader)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, HugoLayout.Spacing.regular)

        case .list(_, let ordered, let startIndex, let items):
            HelpListView(ordered: ordered, startIndex: startIndex, items: items)

        case .quote(_, let blocks):
            HelpCallout {
                HelpBlocksView(blocks: blocks)
            }
            .padding(.vertical, HelpSpacing.aroundCard)

        case .alert(_, let kind, let blocks):
            HelpCallout(kind: kind) {
                HelpBlocksView(blocks: blocks)
            }
            .padding(.vertical, HelpSpacing.aroundCard)

        case .divider:
            Divider()

        case .example(_, let example):
            switch example {
            case .rounding(let rule, let minutes):
                HelpRoundingExampleView(rule: rule, minutes: minutes)
            case .creditLimit:
                HelpCreditLimitExampleView()
                    .padding(.vertical, HelpSpacing.aroundCard)
            case .reportMessage:
                HelpReportMessageExampleView()
                    .padding(.vertical, HelpSpacing.aroundCard)
            case .plannerDay:
                HelpPlannerDayExampleView()
                    .padding(.vertical, HelpSpacing.aroundCard)
            case .yearTotal:
                HelpYearTotalExampleView()
                    .padding(.vertical, HelpSpacing.aroundCard)
            }
        }
    }
}

private struct HelpBlocksView: View {
    let blocks: [HelpBlock]

    var body: some View {
        VStack(alignment: .leading, spacing: HelpSpacing.betweenBlocks) {
            ForEach(blocks) { block in
                HelpBlockView(block: block)
            }
        }
    }
}

private struct HelpParagraphView: View {
    let text: AttributedString
    let isLead: Bool

    var body: some View {
        if isLead {
            Text(underliningLinks(in: text))
                .font(.title3)
                .lineSpacing(HelpSpacing.betweenLines)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                // Sets the lead apart from what follows it in the same section.
                .padding(.bottom, HugoLayout.Spacing.regular)
        } else {
            Text(underliningLinks(in: text))
                .font(.body)
                .lineSpacing(HelpSpacing.betweenLines)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The app's tint is `.primary`, so a link would look like plain text.
    /// The underline marks it as something to tap.
    private func underliningLinks(in text: AttributedString) -> AttributedString {
        var text = text
        for run in text.runs where run.link != nil {
            text[run.range].underlineStyle = .single
        }
        return text
    }
}

private struct HelpListView: View {
    let ordered: Bool
    let startIndex: Int
    let items: [HelpListItem]

    var body: some View {
        VStack(alignment: .leading, spacing: HelpSpacing.betweenListItems) {
            ForEach(Array(items.enumerated()), id: \.element.id) { offset, item in
                HStack(alignment: .firstTextBaseline, spacing: HugoLayout.Spacing.regular) {
                    if ordered {
                        HelpOrderedMarker(number: startIndex + offset)
                    } else {
                        HelpBulletMarker()
                    }
                    HelpBlocksView(blocks: item.blocks)
                }
            }
        }
    }
}

private struct HelpBulletMarker: View {
    @ScaledMetric(relativeTo: .body) private var diameter = 7

    var body: some View {
        // The hidden text gives the circle the first line's height and baseline.
        Text(verbatim: " ")
            .hidden()
            .overlay {
                Circle()
                    .fill(Color.hugoAccent)
                    .frame(width: diameter, height: diameter)
            }
            .frame(width: diameter)
            .accessibilityHidden(true)
    }
}

private struct HelpOrderedMarker: View {
    let number: Int

    @ScaledMetric(relativeTo: .body) private var width = 24

    var body: some View {
        Text("\(number).")
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .frame(minWidth: width, alignment: .trailing)
    }
}

#Preview {
    @Previewable @State var titleHeight: CGFloat = 0

    let sample = """
        # Sample article

        A short lead paragraph that introduces the page.

        ## First section

        Body text with **bold**, *italic*, `code` and a [link](mailto:a@example.com).

        ### A smaller heading

        - First bullet
        - Second bullet
            - Nested bullet

        3. Third
        4. Fourth

        > A plain quote.

        > [!NOTE]
        > A note.

        > [!TIP]
        > A tip.

        > [!IMPORTANT]
        > Something important.
        >
        > A second paragraph.

        > [!WARNING]
        > A warning.

        > [!CAUTION]
        > A caution.

        ---

        @RoundingExample(rule: up, minutes: 90)

        @CreditLimitExample

        @ReportMessageExample

        @PlannerDayExample

        @YearTotalExample

        ## Second section

        More text.
        """

    ScrollView {
        HelpDocumentView(
            document: HelpDocumentParser.parse(sample),
            titleHeight: $titleHeight
        )
        .padding()
    }
    .background(Color(.systemGroupedBackground))
}
