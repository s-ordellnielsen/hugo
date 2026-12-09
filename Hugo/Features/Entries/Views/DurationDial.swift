import SwiftUI

/// Where taps are located, so a tap on the header can be told from one on the ticks.
private nonisolated let durationAreaSpace = "durationArea"

/// A horizontal dial for a duration, like a cylinder turned on its side. The
/// ticks sit a fixed distance apart and one step is one minute interval. The
/// duration comes from the scroll offset, so the dial has no per-tick views.
/// It writes `duration` only while the user scrolls, so a typed value that is
/// not on a step stays exact until the user touches the dial.
///
/// An invisible scroll view fills the whole area, header included, so a swipe
/// anywhere turns the dial. The header, ticks and arrow are drawn over it and
/// let touches through. A tap on the header calls `onHeaderTap`.
struct DurationDial<Header: View>: View {
    @Binding var duration: TimeInterval
    let minuteInterval: Int
    let maxDuration: TimeInterval
    let onHeaderTap: () -> Void
    @ViewBuilder let header: Header

    @Environment(\.colorSchemeContrast) private var contrast

    @State private var position = ScrollPosition()
    @State private var dialWidth: CGFloat = 0
    @State private var offset: CGFloat = 0
    @State private var phase: ScrollPhase = .idle
    @State private var isPositioned = false
    @State private var lastWritten: TimeInterval?
    @State private var userStep = 0
    @State private var headerFrame: CGRect = .zero

    @ScaledMetric(relativeTo: .caption) private var arrowSize = HugoLayout.Size.durationDialArrowSize

    private var scale: DurationDialScale {
        DurationDialScale(
            interval: minuteInterval, maxDuration: maxDuration, spacing: tickSpacing)
    }

    /// The distance between ticks. At 15 minutes an hour has only four steps,
    /// so they sit further apart.
    private var tickSpacing: CGFloat {
        minuteInterval == 15 ? HugoLayout.Size.durationDialWideSpacing : HugoLayout.Size.durationDialSpacing
    }

    private var isUserScrolling: Bool { phase == .interacting || phase == .decelerating }

    var body: some View {
        let scale = scale
        VStack(spacing: HugoLayout.Spacing.regular) {
            header
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .named(durationAreaSpace))
                } action: { frame in
                    headerFrame = frame
                }
            ticks(scale: scale)
        }
        // The padding lies inside the swipe area, so the whole card turns the dial.
        .padding(.vertical, HugoLayout.Spacing.roomy)
        .allowsHitTesting(false)
        .background { scrollLayer(scale: scale) }
        .coordinateSpace(.named(durationAreaSpace))
        .onChange(of: dialWidth) { _, width in
            guard width > 0, !isPositioned else { return }
            scroll(to: duration, animated: false)
            isPositioned = true
        }
        .onChange(of: duration) { _, newValue in
            guard isPositioned, newValue != lastWritten else { return }
            scroll(to: newValue, animated: true)
            lastWritten = nil
        }
        .onChange(of: minuteInterval) {
            guard isPositioned else { return }
            scroll(to: duration, animated: false)
        }
        .sensoryFeedback(trigger: userStep) { _, newStep in
            guard isUserScrolling else { return nil }
            return scale.tickKind(forStep: newStep) == .hour ? .impact(weight: .medium) : .selection
        }
    }

    /// The ticks on a shared baseline, with an arrow under the selected one.
    private func ticks(scale: DurationDialScale) -> some View {
        VStack(spacing: HugoLayout.Spacing.tight) {
            Canvas { context, size in
                Self.drawTicks(
                    in: &context, size: size, offset: offset, scale: scale, increasedContrast: contrast == .increased)
            }
            .frame(height: HugoLayout.Size.durationDialHeight)
            .opacity(isPositioned ? 1 : 0)
            Image(systemName: "arrowtriangle.up.fill")
                .font(.system(size: arrowSize))
                .foregroundStyle(Color.hugoAccent)
        }
        .accessibilityHidden(true)
    }

    /// The scroll view that provides the physics and the accessibility
    /// adjustment. Its content is an empty strip as long as the dial and as
    /// tall as the whole area, because the scroll view only takes touches
    /// where its content is.
    private func scrollLayer(scale: DurationDialScale) -> some View {
        ScrollView(.horizontal) {
            Color.clear
                .frame(width: CGFloat(scale.stepCount) * scale.spacing)
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, dialWidth / 2, for: .scrollContent)
        .scrollPosition($position)
        .scrollTargetBehavior(DurationDialSnapBehavior(scale: scale))
        .onGeometryChange(for: CGFloat.self) {
            $0.size.width
        } action: { width in
            dialWidth = width
        }
        .onScrollGeometryChange(for: CGFloat.self) {
            $0.contentOffset.x + $0.contentInsets.leading
        } action: { _, newOffset in
            offset = newOffset
            if isUserScrolling { commitStep() }
        }
        .onScrollPhaseChange { oldPhase, newPhase in
            phase = newPhase
            let wasUser = oldPhase == .interacting || oldPhase == .decelerating
            if wasUser && newPhase == .idle { commitStep() }
        }
        .onTapGesture(coordinateSpace: .named(durationAreaSpace)) { location in
            if headerFrame.contains(location) { onHeaderTap() }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("entry.duration.label"))
        .accessibilityValue(Text(verbatim: ServiceDurationFormatter.accessibilityString(from: duration)))
        .accessibilityAdjustableAction { direction in
            let current = scale.step(forOffset: scale.offset(for: duration))
            let next =
                switch direction {
                case .increment: current + 1
                case .decrement: current - 1
                @unknown default: current
                }
            let newDuration = scale.duration(forStep: next)
            guard newDuration != duration else { return }
            duration = newDuration
        }
    }

    /// Writes the duration of the step under the arrow, once per step change.
    private func commitStep() {
        let step = scale.step(forOffset: offset)
        let newDuration = scale.duration(forStep: step)
        guard step != userStep || newDuration != duration else { return }
        if step != userStep { userStep = step }
        lastWritten = newDuration
        if newDuration != duration { duration = newDuration }
    }

    /// Scrolls the dial so `value` sits under the arrow. The content offset
    /// is the dial offset minus the leading margin of half the dial width.
    private func scroll(to value: TimeInterval, animated: Bool) {
        let target = scale.offset(for: value) - dialWidth / 2
        userStepSync(for: value)
        if animated {
            withAnimation(.smooth) { position.scrollTo(x: target) }
        } else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { position.scrollTo(x: target) }
        }
    }

    /// Keeps `userStep` on the step under the arrow. The haptic stays silent
    /// because the user is not scrolling.
    private func userStepSync(for value: TimeInterval) {
        userStep = scale.step(forOffset: scale.offset(for: value))
    }

    /// Draws the ticks, standing on the bottom edge, that face the viewer on a cylinder of radius half the
    /// dial width. A tick `d` points from the center sits at angle `d / R`,
    /// is placed at `R * sin` of it, and gets narrower and fainter with `cos`.
    private static func drawTicks(
        in context: inout GraphicsContext, size: CGSize, offset: CGFloat, scale: DurationDialScale,
        increasedContrast: Bool
    ) {
        let radius = size.width / 2
        guard radius > 0 else { return }
        let primary = Color.primary.resolve(in: context.environment)
        let reach = radius * .pi / 2
        let first = max(0, Int(((offset - reach) / scale.spacing).rounded(.down)))
        let last = min(scale.stepCount, Int(((offset + reach) / scale.spacing).rounded(.up)))
        guard first <= last else { return }
        for step in first...last {
            let distance = CGFloat(step) * scale.spacing - offset
            let angle = distance / radius
            guard abs(angle) < .pi / 2 else { continue }
            let facing = cos(angle)
            let x = radius + radius * sin(angle)
            let (height, width, opacity) = Self.metrics(for: scale.tickKind(forStep: step), increasedContrast)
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
        }
    }
}

/// Settles a scroll on the nearest step. The dial's content offset runs from
/// minus half the dial width, so the target is shifted by that inset before
/// and after rounding.
private struct DurationDialSnapBehavior: ScrollTargetBehavior {
    let scale: DurationDialScale

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        let inset = context.containerSize.width / 2
        let offset = target.rect.origin.x + inset
        target.rect.origin.x = scale.snappedOffset(offset) - inset
    }
}

private func previewDial(minuteInterval: Int, minutes: Int) -> some View {
    PreviewDial(minuteInterval: minuteInterval, duration: TimeInterval(minutes * 60))
}

private struct PreviewDial: View {
    let minuteInterval: Int
    @State var duration: TimeInterval

    var body: some View {
        Form {
            DurationDial(
                duration: $duration, minuteInterval: minuteInterval, maxDuration: 24 * 3600, onHeaderTap: {}
            ) {
                DurationReadout(duration: duration, isTyping: false, onActivate: {})
            }
            .listRowInsets(.init(top: 8, leading: 0, bottom: 8, trailing: 0))
        }
    }
}

#Preview("1 minute") { previewDial(minuteInterval: 1, minutes: 90) }
#Preview("5 minutes") { previewDial(minuteInterval: 5, minutes: 90) }
#Preview("15 minutes") { previewDial(minuteInterval: 15, minutes: 100) }
