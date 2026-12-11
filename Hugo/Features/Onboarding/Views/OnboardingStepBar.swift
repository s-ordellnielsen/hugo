import SwiftUI

/// The main button at the bottom of every onboarding page. `OnboardingView`
/// puts it in a `safeAreaBar`, so it stays put while the pages slide.
struct OnboardingStepBar: View {
    /// The localization key of the button title, such as "onboarding.action.continue".
    let titleKey: String
    let isEnabled: Bool
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The same side margins as `OnboardingPageLayout`, so the button lines up
    /// with the text above it.
    private var sideMargin: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? HugoLayout.Spacing.spacious : HugoLayout.Spacing.section
    }

    var body: some View {
        Button(action: action) {
            Text(LocalizedStringKey(titleKey))
                .frame(maxWidth: .infinity)
                .contentTransition(.interpolate)
                .motion(Motion.value, value: titleKey)
        }
        .buttonStyle(.glassProminent)
        .tint(.hugoAccent)
        .controlSize(.large)
        .disabled(!isEnabled)
        .padding(.horizontal, sideMargin)
        .padding(.vertical, HugoLayout.Spacing.compact)
        .readableContentWidth()
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    VStack {
        Spacer()
        OnboardingStepBar(titleKey: "onboarding.action.continue", isEnabled: false) {}
    }
}
