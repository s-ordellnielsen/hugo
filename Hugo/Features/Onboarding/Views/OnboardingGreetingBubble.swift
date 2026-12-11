import SwiftUI

/// An example of the report, shown as a blue message bubble from the user
/// inside a card like the one for the overseer. The caption above the card
/// and the footnote below it sit outside the card, like a section header and
/// footer, and explain what the example is.
struct OnboardingGreetingBubble: View {
    let text: String
    let caption: LocalizedStringKey
    /// Explains the example below the card, for example that the numbers are made up.
    let footnote: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.compact) {
            Text(caption)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, HugoLayout.Spacing.compact)

            Text(text)
                .font(.body)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .padding(HugoLayout.Spacing.spacious)
                .background(
                    LinearGradient(
                        colors: [Color.blue.mix(with: .white, by: 0.25), .blue],
                        startPoint: .top, endPoint: .bottom),
                    in: UnevenRoundedRectangle(
                        topLeadingRadius: 20, bottomLeadingRadius: 20,
                        bottomTrailingRadius: 6, topTrailingRadius: 20)
                )
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(HugoLayout.Spacing.card)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: HugoLayout.CornerRadius.card))

            Text(footnote)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, HugoLayout.Spacing.compact)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    OnboardingGreetingBubble(
        text: "Hi Anna!\nHere is my report for December.\n\nField Service: 10 h\nBible studies: 2",
        caption: "onboarding.overseer.greetingCaption",
        footnote: "onboarding.overseer.greetingFootnote"
    )
    .padding()
    .background(Color(.systemGroupedBackground))
}
