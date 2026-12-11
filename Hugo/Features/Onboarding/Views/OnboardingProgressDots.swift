import SwiftUI

/// One dot for every onboarding setup page, in the middle of the navigation bar.
/// The dot of the current page is in the accent color and pulses. The others
/// are white. VoiceOver reads it as one item, "Step 2 of 3".
struct OnboardingProgressDots: View {
    let count: Int
    /// The position of the current page, starting at 0.
    let current: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let inactiveColor = Color(.secondarySystemGroupedBackground)

    var body: some View {
        HStack(spacing: HugoLayout.Spacing.compact) {
            ForEach(0..<count, id: \.self) { index in
                let isCurrent = index == current
                Image(systemName: "circle.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(isCurrent ? AnyShapeStyle(.hugoAccent) : AnyShapeStyle(inactiveColor))
                    .symbolEffect(.pulse, options: .repeating, isActive: isCurrent && !reduceMotion)
            }
        }
        .motion(Motion.value, value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("onboarding.step.\(current + 1).\(count)")
    }
}

#Preview {
    OnboardingProgressDots(count: 3, current: 1)
}
