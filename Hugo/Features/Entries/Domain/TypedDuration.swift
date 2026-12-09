import Foundation

/// Microwave-style duration entry. Up to four digits fill from the right as
/// H:MM or HH:MM, so "130" is 1 h 30 min and "45" is 45 min. Minutes above 59
/// carry into hours, so "90" is 1 h 30 min. The result never exceeds
/// `maxDuration`, and is not snapped to a minute interval.
nonisolated struct TypedDuration: Equatable {
    static let maxDigits = 4

    let maxDuration: TimeInterval
    private(set) var digits: String

    init(maxDuration: TimeInterval, digits: String = "") {
        self.maxDuration = maxDuration
        self.digits = ""
        replaceDigits(with: digits)
    }

    /// Replaces the digits with the digits found in `text`. Other characters
    /// are ignored, and leading zeros are dropped. Past four digits, the first four count.
    mutating func replaceDigits(with text: String) {
        let filtered = text.filter { $0.isASCII && $0.isNumber }
        let trimmed = filtered.drop { $0 == "0" }
        digits = String(trimmed.prefix(Self.maxDigits))
    }

    var duration: TimeInterval {
        let value = Int(digits) ?? 0
        let totalMinutes = (value / 100) * 60 + value % 100
        return min(maxDuration, TimeInterval(totalMinutes * 60))
    }
}
