import SwiftUI

/// Every help article in one list. Pushed from Settings, and shown in a sheet from the Tab menu.
struct HelpArticleListView: View {
    @Environment(\.dismiss) private var dismiss

    var showDismiss: Bool = false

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
        .toolbar {
            if showDismiss {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        HelpArticleListView()
    }
}
