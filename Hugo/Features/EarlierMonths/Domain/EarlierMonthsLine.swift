import Foundation

/// One row of the earlier months editor: the Field Service line or one Credit category.
nonisolated struct EarlierMonthsLine: Identifiable, Hashable, Sendable {
    /// "" for the Field Service line, otherwise the Credit category's name. Matches `SubmittedReportingLine.id`.
    let id: String
    let type: TrackerType
    let name: String
    let iconName: String
}
