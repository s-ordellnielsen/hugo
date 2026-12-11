import SwiftUI

/// The large symbol at the top of an onboarding page. It draws itself in
/// when the page becomes the current one, after the slide has mostly
/// finished. With Reduce Motion on it is simply shown. VoiceOver skips it.
struct OnboardingHeroSymbol: View {
    let symbol: String
    let isCurrent: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var symbolSize: CGFloat = 56
    @State private var isDrawn = false

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: symbolSize))
            .foregroundStyle(.hugoAccent)
            .symbolEffect(.drawOn, isActive: !isDrawn && !reduceMotion)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityHidden(true)
            .task(id: isCurrent) {
                guard isCurrent else {
                    isDrawn = false
                    return
                }
                if reduceMotion {
                    isDrawn = true
                    return
                }
                do {
                    try await Task.sleep(for: .milliseconds(250))
                } catch {
                    return
                }
                isDrawn = true
            }
    }
}

#Preview {
    OnboardingHeroSymbol(symbol: OnboardingStep.welcome.heroSymbol, isCurrent: true)
        .padding()
}
