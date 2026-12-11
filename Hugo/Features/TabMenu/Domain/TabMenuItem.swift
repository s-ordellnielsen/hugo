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
