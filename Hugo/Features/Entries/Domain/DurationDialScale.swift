import CoreGraphics
import Foundation

/// The math of the duration dial. Ticks sit a fixed `spacing` apart and one
/// step is one minute interval, so the scroll offset maps to a duration with
/// `offset / spacing * interval` minutes. Offset 0 is a duration of 0.
nonisolated struct DurationDialScale: Equatable {
    enum TickKind: Equatable {
        /// A whole hour.
        case hour
        /// :15, :30 and :45.
        case quarter
        case minor
    }

    let interval: Int
    let maxDuration: TimeInterval
    let spacing: CGFloat

    init(interval: Int, maxDuration: TimeInterval, spacing: CGFloat) {
        self.interval = [1, 5, 15].contains(interval) ? interval : 1
        self.maxDuration = max(0, maxDuration)
        self.spacing = max(1, spacing)
    }

    /// The highest step. The last step is the largest multiple of the interval that fits `maxDuration`.
    var stepCount: Int { Int(maxDuration / 60) / interval }

    /// The scroll offset that puts `duration` under the needle. Not snapped, so
    /// an exact typed duration keeps its place between two ticks.
    func offset(for duration: TimeInterval) -> CGFloat {
        let clamped = min(max(0, duration), maxDuration)
        return CGFloat(clamped / 60 / Double(interval)) * spacing
    }

    /// The nearest step to `offset`, limited to `0...stepCount`.
    func step(forOffset offset: CGFloat) -> Int {
        let raw = (offset / spacing).rounded()
        guard raw.isFinite else { return 0 }
        return min(stepCount, max(0, Int(raw)))
    }

    func duration(forStep step: Int) -> TimeInterval {
        TimeInterval(min(stepCount, max(0, step)) * interval * 60)
    }

    /// The offset of the nearest step.
    func snappedOffset(_ offset: CGFloat) -> CGFloat {
        CGFloat(step(forOffset: offset)) * spacing
    }

    func tickKind(forStep step: Int) -> TickKind {
        let minutes = step * interval
        if minutes % 60 == 0 { return .hour }
        if minutes % 15 == 0 { return .quarter }
        return .minor
    }
}
