import SwiftUI

/// The first onboarding page: what Hugo does, in four rows, and that Hugo
/// collects nothing. When the page becomes current, the rows fade in together
/// and rise a little. With Reduce Motion on, they only fade in.
struct OnboardingWelcomePage: View {
    /// How long the rows wait after the page appears, so the app icon and its
    /// symbols have mostly landed before they start.
    private static let rowsDelay: Double = 0.9

    /// Whether this page is the one on screen.
    let isCurrent: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShowingRows = false

    var body: some View {
        OnboardingPageLayout(
            hero: OnboardingStep.welcome.hero,
            isCurrent: isCurrent,
            title: "splash.title",
            explanation: "splash.subtitle"
        ) {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.section) {
                OnboardingFeatureRow(
                    symbol: "clock",
                    title: "onboarding.welcome.log.title",
                    detail: "onboarding.welcome.log.detail"
                )
                OnboardingFeatureRow(
                    symbol: "calendar",
                    title: "onboarding.welcome.plan.title",
                    detail: "onboarding.welcome.plan.detail"
                )
                OnboardingFeatureRow(
                    symbol: "arrow.up.message",
                    title: "onboarding.welcome.report.title",
                    detail: "onboarding.welcome.report.detail"
                )
                OnboardingFeatureRow(
                    symbol: "target",
                    title: "onboarding.welcome.goal.title",
                    detail: "onboarding.welcome.goal.detail"
                )
                OnboardingNote(symbol: "lock.shield.fill", text: "onboarding.welcome.privacy")
            }
            .opacity(isShowingRows ? 1 : 0)
            .offset(y: isShowingRows || reduceMotion ? 0 : HugoLayout.Spacing.compact)
            .motion(Motion.presence.delay(Self.rowsDelay), value: isShowingRows)
        }
        .onChange(of: isCurrent, initial: true) { _, current in
            if current { isShowingRows = true }
        }
    }
}

#Preview {
    OnboardingWelcomePage(isCurrent: true)
}
