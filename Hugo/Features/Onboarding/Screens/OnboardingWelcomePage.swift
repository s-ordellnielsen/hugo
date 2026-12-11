import SwiftUI

/// The first onboarding page: what Hugo does, in four rows, and that Hugo
/// collects nothing. When the page becomes current, the rows fade in and rise
/// one after another. With Reduce Motion on, they fade in together, without
/// moving.
struct OnboardingWelcomePage: View {
    /// How long the rows wait after the page appears, so the app icon and its
    /// symbols have mostly landed before they start.
    private static let firstRowDelay: Double = 0.9
    /// The time between one row starting and the next.
    private static let rowStagger: Double = 0.08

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
                appearing(0) {
                    OnboardingFeatureRow(
                        symbol: "clock",
                        title: "onboarding.welcome.log.title",
                        detail: "onboarding.welcome.log.detail"
                    )
                }
                appearing(1) {
                    OnboardingFeatureRow(
                        symbol: "calendar",
                        title: "onboarding.welcome.plan.title",
                        detail: "onboarding.welcome.plan.detail"
                    )
                }
                appearing(2) {
                    OnboardingFeatureRow(
                        symbol: "arrow.up.message",
                        title: "onboarding.welcome.report.title",
                        detail: "onboarding.welcome.report.detail"
                    )
                }
                appearing(3) {
                    OnboardingFeatureRow(
                        symbol: "target",
                        title: "onboarding.welcome.goal.title",
                        detail: "onboarding.welcome.goal.detail"
                    )
                }
                appearing(4) {
                    OnboardingNote(symbol: "lock.shield.fill", text: "onboarding.welcome.privacy")
                }
            }
        }
        .onChange(of: isCurrent, initial: true) { _, current in
            if current { isShowingRows = true }
        }
    }

    /// Fades a row in after the rows above it, and slides it up a little
    /// unless Reduce Motion is on. The animation covers only the opacity and
    /// the offset. The rows get their first real width in the same update
    /// that shows them, and animating that made the words fly around.
    private func appearing<Row: View>(_ index: Int, @ViewBuilder row: () -> Row) -> some View {
        let delay = Self.firstRowDelay + Double(index) * Self.rowStagger
        let showing = isShowingRows
        let rise = showing || reduceMotion ? 0 : HugoLayout.Spacing.roomy
        return row()
            .animation((reduceMotion ? .easeInOut(duration: 0.2) : Motion.presence).delay(delay)) { content in
                content
                    .opacity(showing ? 1 : 0)
                    .offset(y: rise)
            }
    }
}

#Preview {
    OnboardingWelcomePage(isCurrent: true)
}
