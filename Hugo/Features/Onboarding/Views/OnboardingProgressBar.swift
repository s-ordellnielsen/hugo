import SwiftUI

/// One segment per setup page. Each segment up to the current page fills
/// with the accent color, with a little spring. VoiceOver reads "Step 1 of 2".
struct OnboardingProgressBar: View {
    /// The current page's number, or nil on the welcome page.
    let current: Int?
    let total: Int

    var body: some View {
        HStack(spacing: HugoLayout.Spacing.tight) {
            ForEach(1...total, id: \.self) { number in
                let filled = (current ?? 0) >= number
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(Color.hugoAccent)
                        .scaleEffect(x: filled ? 1 : 0, anchor: .leading)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 6)
            }
        }
        .motion(Motion.progress, value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("onboarding.step.\(current ?? 0).\(total)"))
    }
}

#Preview {
    OnboardingProgressBar(current: 1, total: 2)
        .padding()
}
