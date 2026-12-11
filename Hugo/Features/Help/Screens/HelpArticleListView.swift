import SwiftUI

/// Every help article in one list, grouped by `HelpTopic`. Pushed from Settings, and shown
/// in a sheet from the Tab menu.
struct HelpArticleListView: View {
    @Environment(\.dismiss) private var dismiss

    var showDismiss: Bool = false

    var body: some View {
        List(HelpTopic.allCases) { topic in
            Section {
                ForEach(topic.articles) { article in
                    NavigationLink {
                        HelpView(for: article.resourceName, presentation: .pushed)
                    } label: {
                        Text(article.title)
                    }
                }
            } header: {
                Text(topic.title)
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
