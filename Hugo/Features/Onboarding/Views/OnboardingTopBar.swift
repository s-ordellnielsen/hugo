import SwiftUI

/// The fixed bar above every onboarding page: a back button and the progress
/// bar. On the welcome page both keep their space but are hidden, so the
/// page does not jump when the user moves on.
struct OnboardingTopBar: View {
    /// The page's number, or nil on the welcome page, and the number of numbered pages.
    let stepNumber: Int?
    let stepCount: Int
    let canGoBack: Bool
    let back: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var sideMargin: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? HugoLayout.Spacing.spacious : HugoLayout.Spacing.section
    }

    var body: some View {
        HStack(spacing: HugoLayout.Spacing.spacious) {
            Button(action: back) {
                Image(systemName: "chevron.backward")
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.large)
            .frame(minWidth: HugoLayout.Size.minimumHitTarget, minHeight: HugoLayout.Size.minimumHitTarget)
            .accessibilityLabel(Text("onboarding.action.back"))

            OnboardingProgressBar(current: stepNumber, total: stepCount)
        }
        .opacity(canGoBack ? 1 : 0)
        .accessibilityHidden(!canGoBack)
        .disabled(!canGoBack)
        .padding(.horizontal, sideMargin)
        .padding(.vertical, HugoLayout.Spacing.compact)
        .readableContentWidth()
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    VStack {
        OnboardingTopBar(stepNumber: 1, stepCount: 3, canGoBack: true) {}
        OnboardingTopBar(stepNumber: nil, stepCount: 3, canGoBack: false) {}
        Spacer()
    }
}
