import Foundation
import Markdown

/// Turns a Markdown file into a `HelpDocument`. It supports the syntax the
/// help pages use and shows the plain text of anything else, so no text
/// disappears.
nonisolated enum HelpDocumentParser {
    static func parse(_ markdown: String) -> HelpDocument {
        var builder = Builder()
        return builder.document(from: Document(parsing: markdown, options: .parseBlockDirectives))
    }

    private struct Builder {
        private var nextID = 0

        private mutating func makeID() -> Int {
            defer { nextID += 1 }
            return nextID
        }

        mutating func document(from document: Document) -> HelpDocument {
            var title: String?
            var sections: [HelpSection] = []
            var current = HelpSection(id: makeID(), heading: nil, blocks: [])

            func finishCurrent() {
                if current.heading != nil || !current.blocks.isEmpty {
                    sections.append(current)
                }
            }

            for child in document.children {
                if let heading = child as? Heading {
                    if heading.level == 1, title == nil {
                        title = heading.plainText
                        continue
                    }
                    if heading.level <= 2 {
                        finishCurrent()
                        current = HelpSection(
                            id: makeID(),
                            heading: inline(heading.children),
                            blocks: []
                        )
                        continue
                    }
                }
                if let block = block(child) {
                    current.blocks.append(block)
                }
            }
            finishCurrent()

            return HelpDocument(title: title, sections: sections)
        }

        // MARK: Blocks

        private mutating func blocks(_ children: some Sequence<any Markup>) -> [HelpBlock] {
            children.compactMap { block($0) }
        }

        private mutating func block(_ markup: any Markup) -> HelpBlock? {
            switch markup {
            case let paragraph as Paragraph:
                return .paragraph(id: makeID(), text: inline(paragraph.children))

            case let heading as Heading:
                return .subheading(id: makeID(), text: inline(heading.children))

            case let list as UnorderedList:
                return .list(
                    id: makeID(),
                    ordered: false,
                    startIndex: 1,
                    items: listItems(list)
                )

            case let list as OrderedList:
                return .list(
                    id: makeID(),
                    ordered: true,
                    startIndex: Int(list.startIndex),
                    items: listItems(list)
                )

            case let quote as BlockQuote:
                return quoteBlock(quote)

            case is ThematicBreak:
                return .divider(id: makeID())

            case let directive as BlockDirective:
                return exampleBlock(directive)

            default:
                return .paragraph(id: makeID(), text: AttributedString(plainText(of: markup)))
            }
        }

        private func plainText(of markup: any Markup) -> String {
            switch markup {
            case let code as CodeBlock: code.code
            case let html as HTMLBlock: html.rawHTML
            case let inline as any InlineMarkup: inline.plainText
            default: markup.format()
            }
        }

        /// An unknown directive or invalid arguments produce no block, so a
        /// typo in an article draws nothing instead of crashing the page.
        private mutating func exampleBlock(_ directive: BlockDirective) -> HelpBlock? {
            var parseErrors: [DirectiveArgumentText.ParseError] = []
            var arguments: [String: String] = [:]
            for argument in directive.argumentText.parseNameValueArguments(parseErrors: &parseErrors) {
                arguments[argument.name] = arguments[argument.name] ?? argument.value
            }
            let example: HelpExample
            switch directive.name {
            case "CreditLimitExample":
                example = .creditLimit
            case "ReportMessageExample":
                example = .reportMessage
            case "PlannerDayExample":
                example = .plannerDay
            case "YearTotalExample":
                example = .yearTotal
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

        private mutating func listItems(_ list: some ListItemContainer) -> [HelpListItem] {
            list.listItems.map { item in
                HelpListItem(id: makeID(), blocks: blocks(item.children))
            }
        }

        private mutating func quoteBlock(_ quote: BlockQuote) -> HelpBlock {
            guard
                let paragraph = quote.child(at: 0) as? Paragraph,
                let marker = alertMarker(in: paragraph)
            else {
                return .quote(id: makeID(), blocks: blocks(quote.children))
            }

            let id = makeID()
            var content: [HelpBlock] = []
            if !marker.rest.isEmpty {
                content.append(.paragraph(id: makeID(), text: inline(marker.rest.map { $0 as any Markup })))
            }
            content += blocks(quote.children.dropFirst())
            return .alert(id: id, kind: marker.kind, blocks: content)
        }

        /// The alert kind named on the first line of the paragraph, and the
        /// inline content after that line. The marker's brackets arrive as
        /// separate text nodes, so the first line is compared as one string.
        private func alertMarker(in paragraph: Paragraph) -> (kind: HelpAlertKind, rest: [any InlineMarkup])? {
            let inlines = Array(paragraph.inlineChildren)
            let breakIndex = inlines.firstIndex { $0 is SoftBreak || $0 is LineBreak }
            let firstLine = inlines[..<(breakIndex ?? inlines.endIndex)]
                .map(\.plainText)
                .joined()
                .trimmingCharacters(in: .whitespaces)
                .lowercased()

            guard
                firstLine.hasPrefix("[!"),
                firstLine.hasSuffix("]"),
                let kind = HelpAlertKind(rawValue: String(firstLine.dropFirst(2).dropLast()))
            else {
                return nil
            }

            let rest = breakIndex.map { Array(inlines[inlines.index(after: $0)...]) } ?? []
            return (kind, rest)
        }

        // MARK: Inline content

        private func inline(_ children: some Sequence<any Markup>) -> AttributedString {
            inline(children, intent: [], link: nil)
        }

        private func inline(
            _ children: some Sequence<any Markup>,
            intent: InlinePresentationIntent,
            link: URL?
        ) -> AttributedString {
            var result = AttributedString()
            for child in children {
                switch child {
                case let text as Markdown.Text:
                    result += styled(text.string, intent: intent, link: link)
                case let strong as Strong:
                    result += inline(
                        strong.children,
                        intent: intent.union(.stronglyEmphasized),
                        link: link
                    )
                case let emphasis as Emphasis:
                    result += inline(
                        emphasis.children,
                        intent: intent.union(.emphasized),
                        link: link
                    )
                case let code as InlineCode:
                    result += styled(code.code, intent: intent.union(.code), link: link)
                case let markdownLink as Markdown.Link:
                    result += inline(
                        markdownLink.children,
                        intent: intent,
                        link: markdownLink.destination.flatMap { URL(string: $0) } ?? link
                    )
                case is SoftBreak:
                    result += styled(" ", intent: intent, link: link)
                case is LineBreak:
                    result += styled("\n", intent: intent, link: link)
                default:
                    result += styled(plainText(of: child), intent: intent, link: link)
                }
            }
            return result
        }

        private func styled(
            _ string: String,
            intent: InlinePresentationIntent,
            link: URL?
        ) -> AttributedString {
            var text = AttributedString(string)
            if !intent.isEmpty {
                text.inlinePresentationIntent = intent
            }
            if let link {
                text.link = link
            }
            return text
        }
    }
}
