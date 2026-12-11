import SwiftData
import SwiftUI

/// The ellipsis menu in the toolbar of a tab root. A page's own items come
/// first (passed as `pageItems`), then a divider, then Help and, at compact
/// width, Settings. At regular width it shows the page items as icon buttons
/// beside a Help menu instead. A page must pass only non-empty items (at least one
/// `Button` or `Menu`), so the divider never stands alone.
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
        Group {
            if horizontalSizeClass == .compact {
                compactMenu
            } else {
                regularButtons
            }
        }
        .sheet(item: $presentedSheet) { sheet in
            switch sheet {
            case .article(let article):
                HelpView(for: article.resourceName)
            case .allHelp:
                NavigationStack {
                    HelpArticleListView(showDismiss: true)
                }
            case .settings:
                NavigationStack {
                    SettingsView(showDismiss: true)
                }
                .presentationDetents([.large])
            }
        }
    }

    /// Compact width: everything in one ellipsis menu.
    private var compactMenu: some View {
        Menu {
            if let pageItems {
                pageItems()
                Divider()
            }
            ForEach(TabMenuItem.items(helpArticles: helpArticles, horizontalSizeClass: horizontalSizeClass)) { item in
                switch item {
                case .help(let articles):
                    Menu {
                        helpItems(articles)
                    } label: {
                        Label("help.menu.label", systemImage: "questionmark.circle")
                    }
                case .settings:
                    Button {
                        presentedSheet = .settings
                    } label: {
                        Label("settings.title", systemImage: "switch.2")
                    }
                }
            }
        } label: {
            Label("common.more", systemImage: "ellipsis")
        }
    }

    /// Regular width has room: the page's items are separate icon buttons and Help is its own
    /// menu. Settings is not here, because the sidebar has a Settings tab.
    private var regularButtons: some View {
        HStack {
            if let pageItems {
                pageItems()
                    .labelStyle(.iconOnly)
            }
            Menu {
                helpItems(helpArticles)
            } label: {
                Label("help.menu.label", systemImage: "questionmark.circle")
            }
        }
    }

    @ViewBuilder
    private func helpItems(_ articles: [HelpArticle]) -> some View {
        ForEach(articles) { article in
            Button {
                presentedSheet = .article(article)
            } label: {
                Text(article.title)
            }
        }
        if !articles.isEmpty {
            Divider()
        }
        Button {
            presentedSheet = .allHelp
        } label: {
            Text("help.menu.all")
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

#Preview {
    NavigationStack {
        Text(verbatim: "Screen")
            .toolbar {
                ToolbarItem {
                    TabMenu(helpArticles: HelpArticle.year) {
                        Button {
                        } label: {
                            Label {
                                Text(verbatim: "Example")
                            } icon: {
                                Image(systemName: "plus")
                            }
                        }
                    }
                }
            }
    }
    .modelContainer(.preview)
}
