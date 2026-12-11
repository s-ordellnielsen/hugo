import Combine
import SwiftUI

/// The first-run setup, shown full screen. One container inside a
/// `NavigationStack` holds the three pages side by side. The back button sits
/// in the navigation bar and the bottom button in a `safeAreaBar`, so both
/// stay fixed while the page content slides.
struct OnboardingView: View {
    let onComplete: () -> Void

    @State private var flow = OnboardingFlow()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            pages
        }
        .interactiveDismissDisabled(true)
    }

    private var pages: some View {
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
        .toolbar {
            if flow.canGoBack {
                ToolbarItem(placement: .topBarLeading) {
                    Button("onboarding.action.back", systemImage: "chevron.backward") {
                        flow.back()
                    }
                }
            }
        }
        .safeAreaBar(edge: .bottom) {
            OnboardingStepBar(
                isLast: flow.isLastStep,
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
