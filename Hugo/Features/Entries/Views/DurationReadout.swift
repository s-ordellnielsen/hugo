import SwiftUI

/// The duration as hours and minutes, always both shown so the layout never
/// reflows. It has no field chrome. While typing, the numbers turn the accent
/// color and a caret blinks after the minutes, where digits enter. VoiceOver
/// reads it as a button that calls `onActivate`.
struct DurationReadout: View {
    let duration: TimeInterval
    let isTyping: Bool
    let onActivate: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize = HugoLayout.Size.durationReadoutNumberSize
    @State private var isCaretVisible = true

    /// A part that is zero is toned down, so the part that counts stands out.
    /// With Increase Contrast it stays easier to read.
    private var zeroOpacity: Double { contrast == .increased ? 0.55 : 0.3 }

    private var hours: Int { ServiceDurationFormatter.wholeHours(from: duration) }
    private var minutes: Int { ServiceDurationFormatter.remainderMinutes(from: duration) }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: HugoLayout.Spacing.small) {
            // Two digits wide, so 9 h and 10 h take the same room.
            Group {
                ZStack(alignment: .trailing) {
                    number("00").hidden()
                    number(hours, format: .number)
                }
                unit("entry.duration.hoursUnit")
            }
            .opacity(hours == 0 ? zeroOpacity : 1)
            .animation(.snappy, value: hours)
            number(minutes, format: .number.precision(.integerLength(2...)))
                .opacity(minutes == 0 ? zeroOpacity : 1)
                .overlay(alignment: .trailing) { caret }
                .padding(.trailing, HugoLayout.Spacing.compact)
                .animation(.snappy, value: minutes)
            unit("duration.minutesUnit")
                .opacity(minutes == 0 ? zeroOpacity : 1)
                .animation(.snappy, value: minutes)
        }
        .foregroundStyle(isTyping ? Color.hugoAccent : Color.primary)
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
