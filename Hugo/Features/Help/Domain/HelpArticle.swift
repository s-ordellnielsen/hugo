import Foundation

/// A help page that `HelpView` shows. The raw value is the Markdown file's
/// name without `.md`; each file ships in
/// `Hugo/Resources/Markdown/Help/Base.lproj` and `da.lproj`.
nonisolated enum HelpArticle: String, CaseIterable, Identifiable, Sendable {
    case sendingYourReport = "SendingYourReport"
    case roundingRules = "RoundingRule"
    case fieldServiceAndCredit = "FieldServiceAndCredit"
    case targetThisMonth = "TargetThisMonth"
    case yearTotal = "YearTotal"
    case earlierMonths = "EarlierMonths"
    case planningYourMonth = "PlanningYourMonth"

    var id: String { rawValue }

    var resourceName: String { rawValue }

    /// Where the article sits in the list of all help articles.
    var topic: HelpTopic {
        switch self {
        case .sendingYourReport, .roundingRules, .fieldServiceAndCredit: .reports
        case .planningYourMonth: .planner
        case .targetThisMonth, .yearTotal, .earlierMonths: .serviceYear
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .sendingYourReport:
            LocalizedStringResource(
                "help.article.sendingYourReport", defaultValue: "Sending your report",
                comment: "Help menu item and article title: sending the monthly report to the group overseer.")
        case .targetThisMonth:
            LocalizedStringResource(
                "help.article.targetThisMonth", defaultValue: "Your target this month",
                comment: "Help menu item and article title: how the time expected by today is worked out.")
        case .fieldServiceAndCredit:
            LocalizedStringResource(
                "help.article.fieldServiceAndCredit", defaultValue: "Field Service and Credit",
                comment: "Help menu item and article title: the two category types.")
        case .roundingRules:
            LocalizedStringResource(
                "help.article.roundingRules", defaultValue: "Rounding rules",
                comment: "Help menu item: the article about rounding a report line's minutes.")
        case .yearTotal:
            LocalizedStringResource(
                "help.article.yearTotal", defaultValue: "Your year total",
                comment: "Help menu item and article title: how the year total is counted.")
        case .earlierMonths:
            LocalizedStringResource(
                "help.article.earlierMonths", defaultValue: "Months before Hugo",
                comment: "Help menu item and article title: typing in the months before the user started using Hugo.")
        case .planningYourMonth:
            LocalizedStringResource(
                "help.article.planningYourMonth", defaultValue: "Planning your month",
                comment: "Help menu item and article title: planning days and choosing the monthly target.")
        }
    }

    // MARK: Articles per screen

    /// The Overview tab.
    static let overview: [HelpArticle] = [.sendingYourReport]

    /// The Service Year tab and the year details screen.
    static let year: [HelpArticle] = [.targetThisMonth, .yearTotal, .earlierMonths, .fieldServiceAndCredit]

    /// The Submit Report sheet: rounding comes before the types, because a line
    /// can't be sent without a rule; the types explain the report's lines.
    static let submitReport: [HelpArticle] = [.roundingRules, .sendingYourReport, .fieldServiceAndCredit]

    /// The Planner tab: the target article explains how the Buffer counts on the other tabs.
    static let planner: [HelpArticle] = [.planningYourMonth, .targetThisMonth]

    /// Settings > Report.
    static let reportSettings: [HelpArticle] = [.sendingYourReport, .roundingRules]

    /// Settings > Categories and the Add Category sheet.
    static let categories: [HelpArticle] = [.fieldServiceAndCredit]
}
