import SwiftUI

/// Every help article in one list, pushed from Settings, so help can be found
/// without knowing which screen's question mark holds it.
struct HelpArticleListView: View {
    var body: some View {
        List(HelpArticle.allCases) { article in
            NavigationLink {
                HelpView(for: article.resourceName, presentation: .pushed)
            } label: {
                Label {
                    Text(article.title)
                } icon: {
                    Image(systemName: article.systemImage)
                }
            }
        }
        .readableListWidth()
        .editorialNavigationTitle("help.menu.label")
    }
}

#Preview {
    NavigationStack {
        HelpArticleListView()
    }
}
