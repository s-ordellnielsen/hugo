import SwiftData
import SwiftUI

/// The ellipsis menu in the toolbar of a tab root. A page's own items come
/// first (passed as `pageItems`), then a divider, then Help and, at compact
/// width, Settings. A page must pass only non-empty items (at least one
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
        Menu {
            if let pageItems {
                pageItems()
                Divider()
            }
            ForEach(TabMenuItem.items(helpArticles: helpArticles, horizontalSizeClass: horizontalSizeClass)) { item in
                switch item {
                case .help(let articles):
                    helpSubmenu(articles)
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

    private func helpSubmenu(_ articles: [HelpArticle]) -> some View {
        Menu {
            ForEach(articles) { article in
                Button {
                    presentedSheet = .article(article)
                } label: {
                    Label {
                        Text(article.title)
                    } icon: {
                        Image(systemName: article.systemImage)
                    }
                }
            }
            if !articles.isEmpty {
                Divider()
            }
            Button {
                presentedSheet = .allHelp
            } label: {
                Label("help.menu.all", systemImage: "books.vertical")
            }
        } label: {
            Label("help.menu.label", systemImage: "questionmark.circle")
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
