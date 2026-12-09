import SwiftUI

/// The ticks of the duration dial, drawn on a cylinder turned on its side. A
/// tick `d` points from the needle sits at angle `d / R` for a cylinder of
/// radius `R`, half the dial width. It is placed at `R * sin` of that angle and
/// gets narrower and fainter with `cos`.
///
/// Ticks are placed by their minutes from the needle. `zoomProgress` runs from
/// 0 (a tick every 5 minutes) to 1 (a tick every minute, spread wider). The
/// dial animates the zoom by redrawing this view every frame.
struct DurationDialTicks: View {
    /// The minutes under the needle.
    let needleMinutes: Double
    let scale: DurationDialScale
    let increasedContrast: Bool
    let zoomProgress: CGFloat

    var body: some View {
        Canvas { context, size in
            Self.draw(
                in: &context, size: size, needleMinutes: needleMinutes, scale: scale,
                zoomProgress: zoomProgress, increasedContrast: increasedContrast)
        }
    }

    private static func draw(
        in context: inout GraphicsContext, size: CGSize, needleMinutes: Double, scale: DurationDialScale,
        zoomProgress: CGFloat, increasedContrast: Bool
    ) {
        let radius = size.width / 2
        guard radius > 0, needleMinutes.isFinite else { return }
        let pointsPerMinute = scale.pointsPerMinute(zoom: zoomProgress)
        let primary = Color.primary.resolve(in: context.environment)
        let reachMinutes = Double(radius * .pi / 2 / pointsPerMinute)
        let first = max(0, Int((needleMinutes - reachMinutes).rounded(.down)))
        let last = min(scale.maxMinutes, Int((needleMinutes + reachMinutes).rounded(.up)))
        guard first <= last else { return }
        // Zoomed out only the multiples of 5 minutes are visible, so skip the rest.
        let drawsFine = zoomProgress > 0.001
        let stride = drawsFine ? 1 : 5
        let start = drawsFine ? first : (first + 4) / 5 * 5
        for minute in Swift.stride(from: start, through: last, by: stride) {
            let distance = CGFloat(Double(minute) - needleMinutes) * pointsPerMinute
            let angle = distance / radius
            guard abs(angle) < .pi / 2 else { continue }
            let facing = cos(angle)
            let x = radius + radius * sin(angle)
            let kind = scale.tickKind(forMinute: minute)
            let (height, width, baseOpacity) = Self.metrics(for: kind, increasedContrast)
            let fineOpacity = Double(min(1, max(0, zoomProgress)))
            let opacity = kind == .fine ? baseOpacity * fineOpacity : baseOpacity
            let rect = CGRect(
                x: x - width * facing / 2, y: size.height - height, width: width * facing, height: height)
            context.fill(
                Path(roundedRect: rect, cornerRadius: width / 2),
                with: .color(Color(primary).opacity(opacity * facing)))
        }
    }

    private static func metrics(
        for kind: DurationDialScale.TickKind, _ increasedContrast: Bool
    ) -> (height: CGFloat, width: CGFloat, opacity: Double) {
        switch kind {
        case .hour:
            (
                HugoLayout.Size.durationDialHourTickHeight, HugoLayout.Size.durationDialHourTickWidth,
                increasedContrast ? 1 : 0.9
            )
        case .quarter:
            (
                HugoLayout.Size.durationDialQuarterTickHeight, HugoLayout.Size.durationDialQuarterTickWidth,
                increasedContrast ? 0.8 : 0.5
            )
        case .minor:
            (
                HugoLayout.Size.durationDialMinorTickHeight, HugoLayout.Size.durationDialMinorTickWidth,
                increasedContrast ? 0.6 : 0.28
            )
        case .fine:
            (
                HugoLayout.Size.durationDialFineTickHeight, HugoLayout.Size.durationDialFineTickWidth,
                increasedContrast ? 0.45 : 0.2
            )
        }
    }
}
