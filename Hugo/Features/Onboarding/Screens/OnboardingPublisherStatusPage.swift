import SwiftData
import SwiftUI

/// Onboarding page 1 of 2: the publisher status, which sets the user's goal.
/// Picking a status does not advance. The container keeps Continue off until
/// a status is chosen. A status with a yearly goal also offers the earlier months card.
struct OnboardingPublisherStatusPage: View {
    let flow: OnboardingFlow
    /// Whether this page is the one on screen.
    let isCurrent: Bool

    @Environment(\.modelContext) private var modelContext
    @State private var isShowingEarlierMonths = false
    @State private var summary: EarlierMonthsSummary?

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
                OnboardingGoalFigureView(figure: flow.goalFigure)
                    .transition(.opacity)

                VStack(spacing: HugoLayout.Spacing.compact) {
                    PublisherStatusOptionsView(selection: selection, rowStyle: .card)
                }
                .sensoryFeedback(.selection, trigger: flow.publisherStatus)

                if flow.offersEarlierMonths {
                    OnboardingEarlierMonthsCard(summary: summary) {
                        isShowingEarlierMonths = true
                    }
                    .transition(.opacity)
                }
            }
            .motion(Motion.presence, value: flow.publisherStatus)
        }
        .task(id: isCurrent) {
            guard isCurrent else { return }
            loadSummary()
        }
        .sheet(isPresented: $isShowingEarlierMonths, onDismiss: loadSummary) {
            EarlierMonthsView(year: flow.earlierMonthsYear)
        }
    }

    private func loadSummary() {
        summary = try? EarlierMonthsSummary(
            source: EarlierMonthsService(context: modelContext).load(year: flow.earlierMonthsYear))
    }
}

#Preview {
    OnboardingPublisherStatusPage(flow: OnboardingFlow(), isCurrent: true)
        .modelContainer(.preview)
}
