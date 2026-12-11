//
//  ReportOrigin.swift
//  Hugo
//

/// How a submitted report was made. Stored as a string on `SubmittedReport`.
nonisolated enum ReportOrigin: String, Sendable {
    /// Built from the month's entries and sent. Also what nil means.
    case sent
    /// Typed in as whole hours per reporting line, with no entries behind it.
    case handEntered
}
