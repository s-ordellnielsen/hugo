import SwiftUI

/// A preview of the report greeting, shown as a message bubble from the user.
/// The caption above it explains what the bubble is.
struct OnboardingGreetingBubble: View {
    let text: String
    let caption: LocalizedStringKey
    /// Explains the preview below the bubble, for example that it can be changed later.
    let footnote: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.compact) {
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .padding(HugoLayout.Spacing.spacious)
                .background(
                    Color(.tertiarySystemFill),
                    in: UnevenRoundedRectangle(
                        topLeadingRadius: 20, bottomLeadingRadius: 20,
                        bottomTrailingRadius: 6, topTrailingRadius: 20)
                )
                .frame(maxWidth: .infinity, alignment: .trailing)
            Text(footnote)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    OnboardingGreetingBubble(
        text: "Hi Anna!\nHere is my report for December.",
        caption: "onboarding.overseer.greetingCaption",
        footnote: "onboarding.overseer.greetingFootnote"
    )
    .padding()
}
