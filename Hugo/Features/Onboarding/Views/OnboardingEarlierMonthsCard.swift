import SwiftUI

/// The card on the publisher status page that opens the earlier months editor. It says how much
/// the year already holds, and its button reads Add until something is saved, then Edit.
struct OnboardingEarlierMonthsCard: View {
    /// Nil until the stored data has loaded.
    let summary: EarlierMonthsSummary?
    let action: () -> Void

    private var isEmpty: Bool { summary?.isEmpty ?? true }

    var body: some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.spacious) {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.tight) {
                Label {
                    Text("onboarding.earlierMonths.card.title")
                        .font(.headline)
                } icon: {
                    Image(systemName: "calendar.badge.clock")
                        .foregroundStyle(.hugoAccent)
                        .accessibilityHidden(true)
                }

                if let summary, !summary.isEmpty {
                    Text("onboarding.earlierMonths.card.summary.\(summary.months).\(summary.hours)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                } else {
                    Text("onboarding.earlierMonths.card.detail")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Button(action: action) {
                Text(isEmpty ? "onboarding.earlierMonths.card.add" : "onboarding.earlierMonths.card.edit")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            .controlSize(.large)
        }
        .padding(HugoLayout.Spacing.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: HugoLayout.CornerRadius.card))
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    OnboardingEarlierMonthsCard(summary: nil) {}
        .padding()
}
