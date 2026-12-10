import Foundation

/// A help or legal page after parsing its Markdown. The views render this
/// value, so they never touch the Markdown parser.
nonisolated struct HelpDocument: Sendable, Equatable {
    /// The text of the first `#` heading, or nil if the file has none.
    var title: String?
    /// Blocks before the first `##`, then one section per `##`.
    var sections: [HelpSection]
}

nonisolated struct HelpSection: Identifiable, Sendable, Equatable {
    let id: Int
    /// Nil for the leading section, the blocks before the first `##`.
    var heading: AttributedString?
    var blocks: [HelpBlock]
}

nonisolated enum HelpBlock: Identifiable, Sendable, Equatable {
    case paragraph(id: Int, text: AttributedString)
    /// A `###` heading or deeper.
    case subheading(id: Int, text: AttributedString)
    case list(id: Int, ordered: Bool, startIndex: Int, items: [HelpListItem])
    case quote(id: Int, blocks: [HelpBlock])
    case alert(id: Int, kind: HelpAlertKind, blocks: [HelpBlock])
    case divider(id: Int)
    /// A custom block an article asks for with a Markdown directive.
    case example(id: Int, example: HelpExample)

    var id: Int {
        switch self {
        case .paragraph(let id, _),
            .subheading(let id, _),
            .list(let id, _, _, _),
            .quote(let id, _),
            .alert(let id, _, _),
            .divider(let id),
            .example(let id, _):
            id
        }
    }
}

nonisolated struct HelpListItem: Identifiable, Sendable, Equatable {
    let id: Int
    var blocks: [HelpBlock]
}

/// The five GitHub alert kinds, written `> [!NOTE]` and so on in Markdown.
nonisolated enum HelpAlertKind: String, CaseIterable, Sendable {
    case note, tip, important, warning, caution

    var title: LocalizedStringResource {
        switch self {
        case .note:
            LocalizedStringResource(
                "help.alert.note",
                comment: "Title of a note box in a help article."
            )
        case .tip:
            LocalizedStringResource(
                "help.alert.tip",
                comment: "Title of a tip box in a help article."
            )
        case .important:
            LocalizedStringResource(
                "help.alert.important",
                comment: "Title of an important box in a help article."
            )
        case .warning:
            LocalizedStringResource(
                "help.alert.warning",
                comment: "Title of a warning box in a help article."
            )
        case .caution:
            LocalizedStringResource(
                "help.alert.caution",
                comment: "Title of a caution box in a help article."
            )
        }
    }

    var systemImage: String {
        switch self {
        case .note: "info.circle.fill"
        case .tip: "lightbulb.fill"
        case .important: "exclamationmark.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .caution: "exclamationmark.octagon.fill"
        }
    }
}
