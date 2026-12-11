import Combine
import SwiftUI

/// The first-run setup, shown full screen. One container holds the three
/// pages side by side. The top bar (back button and progress) and the bottom
/// button stay fixed; only the page content slides.
struct OnboardingView: View {
    let onComplete: () -> Void

    @State private var flow = OnboardingFlow()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ForEach(OnboardingStep.allCases, id: \.self) { step in
                let index = step.rawValue
                let current = flow.step.rawValue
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
            OnboardingTopBar(step: flow.step, canGoBack: flow.canGoBack) {
                flow.back()
            }
        }
        .safeAreaBar(edge: .bottom) {
            OnboardingStepBar(
                titleKey: flow.isLastStep ? "splash.action.complete" : "onboarding.action.continue",
                isEnabled: flow.canContinue
            ) {
                flow.advance()
            }
        }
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
        case .overseer:
            OnboardingOverseerPage(flow: flow, isCurrent: isCurrent)
        }
    }
}

#Preview {
    OnboardingView(onComplete: {})
}
