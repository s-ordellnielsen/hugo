import CoreGraphics
import Foundation

/// The math of the duration dial. Zoomed out, a tick every 5 minutes sits a
/// fixed number of points apart. Zoomed in, a tick every minute sits further
/// apart. Which minutes sit where comes from an `Anchor`: the minutes under
/// the needle at one scroll offset. Changing scale re-anchors at the current
/// offset, so the needle keeps its minutes and the scroll view never has to
/// move for it.
nonisolated struct DurationDialScale: Equatable {
    enum TickKind: Equatable {
        /// A whole hour.
        case hour
        /// :15, :30 and :45.
        case quarter
        /// Every other multiple of 5 minutes.
        case minor
        /// A minute that is not a multiple of 5. Only visible while zoomed in.
        case fine
    }

    /// The minutes under the needle at one scroll offset.
    struct Anchor: Equatable {
        var offset: CGFloat
        var minutes: Double

        /// The minutes under the needle at `offset`. Not clamped, so the dial
        /// can show an overscroll.
        func needleMinutes(at offset: CGFloat, pointsPerMinute: CGFloat) -> Double {
            let raw = minutes + Double((offset - self.offset) / pointsPerMinute)
            return raw.isFinite ? raw : minutes
        }

        /// The selectable minute nearest to the needle at `offset`: a multiple
        /// of `stepMinutes`, limited to `0...maxMinutes`.
        func selectedMinute(
            at offset: CGFloat, pointsPerMinute: CGFloat, stepMinutes: Int, maxMinutes: Int
        ) -> Int {
            let step = Double(max(1, stepMinutes))
            let needle = needleMinutes(at: offset, pointsPerMinute: pointsPerMinute)
            let rounded = Int((needle / step).rounded() * step)
            return min(maxMinutes, max(0, rounded))
        }

        /// The offset that puts `minutes` under the needle.
        func offset(forMinutes minutes: Double, pointsPerMinute: CGFloat) -> CGFloat {
            offset + CGFloat(minutes - self.minutes) * pointsPerMinute
        }

        /// The offset of the selectable minute nearest to `offset`, where a
        /// scroll settles. A zoomed-out scroll that glides from `start` is
        /// pulled to a nearby whole hour or quarter (see `pulledMinute`).
        func snappedOffset(
            _ offset: CGFloat, from start: CGFloat? = nil, pointsPerMinute: CGFloat, stepMinutes: Int,
            maxMinutes: Int
        ) -> CGFloat {
            var minute = selectedMinute(
                at: offset, pointsPerMinute: pointsPerMinute, stepMinutes: stepMinutes, maxMinutes: maxMinutes)
            if let start, stepMinutes == DurationDialScale.coarseStepMinutes {
                let landing = needleMinutes(at: offset, pointsPerMinute: pointsPerMinute)
                let glide = abs(landing - needleMinutes(at: start, pointsPerMinute: pointsPerMinute))
                if let pulled = DurationDialScale.pulledMinute(landing: landing, glideMinutes: glide) {
                    minute = min(maxMinutes, max(0, pulled))
                }
            }
            return self.offset(forMinutes: Double(minute), pointsPerMinute: pointsPerMinute)
        }
    }

    /// How far from a whole hour, in minutes, a flick at full pull still
    /// settles on it.
    static let hourReach = 7.5
    /// How far from :15, :30 or :45 a flick at full pull still settles there.
    static let quarterReach = 4.0
    /// How many minutes a flick glides before it gets the full pull. Shorter
    /// flicks pull less, and a drag that stops before the finger lifts does
    /// not pull at all.
    static let fullPullGlide = 45.0

    /// The whole hour or quarter a flick that would stop at `landing` settles
    /// on instead of the nearest tick, or nil if none is close enough. Without
    /// pull every tick reaches half a step, 2.5 minutes. The longer the glide,
    /// the further hours reach, up to `hourReach`, and quarters, up to
    /// `quarterReach`. Hours come first, so a quick flick most often stops on
    /// a whole hour, then on a quarter, then on any 5 minutes.
    static func pulledMinute(landing: Double, glideMinutes: Double) -> Int? {
        let strength = min(1, max(0, glideMinutes / fullPullGlide))
        let halfStep = Double(coarseStepMinutes) / 2
        func reach(_ full: Double) -> Double { halfStep + (full - halfStep) * strength }
        let hour = (landing / 60).rounded() * 60
        if abs(landing - hour) < reach(hourReach) { return Int(hour) }
        let quarter = (landing / 15).rounded() * 15
        if abs(landing - quarter) < reach(quarterReach) { return Int(quarter) }
        return nil
    }

    /// Minutes between two ticks while zoomed out.
    static let coarseStepMinutes = 5

    let maxMinutes: Int
    /// Points per minute while zoomed out.
    let coarsePointsPerMinute: CGFloat
    /// Points per minute while zoomed in.
    let finePointsPerMinute: CGFloat

    /// `coarseSpacing` is the distance between two 5-minute ticks, and
    /// `fineSpacing` the distance between two minutes while zoomed in.
    init(maxDuration: TimeInterval, coarseSpacing: CGFloat, fineSpacing: CGFloat) {
        maxMinutes = Int(max(0, maxDuration) / 60)
        coarsePointsPerMinute = max(1, coarseSpacing) / CGFloat(Self.coarseStepMinutes)
        finePointsPerMinute = max(1, fineSpacing)
    }

    /// The scroll length of the whole day while zoomed out.
    var coarseLength: CGFloat { CGFloat(maxMinutes) * coarsePointsPerMinute }

    func pointsPerMinute(isZoomed: Bool) -> CGFloat {
        isZoomed ? finePointsPerMinute : coarsePointsPerMinute
    }

    func stepMinutes(isZoomed: Bool) -> Int {
        isZoomed ? 1 : Self.coarseStepMinutes
    }

    /// Points per minute between zoomed out (`0`) and zoomed in (`1`). The
    /// steps are geometric, so every moment of the animation zooms by the same
    /// factor. A linear blend would do most of the spreading in the first frames.
    /// Zoom may go a little past either end while a bouncing animation
    /// overshoots, up to half a step.
    func pointsPerMinute(zoom: CGFloat) -> CGFloat {
        let progress = min(1.5, max(-0.5, zoom))
        return coarsePointsPerMinute * pow(finePointsPerMinute / coarsePointsPerMinute, progress)
    }

    /// Where `minutes` sits when the dial is zoomed out and centered: minute 0
    /// at offset 0. The dial returns here after a zoom, so both ends of the day
    /// stay within scroll range.
    func centeredOffset(forMinutes minutes: Double) -> CGFloat {
        CGFloat(minutes) * coarsePointsPerMinute
    }

    /// The minutes to draw for `minutes` past either end of the day, with the
    /// same resistance as an overscrolled scroll view: the further past, the
    /// less the dial follows, never more than `limit` points.
    func rubberBandedMinutes(_ minutes: Double, pointsPerMinute: CGFloat, limit: CGFloat) -> Double {
        let bound = min(Double(maxMinutes), max(0, minutes))
        let overshoot = minutes - bound
        guard overshoot != 0, pointsPerMinute > 0, limit > 0 else { return minutes }
        let points = abs(overshoot) * Double(pointsPerMinute)
        let banded = (1 - 1 / (points * 0.55 / Double(limit) + 1)) * Double(limit)
        return bound + (overshoot < 0 ? -1 : 1) * banded / Double(pointsPerMinute)
    }

    func duration(forMinutes minutes: Int) -> TimeInterval {
        TimeInterval(min(maxMinutes, max(0, minutes)) * 60)
    }

    func minutes(for duration: TimeInterval) -> Double {
        min(Double(maxMinutes), max(0, duration / 60))
    }

    func tickKind(forMinute minutes: Int) -> TickKind {
        if minutes % 60 == 0 { return .hour }
        if minutes % 15 == 0 { return .quarter }
        if minutes % 5 == 0 { return .minor }
        return .fine
    }
}
