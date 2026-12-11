import Foundation

/// A group of articles in the list of all help articles, named after the part of the app
/// it covers. The Planner and Service Year topics use the tabs' own names.
nonisolated enum HelpTopic: CaseIterable, Identifiable, Sendable {
    case reports
    case planner
    case serviceYear

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .reports: LocalizedStringResource("help.topic.reports")
        case .planner: LocalizedStringResource("tab.planner")
        case .serviceYear: LocalizedStringResource("tab.year")
        }
    }

    /// The topic's articles, in `HelpArticle.allCases` order.
    var articles: [HelpArticle] {
        HelpArticle.allCases.filter { $0.topic == self }
    }
}
