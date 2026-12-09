import SwiftUI

/// The duration as hours and minutes. At rest it reads "1 h 05 min", always
/// with both parts so the layout does not reflow. While typing it reads
/// "1:05", the way the digits are entered, and a caret blinks after the
/// minutes, where digits enter. The numbers keep their place, "h" morphs into
/// a colon and "min" folds away. VoiceOver reads it as a button that calls
/// `onActivate`.
struct DurationReadout: View {
    let duration: TimeInterval
    let isTyping: Bool
    let onActivate: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize = HugoLayout.Size.durationReadoutNumberSize
    @ScaledMetric(relativeTo: .title3) private var unitSize: CGFloat = 20
    @State private var isCaretVisible = true

    /// A part that is zero is toned down, so the part that counts stands out.
    /// With Increase Contrast it stays easier to read.
    private var zeroOpacity: Double { contrast == .increased ? 0.55 : 0.3 }

    private var hours: Int { ServiceDurationFormatter.wholeHours(from: duration) }
    private var minutes: Int { ServiceDurationFormatter.remainderMinutes(from: duration) }

    /// The hours take two digits at rest, so 9 h and 10 h take the same room.
    /// While typing they take the room they need, so "0:00" stays centered.
    private var hoursSlot: String { isTyping && hours < 10 ? "0" : "00" }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            ZStack(alignment: .trailing) {
                number(hoursSlot).hidden()
                number(hours, format: .number)
            }
            .opacity(hours == 0 ? zeroOpacity : 1)
            .animation(.snappy, value: hours)
            hoursMark
            number(minutes, format: .number.precision(.integerLength(2...)))
                .opacity(minutes == 0 ? zeroOpacity : 1)
                .overlay(alignment: .trailing) { caret }
                .padding(.trailing, HugoLayout.Spacing.compact)
                .animation(.snappy, value: minutes)
            if !isTyping {
                unit("duration.minutesUnit")
                    .opacity(minutes == 0 ? zeroOpacity : 1)
                    .padding(.leading, HugoLayout.Spacing.small)
                    .animation(.snappy, value: minutes)
                    .transition(unitTransition)
            }
        }
        .motion(Motion.presence, value: isTyping)
        .foregroundStyle(Color.primary)
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, minHeight: 44)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("entry.duration.label"))
        .accessibilityValue(Text(verbatim: ServiceDurationFormatter.accessibilityString(from: duration)))
        .accessibilityHint(Text("entry.duration.typing.hint"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, onActivate)
        .task(id: isTyping) { await blink() }
    }

    private func number(_ value: Int, format: IntegerFormatStyle<Int>) -> some View {
        Text(value, format: format)
            .font(.system(size: numberSize, weight: .bold, design: .serif))
            .monospacedDigit()
            .contentTransition(.numericText(value: Double(value)))
    }

    private func number(_ text: String) -> some View {
        Text(text)
            .font(.system(size: numberSize, weight: .bold, design: .serif))
            .monospacedDigit()
    }

    private var unitTransition: AnyTransition {
        .opacity.combined(with: .scale(scale: 0.8))
    }

    /// The "h" at rest and the colon while typing. It is one view, so the
    /// change morphs in place: the text cross-fades while the font size, weight
    /// and spacing animate, instead of one view leaving as another arrives.
    private var hoursMark: some View {
        let label: Text = isTyping ? Text(verbatim: ":") : Text("entry.duration.hoursUnit")
        return
            label
            .font(
                .system(
                    size: isTyping ? numberSize : unitSize,
                    weight: isTyping ? .bold : .semibold,
                    design: .serif)
            )
            .opacity(isTyping ? 0.7 : (hours == 0 ? zeroOpacity : 1) * 0.7)
            .padding(.horizontal, isTyping ? 0 : HugoLayout.Spacing.small)
    }

    private func unit(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .font(.system(.title3, design: .serif, weight: .semibold))
            .opacity(0.7)
    }

    /// A thin bar just after the minutes, in their trailing padding.
    @ViewBuilder
    private var caret: some View {
        if isTyping {
            Capsule()
                .fill(Color.hugoAccent)
                .frame(width: HugoLayout.Size.durationReadoutCaretWidth)
                .padding(.vertical, HugoLayout.Spacing.tight)
                .offset(x: HugoLayout.Spacing.compact)
                .opacity(isCaretVisible ? 1 : 0)
        }
    }

    /// Blinks the caret while typing. With Reduce Motion it stays on.
    private func blink() async {
        isCaretVisible = true
        guard isTyping, !reduceMotion else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(530))
            isCaretVisible.toggle()
        }
    }
}

#Preview("At rest") {
    DurationReadout(duration: 65 * 60, isTyping: false, onActivate: {})
        .padding()
}

#Preview("Typing") {
    DurationReadout(duration: 45 * 60, isTyping: true, onActivate: {})
        .padding()
}
