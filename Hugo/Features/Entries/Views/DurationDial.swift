import SwiftUI

/// Where taps are located, so a tap on the header can be told from one on the ticks.
private nonisolated let durationAreaSpace = "durationArea"

/// A horizontal dial for a duration, like a cylinder turned on its side, with
/// a tick every 5 minutes. An invisible scroll view gives the physics, and the
/// minutes under the needle come from its offset through an anchor: the
/// minutes that sat under the needle at one offset.
///
/// Holding the finger still during a drag zooms in to single minutes, like the
/// trim timeline in Photos. Zooming re-anchors at the current offset and only
/// changes the points per minute, so the scroll view does not move for it. The
/// dial stays zoomed after the finger lifts, so the user can adjust again, and
/// zooms out after a short pause. It then moves the scroll view back to where
/// a zoomed-out dial would be and re-anchors when it gets there, so the needle
/// keeps its minutes even if that scroll lands somewhere else.
///
/// The dial writes `duration` only while the user scrolls, so a typed value
/// that is not on a tick stays exact until the user turns the dial.
///
/// The scroll view fills the whole area, header included, so a swipe anywhere
/// turns the dial. The header, ticks and arrow are drawn over it and let
/// touches through. A tap on the header calls `onHeaderTap`.
struct DurationDial<Header: View>: View {
    @Binding var duration: TimeInterval
    let maxDuration: TimeInterval
    let onHeaderTap: () -> Void
    @ViewBuilder let header: Header

    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var position = ScrollPosition()
    @State private var dialWidth: CGFloat = 0
    /// The scroll offset, with the leading margin and the edge room removed.
    @State private var offset: CGFloat = 0
    @State private var phase: ScrollPhase = .idle
    @State private var isPositioned = false
    @State private var anchor = DurationDialScale.Anchor(offset: 0, minutes: 0)
    /// Minutes that every scroll not made by the user anchors at, until the
    /// next touch. A scroll that moves the dial without changing its value
    /// sets it, so the needle keeps its minutes wherever and whenever the
    /// scroll lands.
    @State private var pendingAnchorMinutes: Double?
    @State private var isZoomed = false
    /// The ticks' zoom and needle animation, while one runs.
    @State private var transition: DialTransition?
    @State private var lastWritten: TimeInterval?
    /// The selected minute, for the step haptics.
    @State private var selectedMinute = 0
    @State private var headerFrame: CGRect = .zero
    /// The offset where the finger last moved, and a counter that restarts the hold timer.
    @State private var holdReferenceOffset: CGFloat = 0
    @State private var holdToken = 0
    /// A counter that restarts the pause before zooming out.
    @State private var zoomOutToken = 0
    @State private var zoomHaptic = 0
    /// The end of the day the ticks glide back to after a release past it,
    /// until the scroll view is back inside.
    @State private var returnMinutes: Double?
    /// Predicts the offset between scroll updates while the dial glides.
    @State private var glide = DialGlide()

    @ScaledMetric(relativeTo: .caption) private var arrowSize = HugoLayout.Size.durationDialArrowSize

    /// How long the finger rests before the dial zooms in.
    private static var holdDuration: Duration { .milliseconds(400) }
    /// How long a zoomed dial waits at rest before it zooms out.
    private static var zoomOutDelay: Duration { .milliseconds(700) }
    /// How long the drawn needle takes to close in on the real one.
    private static var needleGlideDuration: TimeInterval { 0.35 }
    /// Empty scroll room before 0 and after the maximum, so a zoomed drag has
    /// room to move even at the ends. Snapping keeps the value inside.
    private static var edgeRoom: CGFloat { 500 }

    private var scale: DurationDialScale {
        DurationDialScale(
            maxDuration: maxDuration, coarseSpacing: HugoLayout.Size.durationDialSpacing,
            fineSpacing: HugoLayout.Size.durationDialFineSpacing)
    }

    private var isUserScrolling: Bool { phase == .interacting || phase == .decelerating }

    private var needleMinutes: Double {
        anchor.needleMinutes(at: offset, pointsPerMinute: scale.pointsPerMinute(isZoomed: isZoomed))
    }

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
            guard width > 0 else { return }
            // The margins changed, so the offsets did too. Anchor again where the dial lands.
            let minutes = scale.minutes(for: duration)
            pendingAnchorMinutes = minutes
            selectedMinute = Int(minutes.rounded())
            scrollToCenter(minutes: minutes)
        }
        .onChange(of: duration) { _, newValue in
            guard isPositioned, newValue != lastWritten else { return }
            lastWritten = nil
            show(minutes: scale.minutes(for: newValue))
        }
        .task(id: holdToken) { await zoomInIfHeld() }
        .task(id: zoomOutToken) { await zoomOutAfterPause() }
        .task(id: transition) { await finishTransition() }
        .sensoryFeedback(trigger: selectedMinute) { _, newMinute in
            guard isUserScrolling else { return nil }
            return scale.tickKind(forMinute: newMinute) == .hour ? .impact(weight: .medium) : .selection
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: zoomHaptic)
    }

    /// The ticks on a shared baseline, with an arrow under the selected one.
    /// While a transition runs or the dial scrolls, the ticks are redrawn every
    /// frame. A slowing scroll view lowers the frame rate unevenly on its own,
    /// which made the end of a flick stutter.
    private func ticks(scale: DurationDialScale) -> some View {
        VStack(spacing: HugoLayout.Spacing.tight) {
            TimelineView(.animation(minimumInterval: nil, paused: transition == nil && !isUserScrolling)) { context in
                DurationDialTicks(
                    needleMinutes: drawnNeedleMinutes(at: context.date),
                    scale: scale, increasedContrast: contrast == .increased,
                    zoomProgress: drawnZoom(at: context.date))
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
                .frame(width: scale.coarseLength)
                .padding(.horizontal, Self.edgeRoom)
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, dialWidth / 2, for: .scrollContent)
        .scrollPosition($position)
        .scrollTargetBehavior(
            DurationDialSnapBehavior(
                anchor: anchor, pointsPerMinute: scale.pointsPerMinute(isZoomed: isZoomed),
                stepMinutes: scale.stepMinutes(isZoomed: isZoomed), maxMinutes: scale.maxMinutes,
                room: Self.edgeRoom, glide: glide)
        )
        .onGeometryChange(for: CGFloat.self) {
            $0.size.width
        } action: { width in
            dialWidth = width
        }
        .onScrollGeometryChange(for: CGFloat.self) {
            $0.contentOffset.x + $0.contentInsets.leading - Self.edgeRoom
        } action: { _, newOffset in
            offsetChanged(to: newOffset)
        }
        .onScrollPhaseChange { oldPhase, newPhase in
            phaseChanged(from: oldPhase, to: newPhase)
        }
        .onTapGesture(coordinateSpace: .named(durationAreaSpace)) { location in
            if headerFrame.contains(location) { onHeaderTap() }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("entry.duration.label"))
        .accessibilityValue(Text(verbatim: ServiceDurationFormatter.accessibilityString(from: duration)))
        .accessibilityAdjustableAction { direction in
            let step = DurationDialScale.coarseStepMinutes
            let current = Int(scale.minutes(for: duration).rounded())
            let next =
                switch direction {
                case .increment: (current / step + 1) * step
                case .decrement: ((current + step - 1) / step - 1) * step
                @unknown default: current
                }
            duration = scale.duration(forMinutes: next)
        }
    }

    /// The minutes the needle is drawn at: between scroll updates while the
    /// dial glides, and lagging behind while a transition closes in.
    private func drawnNeedleMinutes(at date: Date) -> Double {
        let lag = transition?.needleLag(at: date) ?? 0
        if let returnMinutes { return returnMinutes + lag }
        let pointsPerMinute = scale.pointsPerMinute(isZoomed: isZoomed)
        let minutes = anchor.needleMinutes(at: glide.offset(at: date), pointsPerMinute: pointsPerMinute)
        return scale.rubberBandedMinutes(minutes, pointsPerMinute: pointsPerMinute, limit: dialWidth / 2) + lag
    }

    /// The finger lifted past an end of the day. The scroll view goes back on
    /// its own terms, so the ticks ignore it and glide back to the end.
    private func returnInsideIfNeeded() {
        let pointsPerMinute = scale.pointsPerMinute(isZoomed: isZoomed)
        let bound = min(Double(scale.maxMinutes), max(0, needleMinutes))
        guard needleMinutes != bound else { return }
        let drawn = scale.rubberBandedMinutes(needleMinutes, pointsPerMinute: pointsPerMinute, limit: dialWidth / 2)
        startTransition(toZoom: isZoomed ? 1 : 0, needleLag: drawn - bound)
        returnMinutes = bound
    }

    // MARK: - Scrolling

    private func offsetChanged(to newOffset: CGFloat) {
        offset = newOffset
        glide.record(newOffset, at: .now)
        // Back inside, give or take rounding, so the ticks follow the scroll view again.
        if returnMinutes != nil, (-0.01...Double(scale.maxMinutes) + 0.01).contains(needleMinutes) {
            returnMinutes = nil
        }
        if let pending = pendingAnchorMinutes, !isUserScrolling {
            // A quiet scroll or a layout change. Whatever offset it landed on, it shows these minutes.
            anchor = .init(offset: newOffset, minutes: pending)
            isPositioned = true
            return
        }
        if isUserScrolling { commit() }
        if phase == .interacting, !isZoomed, abs(newOffset - holdReferenceOffset) > 1 {
            holdReferenceOffset = newOffset
            holdToken += 1
        }
    }

    private func phaseChanged(from oldPhase: ScrollPhase, to newPhase: ScrollPhase) {
        glide.isGliding = newPhase == .decelerating
        phase = newPhase
        if oldPhase == .interacting, newPhase != .interacting { returnInsideIfNeeded() }
        switch newPhase {
        case .interacting:
            returnMinutes = nil
            pendingAnchorMinutes = nil
            // Touching the dial again cancels a pending zoom out.
            zoomOutToken += 1
            if !isZoomed {
                holdReferenceOffset = offset
                holdToken += 1
            }
        case .idle:
            if isZoomed {
                zoomOutToken += 1
            } else if oldPhase == .interacting || oldPhase == .decelerating {
                commit()
                recenter()
            }
        default:
            break
        }
    }

    /// Writes the duration of the selected minute.
    private func commit() {
        let minute = anchor.selectedMinute(
            at: offset, pointsPerMinute: scale.pointsPerMinute(isZoomed: isZoomed),
            stepMinutes: scale.stepMinutes(isZoomed: isZoomed), maxMinutes: scale.maxMinutes)
        if minute != selectedMinute { selectedMinute = minute }
        let newDuration = scale.duration(forMinutes: minute)
        guard newDuration != duration else { return }
        lastWritten = newDuration
        duration = newDuration
    }

    /// Shows a duration set from outside, such as a typed one. The ticks glide
    /// to it, and the scroll view moves there quietly.
    private func show(minutes: Double) {
        returnMinutes = nil
        let lag = needleMinutes - minutes
        anchor = .init(offset: offset, minutes: minutes)
        selectedMinute = Int(minutes.rounded())
        startTransition(toZoom: isZoomed ? 1 : 0, needleLag: lag)
        recenter()
    }

    /// Moves the scroll view to where a zoomed-out dial shows the current
    /// minutes, so both ends of the day stay in reach. The needle keeps its
    /// minutes, because the dial anchors again where the scroll lands.
    private func recenter() {
        guard !isZoomed, !isUserScrolling, dialWidth > 0 else { return }
        let minutes = needleMinutes
        pendingAnchorMinutes = minutes
        guard abs(scale.centeredOffset(forMinutes: minutes) - offset) > 0.5 else { return }
        scrollToCenter(minutes: minutes)
    }

    private func scrollToCenter(minutes: Double) {
        let target = scale.centeredOffset(forMinutes: minutes) + Self.edgeRoom - dialWidth / 2
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { position.scrollTo(x: target) }
    }

    // MARK: - Zoom

    /// Waits for the finger to rest, then zooms in. A new `holdToken` cancels
    /// the wait, so only a finger that stayed within a point counts.
    private func zoomInIfHeld() async {
        guard phase == .interacting, !isZoomed else { return }
        do {
            try await Task.sleep(for: Self.holdDuration)
        } catch {
            return
        }
        guard phase == .interacting, !isZoomed else { return }
        zoomIn()
    }

    /// Counts single minutes from the minute the readout shows. The ticks start
    /// where they were and glide onto that minute while they spread out.
    private func zoomIn() {
        let shown = scale.minutes(for: duration)
        let lag = needleMinutes - shown
        startTransition(toZoom: 1, needleLag: lag)
        anchor = .init(offset: offset, minutes: shown)
        isZoomed = true
        zoomHaptic += 1
    }

    /// Waits at rest, then zooms out. A touch in the meantime restarts the
    /// token, so the dial stays zoomed for another adjustment.
    private func zoomOutAfterPause() async {
        guard isZoomed, phase == .idle else { return }
        do {
            try await Task.sleep(for: Self.zoomOutDelay)
        } catch {
            return
        }
        guard isZoomed, phase == .idle else { return }
        zoomOut()
    }

    private func zoomOut() {
        let shown = scale.minutes(for: duration)
        let lag = needleMinutes - shown
        startTransition(toZoom: 0, needleLag: lag)
        anchor = .init(offset: offset, minutes: shown)
        isZoomed = false
        recenter()
    }

    // MARK: - Transition

    /// The zoom the ticks are drawn at.
    private func drawnZoom(at date: Date) -> CGFloat {
        transition?.zoom(at: date) ?? (isZoomed ? 1 : 0)
    }

    /// Starts animating the ticks to `toZoom`, with the drawn needle starting
    /// `needleLag` minutes away from the real one. Call it before changing
    /// `isZoomed`, so it starts from the zoom on screen.
    private func startTransition(toZoom: CGFloat, needleLag: Double) {
        guard !reduceMotion else {
            transition = nil
            return
        }
        let now = Date.now
        transition = DialTransition(
            start: now, needleDuration: Self.needleGlideDuration, fromZoom: drawnZoom(at: now), toZoom: toZoom,
            startLag: needleLag + (transition?.needleLag(at: now) ?? 0))
    }

    private func finishTransition() async {
        guard let current = transition else { return }
        try? await Task.sleep(for: .seconds(current.duration))
        guard !Task.isCancelled, transition == current else { return }
        transition = nil
    }
}

/// An animation of the ticks: the zoom moves from one value to another on a
/// spring that bounces a little past it, and the drawn needle starts some
/// minutes away from the real one and eases in without bouncing. The dial
/// draws it frame by frame, because a `Canvas` does not animate.
private struct DialTransition: Equatable {
    /// The zoom's spring. The ticks spread a little past single minutes, or
    /// squeeze a little past 5 minutes, and settle back.
    private static let zoomSpring = Spring(duration: 0.4, bounce: 0.3)

    let start: Date
    let needleDuration: TimeInterval
    let fromZoom: CGFloat
    let toZoom: CGFloat
    let startLag: Double

    /// How long the transition runs, until both the needle and the spring have settled.
    var duration: TimeInterval { max(needleDuration, Self.zoomSpring.settlingDuration) }

    func zoom(at date: Date) -> CGFloat {
        let elapsed = max(0, date.timeIntervalSince(start))
        guard elapsed < Self.zoomSpring.settlingDuration else { return toZoom }
        let progress = Self.zoomSpring.value(target: 1.0, time: elapsed)
        return fromZoom + (toZoom - fromZoom) * CGFloat(progress)
    }

    /// Eased from the start lag to none. It slows down toward the end.
    func needleLag(at date: Date) -> Double {
        guard needleDuration > 0 else { return 0 }
        let linear = min(1, max(0, date.timeIntervalSince(start) / needleDuration))
        return startLag * pow(1 - linear, 3)
    }
}

/// Settles a scroll on the nearest tick, or on the nearest minute while zoomed
/// in. A zoomed-out flick is pulled to a nearby whole hour or quarter, more the
/// further it glides from where the finger lifted. The dial's content offset runs from minus half the dial width, and the
/// strip has `room` of empty space at both ends, so the target is shifted by
/// both before and after snapping.
private struct DurationDialSnapBehavior: ScrollTargetBehavior {
    let anchor: DurationDialScale.Anchor
    let pointsPerMinute: CGFloat
    let stepMinutes: Int
    let maxMinutes: Int
    let room: CGFloat
    let glide: DialGlide

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        let inset = context.containerSize.width / 2
        let offset = target.rect.origin.x + inset - room
        let snapped = anchor.snappedOffset(
            offset, from: glide.offset(at: .now), pointsPerMinute: pointsPerMinute, stepMinutes: stepMinutes,
            maxMinutes: maxMinutes)
        glide.target = snapped
        target.rect.origin.x = snapped - inset + room
    }
}

/// Draws a gliding dial smoothly. A slowing scroll view sends its offset less
/// often, down to 30 times a second at the end, and in steps of whole pixels,
/// which made the ticks stutter before they settled. While the dial glides,
/// this predicts the offset between updates from the recent speed, never past
/// the offset where the scroll will stop. It is not observed: the ticks read
/// it every frame anyway.
@MainActor
private final class DialGlide {
    /// True while the scroll view decelerates after a flick.
    var isGliding = false
    /// The offset where the scroll will stop.
    var target: CGFloat?
    private var lastOffset: CGFloat = 0
    private var lastTime = Date.distantPast
    /// Points per second, smoothed over the last updates.
    private var velocity: CGFloat = 0

    func record(_ offset: CGFloat, at time: Date) {
        let interval = time.timeIntervalSince(lastTime)
        if interval > 0, interval < 0.1 {
            let measured = (offset - lastOffset) / interval
            velocity = velocity == 0 ? measured : (velocity + measured) / 2
        } else {
            velocity = 0
        }
        lastOffset = offset
        lastTime = time
    }

    func offset(at date: Date) -> CGFloat {
        guard isGliding else { return lastOffset }
        let elapsed = min(max(0, date.timeIntervalSince(lastTime)), 0.05)
        let predicted = lastOffset + velocity * elapsed
        guard let target else { return predicted }
        if velocity > 0, target >= lastOffset { return min(predicted, target) }
        if velocity < 0, target <= lastOffset { return max(predicted, target) }
        return lastOffset
    }
}

private struct PreviewDial: View {
    @State var duration: TimeInterval

    var body: some View {
        Form {
            DurationDial(duration: $duration, maxDuration: 24 * 3600, onHeaderTap: {}) {
                DurationReadout(duration: duration, isTyping: false, onActivate: {})
            }
            .listRowInsets(.init(top: 8, leading: 0, bottom: 8, trailing: 0))
        }
    }
}

#Preview("90 minutes") { PreviewDial(duration: 90 * 60) }
#Preview("Empty") { PreviewDial(duration: 0) }
