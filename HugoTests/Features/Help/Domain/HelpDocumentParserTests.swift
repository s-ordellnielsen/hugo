import Foundation
import Testing

@testable import Hugo

struct HelpDocumentParserTests {
    private func allBlocks(in document: HelpDocument) -> [HelpBlock] {
        document.sections.flatMap { flatten($0.blocks) }
    }

    private func flatten(_ blocks: [HelpBlock]) -> [HelpBlock] {
        blocks.flatMap { block -> [HelpBlock] in
            switch block {
            case .list(_, _, _, let items):
                [block] + items.flatMap { flatten($0.blocks) }
            case .quote(_, let inner), .alert(_, _, let inner):
                [block] + flatten(inner)
            default:
                [block]
            }
        }
    }

    private func plain(_ text: AttributedString) -> String {
        String(text.characters)
    }

    @Test func titleIsNotRenderedAndMissingTitleIsNil() {
        let document = HelpDocumentParser.parse("# Title\n\nBody")
        #expect(document.title == "Title")
        #expect(document.sections.count == 1)
        #expect(document.sections[0].heading == nil)
        #expect(HelpDocumentParser.parse("Just text").title == nil)
    }

    @Test func sectionsAndSubheadings() {
        let document = HelpDocumentParser.parse(
            "# T\n\nLead\n\n## One\n\nText\n\n### Small\n\n## Two\n\nMore"
        )
        #expect(document.sections.count == 3)
        #expect(document.sections[0].heading == nil)
        #expect(plain(document.sections[1].heading ?? "") == "One")
        guard case .subheading(_, let text) = document.sections[1].blocks[1] else {
            Issue.record("Expected a subheading")
            return
        }
        #expect(plain(text) == "Small")
        #expect(plain(document.sections[2].heading ?? "") == "Two")
    }

    @Test func noLeadingSectionWhenFileStartsWithSection() {
        let document = HelpDocumentParser.parse("# T\n\n## One\n\nText")
        #expect(document.sections.count == 1)
        #expect(document.sections[0].heading != nil)
    }

    @Test func inlineStyles() {
        let document = HelpDocumentParser.parse("**bold** and [mail](mailto:a@b.c)")
        guard case .paragraph(_, let text) = document.sections[0].blocks[0] else {
            Issue.record("Expected a paragraph")
            return
        }
        let runs = Array(text.runs)
        #expect(runs.contains { $0.inlinePresentationIntent == .stronglyEmphasized })
        #expect(runs.contains { $0.link == URL(string: "mailto:a@b.c") })
    }

    @Test func listsIncludingNestedAndOffsetStart() {
        let document = HelpDocumentParser.parse(
            "- One\n  - Inner\n- Two\n\n3. Three\n4. Four"
        )
        let blocks = document.sections[0].blocks
        guard case .list(_, let ordered, _, let items) = blocks[0] else {
            Issue.record("Expected a list")
            return
        }
        #expect(!ordered)
        #expect(items.count == 2)
        #expect(items[0].blocks.count == 2)
        guard case .list = items[0].blocks[1] else {
            Issue.record("Expected a nested list")
            return
        }
        guard case .list(_, let isOrdered, let start, let numbered) = blocks[1] else {
            Issue.record("Expected an ordered list")
            return
        }
        #expect(isOrdered)
        #expect(start == 3)
        #expect(numbered.count == 2)
    }

    @Test(arguments: HelpAlertKind.allCases)
    func alertMarkersAnyCase(kind: HelpAlertKind) {
        for marker in [kind.rawValue.uppercased(), kind.rawValue] {
            let document = HelpDocumentParser.parse("> [!\(marker)]\n> First line\n>\n> Second")
            guard case .alert(_, let parsed, let blocks) = document.sections[0].blocks[0] else {
                Issue.record("Expected an alert for \(marker)")
                continue
            }
            #expect(parsed == kind)
            #expect(blocks.count == 2)
            if case .paragraph(_, let text) = blocks[0] {
                #expect(plain(text) == "First line")
            }
        }
    }

    @Test func alertMarkerAloneHasNoContent() {
        let document = HelpDocumentParser.parse("> [!NOTE]")
        guard case .alert(_, .note, let blocks) = document.sections[0].blocks[0] else {
            Issue.record("Expected an alert")
            return
        }
        #expect(blocks.isEmpty)
    }

    @Test func unknownMarkerAndPlainQuoteStayQuotes() {
        for source in ["> [!UNKNOWN]\n> Text", "> Just a quote"] {
            let document = HelpDocumentParser.parse(source)
            guard case .quote = document.sections[0].blocks[0] else {
                Issue.record("Expected a quote for \(source)")
                continue
            }
        }
    }

    @Test func codeBlockKeepsItsText() {
        let document = HelpDocumentParser.parse("```\nlet x = 1\n```")
        guard case .paragraph(_, let text) = document.sections[0].blocks[0] else {
            Issue.record("Expected a paragraph")
            return
        }
        #expect(plain(text).contains("let x = 1"))
    }

    @Test func idsAreUnique() {
        let document = HelpDocumentParser.parse(
            "# T\n\nLead\n\n## A\n\n- x\n  - y\n\n> [!TIP]\n> t\n\n---\n\n## B\n\n1. z"
        )
        var ids = document.sections.map(\.id)
        for block in allBlocks(in: document) {
            ids.append(block.id)
            if case .list(_, _, _, let items) = block {
                ids += items.map(\.id)
            }
        }
        #expect(Set(ids).count == ids.count)
    }

    private func examples(in document: HelpDocument) -> [HelpExample] {
        allBlocks(in: document).compactMap { block in
            if case .example(_, let example) = block { example } else { nil }
        }
    }

    @Test func roundingDirectiveBecomesAnExampleBlock() {
        let document = HelpDocumentParser.parse("# T\n\n## S\n\n@RoundingExample(rule: transfer, minutes: 90)\n")
        #expect(examples(in: document) == [.rounding(rule: .transfer, minutes: 90)])
    }

    @Test func creditLimitDirectiveBecomesAnExampleBlock() {
        let document = HelpDocumentParser.parse("# T\n\n@CreditLimitExample\n")
        #expect(examples(in: document) == [.creditLimit])
    }

    @Test func reportMessageDirectiveBecomesAnExampleBlock() {
        let document = HelpDocumentParser.parse("# T\n\n@ReportMessageExample\n")
        #expect(examples(in: document) == [.reportMessage])
    }

    @Test func plannerDayDirectiveBecomesAnExampleBlock() {
        let document = HelpDocumentParser.parse("# T\n\n@PlannerDayExample\n")
        #expect(examples(in: document) == [.plannerDay])
    }

    @Test func yearTotalDirectiveBecomesAnExampleBlock() {
        let document = HelpDocumentParser.parse("# T\n\n@YearTotalExample\n")
        #expect(examples(in: document) == [.yearTotal])
    }

    @Test func yearTotalDirectiveIgnoresArguments() {
        let document = HelpDocumentParser.parse("First\n\n@YearTotalExample(rule: up)\n\nSecond")
        #expect(examples(in: document) == [.yearTotal])
    }

    @Test func unknownDirectiveProducesNoBlock() {
        let document = HelpDocumentParser.parse("First\n\n@Nope(a: b)\n\nSecond")
        let blocks = allBlocks(in: document)
        #expect(blocks.count == 2)
        #expect(examples(in: document).isEmpty)
    }

    @Test(arguments: [
        "@RoundingExample(rule: sideways, minutes: 90)",
        "@RoundingExample(rule: up, minutes: abc)",
        "@RoundingExample(rule: up, minutes: 0)",
        "@RoundingExample(rule: up)",
        "@RoundingExample()",
    ])
    func invalidRoundingArgumentsProduceNoBlock(source: String) {
        let document = HelpDocumentParser.parse("First\n\n\(source)\n\nSecond")
        #expect(examples(in: document).isEmpty)
    }

    /// The tests run inside the app, so the app bundle holds every help
    /// and legal file in both localizations.
    @Test func everyBundledArticleParses() throws {
        let enumerator = try #require(
            FileManager.default.enumerator(at: Bundle.main.bundleURL, includingPropertiesForKeys: nil)
        )
        var count = 0
        for case let url as URL in enumerator where url.pathExtension == "md" {
            let name = "\(url.deletingLastPathComponent().lastPathComponent)/\(url.lastPathComponent)"
            let document = HelpDocumentParser.parse(try String(contentsOf: url, encoding: .utf8))
            #expect(document.title != nil, "\(name) has no title")
            #expect(!document.sections.isEmpty, "\(name) has no sections")
            count += 1
        }
        #expect(count >= 10)
    }
}
