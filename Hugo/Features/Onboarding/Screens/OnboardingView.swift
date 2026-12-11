import Combine
import SwiftData
import SwiftUI

/// The first-run setup, shown full screen. One container holds the three
/// pages side by side. The top bar (back button and progress) and the bottom
/// button stay fixed; only the page content slides.
struct OnboardingView: View {
    let onComplete: () -> Void

    @State private var flow = OnboardingFlow()
    @State private var earlierMonths = EarlierMonthsFormModel()
    @State private var saveError: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ZStack {
            ForEach(flow.steps, id: \.self) { step in
                let index = flow.steps.firstIndex(of: step) ?? 0
                let current = flow.steps.firstIndex(of: flow.step) ?? 0
                let reduce = reduceMotion
                page(for: step)
                    .visualEffect { content, proxy in
                        content
                            .offset(x: reduce ? 0 : CGFloat(index - current) * proxy.size.width)
                            .opacity(index == current ? 1 : 0)
                    }
                    .accessibilityHidden(step != flow.step)
                    .allowsHitTesting(step == flow.step)
            }
        }
        .motion(Motion.presence, value: flow.step)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { Color(.systemGroupedBackground).ignoresSafeArea() }
        .safeAreaBar(edge: .top) {
            OnboardingTopBar(stepNumber: flow.stepNumber, stepCount: flow.stepCount, canGoBack: flow.canGoBack) {
                flow.back()
            }
        }
        .safeAreaBar(edge: .bottom) {
            OnboardingStepBar(
                isLast: flow.isLastStep,
                isEnabled: flow.canContinue
            ) {
                advance()
            }
        }
        .errorAlert(message: $saveError)
        .onChange(of: flow.step) {
            AccessibilityNotification.ScreenChanged().post()
        }
        .onReceive(
            NotificationCenter.default
                .publisher(for: UserDefaults.didChangeNotification)
                .receive(on: RunLoop.main)
        ) { _ in
            flow.refreshFromDefaults()
        }
        .sensoryFeedback(.success, trigger: flow.isFinishing) { _, finishing in finishing }
        .task(id: flow.isFinishing) {
            guard flow.isFinishing else { return }
            do {
                try await Task.sleep(for: .milliseconds(350))
            } catch {
                return
            }
            onComplete()
        }
        .interactiveDismissDisabled(true)
    }

    @ViewBuilder
    private func page(for step: OnboardingStep) -> some View {
        let isCurrent = step == flow.step
        switch step {
        case .welcome:
            OnboardingWelcomePage(isCurrent: isCurrent)
        case .publisherStatus:
            OnboardingPublisherStatusPage(flow: flow, isCurrent: isCurrent)
        case .earlierMonths:
            OnboardingEarlierMonthsPage(model: earlierMonths, isCurrent: isCurrent)
        case .overseer:
            OnboardingOverseerPage(flow: flow, isCurrent: isCurrent)
        }
    }

    /// Saves the earlier months when leaving that page, then moves on. Going back does not save,
    /// so typed hours stay in the model until Continue.
    private func advance() {
        if flow.step == .earlierMonths {
            do {
                try earlierMonths.save(using: EarlierMonthsService(context: modelContext))
            } catch {
                saveError = error.localizedDescription
                return
            }
        }
        flow.advance()
    }
}

#Preview {
    OnboardingView(onComplete: {})
}
