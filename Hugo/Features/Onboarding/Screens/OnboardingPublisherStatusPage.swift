import SwiftUI

/// Onboarding page 1 of 2: the publisher status, which sets the user's goal.
/// Picking a status does not advance. The container keeps Continue off until
/// a status is chosen.
struct OnboardingPublisherStatusPage: View {
    let flow: OnboardingFlow
    /// Whether this page is the one on screen.
    let isCurrent: Bool

    @State private var presentedHelp: HelpArticle?

    /// The stored status, read from and written to `flow`.
    private var selection: Binding<String> {
        Binding(
            get: { flow.publisherStatus },
            set: { flow.selectStatus($0) }
        )
    }

    var body: some View {
        OnboardingPageLayout(
            heroSymbol: OnboardingStep.publisherStatus.heroSymbol,
            isCurrent: isCurrent,
            title: "onboarding.publisherStatus.title",
            explanation: "onboarding.publisherStatus.explanation",
            showsCloudNote: flow.showsCloudNote(for: .publisherStatus)
        ) {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.spacious) {
                VStack(spacing: HugoLayout.Spacing.compact) {
                    PublisherStatusOptionsView(selection: selection, rowStyle: .card)
                }
                .sensoryFeedback(.selection, trigger: flow.publisherStatus)

                if !flow.publisherStatus.isEmpty {
                    OnboardingGoalFigureView(figure: flow.goalFigure)
                        .transition(.opacity)
                }

                if flow.showsCatchUpNote {
                    OnboardingNote(symbol: "calendar.badge.clock", text: "onboarding.catchUp.note")
                    Button("onboarding.catchUp.learnMore") {
                        presentedHelp = .catchUpEarlierMonths
                    }
                    .buttonStyle(.borderless)
                    .frame(minHeight: HugoLayout.Size.minimumHitTarget)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.opacity)
                }
            }
            .motion(Motion.presence, value: flow.publisherStatus)
            .motion(Motion.presence, value: flow.showsCatchUpNote)
        }
        .sheet(item: $presentedHelp) { article in
            HelpView(for: article.resourceName)
        }
    }
}

#Preview {
    OnboardingPublisherStatusPage(flow: OnboardingFlow(), isCurrent: true)
}
