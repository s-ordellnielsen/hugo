import SwiftUI

/// A plain button while there are no Bible studies, since one is by far
/// the most common count. Once there is one, a stepper adds more or
/// takes the last one away.
struct BibleStudiesRow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Binding var count: Int

    var body: some View {
        // One row, so the two states can transition into each other.
        ZStack {
            if count == 0 {
                Button {
                    change(swapsRow: true) { count += 1 }
                } label: {
                    Label {
                        Text("entry.biblestudies.add.label").foregroundStyle(.primary)
                    } icon: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(.primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .transition(.blurReplace)
            } else {
                Stepper(
                    onIncrement: { increment() },
                    onDecrement: { decrement() }
                ) {
                    HStack {
                        Label {
                            Text("entry.biblestudies.label")
                        } icon: {
                            Image(systemName: "book.fill").foregroundStyle(.primary)
                        }
                        Spacer()
                        Text(count, format: .number)
                            .foregroundStyle(.secondary)
                            .contentTransition(.numericText(value: Double(count)))
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("entry.biblestudies.label")
                .accessibilityValue(Text(count, format: .number))
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: increment()
                    case .decrement: decrement()
                    @unknown default: break
                    }
                }
                .transition(.blurReplace)
            }
        }
        .sensoryFeedback(trigger: count) { old, new in
            new > old ? .increase : .decrease
        }
    }

    private func increment() {
        change { count += 1 }
    }

    private func decrement() {
        let swapsRow = count == 1
        change(swapsRow: swapsRow) { count = max(0, count - 1) }
    }

    /// Animates the change. The button and the stepper are separate rows, so
    /// the swap between them animates only when the change itself does.
    /// `swapsRow` is true when the change swaps the button and the stepper.
    /// That swap uses the quick animation, so the blur clears at once.
    private func change(swapsRow: Bool = false, _ change: () -> Void) {
        let animation = swapsRow ? Motion.feedback : Motion.value
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : animation, change)
    }
}
