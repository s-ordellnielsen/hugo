import Foundation

/// Why a month's hours cannot be typed in the earlier months editor.
nonisolated enum EarlierMonthLock: Sendable, Equatable {
    /// The month already has a report that was sent.
    case sent
    /// The month already has entries, so its time comes from them.
    case hasEntries

    var explanation: LocalizedStringResource {
        switch self {
        case .sent: "earlierMonths.locked.sent"
        case .hasEntries: "earlierMonths.locked.entries"
        }
    }
}
