import SwiftUI
import Testing

@testable import Hugo

struct TabMenuItemTests {
    @Test
    func compactWidthShowsHelpThenSettings() {
        let items = TabMenuItem.items(helpArticles: HelpArticle.year, horizontalSizeClass: .compact)
        #expect(items == [.help(articles: HelpArticle.year), .settings])
    }

    @Test
    func regularWidthShowsOnlyHelp() {
        let items = TabMenuItem.items(helpArticles: HelpArticle.year, horizontalSizeClass: .regular)
        #expect(items == [.help(articles: HelpArticle.year)])
    }

    @Test
    func unknownSizeClassShowsOnlyHelp() {
        let items = TabMenuItem.items(helpArticles: HelpArticle.year, horizontalSizeClass: nil)
        #expect(items == [.help(articles: HelpArticle.year)])
    }

    @Test
    func emptyArticlesStillShowHelpFirst() {
        let items = TabMenuItem.items(helpArticles: [], horizontalSizeClass: .compact)
        #expect(items.first == .help(articles: []))
    }

    @Test
    func sheetIdsAreUniqueForEveryArticle() {
        var sheets: [TabMenuSheet] = [.allHelp, .settings]
        sheets += HelpArticle.allCases.map { TabMenuSheet.article($0) }
        let ids = sheets.map(\.id)
        #expect(Set(ids).count == ids.count)
    }
}
