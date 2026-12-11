import SwiftUI

/// The duration control: the readout and the dial in one swipe area. Tapping
/// the readout opens the number pad, and the digits typed fill from the right
/// like a microwave: 130 is 1 h 30 min. Each edit writes the duration, so the
/// dial follows. `isTyping` is optional and tells the parent while the number pad is up.
struct DurationInput: View {
    @Binding var duration: TimeInterval
    @Binding var isTyping: Bool
    let maxDuration: TimeInterval

    @FocusState private var isFocused: Bool
    @State private var typed: TypedDuration

    init(duration: Binding<TimeInterval>, isTyping: Binding<Bool> = .constant(false), maxDuration: TimeInterval) {
        _duration = duration
        _isTyping = isTyping
        self.maxDuration = maxDuration
        _typed = State(initialValue: TypedDuration(maxDuration: maxDuration))
    }

    var body: some View {
        DurationDial(
            duration: $duration, maxDuration: maxDuration,
            onHeaderTap: { isFocused = true }
        ) {
            DurationReadout(duration: duration, isTyping: isFocused, onActivate: { isFocused = true })
                .accessibilitySortPriority(1)
        }
        .background { hiddenField }
        .onChange(of: isFocused) {
            // The first key starts fresh, and leaving the field keeps the duration.
            typed = TypedDuration(maxDuration: maxDuration)
            isTyping = isFocused
        }
        .onChange(of: duration) { _, newValue in
            // The dial moved the duration, so the next key starts fresh again.
            if newValue != typed.duration { typed = TypedDuration(maxDuration: maxDuration) }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("common.done", systemImage: "keyboard.chevron.compact.down") { isFocused = false }
            }
        }
    }

    /// An invisible field that owns the number pad.
    private var hiddenField: some View {
        TextField(
            "",
            text: Binding(
                get: { typed.digits },
                set: { text in
                    typed.replaceDigits(with: text)
                    duration = typed.duration
                })
        )
        .keyboardType(.numberPad)
        .focused($isFocused)
        .frame(width: 1, height: 1)
        .opacity(0)
        .accessibilityHidden(true)
    }
}

#Preview {
    @Previewable @State var duration: TimeInterval = 90 * 60
    @Previewable @State var isTyping = false
    Form {
        DurationInput(duration: $duration, isTyping: $isTyping, maxDuration: 24 * 3600)
            .listRowInsets(.init(top: 8, leading: 0, bottom: 8, trailing: 0))
    }
}
