import Combine
import SwiftUI

/// The first-run setup, shown full screen. One container inside a
/// `NavigationStack` holds the three pages side by side. The navigation bar
/// has the back button, progress dots in the middle (not on the welcome
/// page), and an iCloud button on the right when iCloud filled in the page's
/// setting. The bottom button sits in a `safeAreaBar`. Both bars stay fixed
/// while the page content slides.
struct OnboardingView: View {
    let onComplete: () -> Void

    @State private var flow = OnboardingFlow()
    @State private var showsCloudNote = false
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { Color(.systemGroupedBackground).ignoresSafeArea() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let stepNumber = flow.stepNumber {
                ToolbarItem(placement: .principal) {
                    OnboardingProgressDots(count: flow.stepCount, current: stepNumber - 1)
                }
                .sharedBackgroundVisibility(.hidden)
            }
            if flow.canGoBack {
                ToolbarItem(placement: .topBarLeading) {
                    Button("onboarding.action.back", systemImage: "chevron.backward") {
                        changePage { flow.back() }
                    }
                }
            }
            if flow.showsCloudNote(for: flow.step) {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("onboarding.cloudNote.button", systemImage: "checkmark.icloud") {
                        showsCloudNote = true
                    }
                    .popover(isPresented: $showsCloudNote) {
                        Text("onboarding.cloudNote")
                            .font(.subheadline)
                            .padding()
                            .frame(minWidth: 220)
                            .presentationCompactAdaptation(.popover)
                    }
                }
            }
        }
        .safeAreaBar(edge: .bottom) {
            OnboardingStepBar(
                isLast: flow.isLastStep,
                isEnabled: flow.canContinue
            ) {
                changePage { flow.advance() }
            }
        }
        .onChange(of: flow.step) {
            showsCloudNote = false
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

    /// Slides to another page. The animation has to be explicit: inside a
    /// `NavigationStack`, an `.animation(_:value:)` on the pages did not run.
    private func changePage(_ change: () -> Void) {
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : Motion.presence, change)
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
