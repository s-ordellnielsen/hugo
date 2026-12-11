import SwiftUI

/// The content of every onboarding page: a hero, a serif title, a
/// short explanation, a note when the setting came from iCloud, then the
/// page's own content. It scrolls, so the pages work at the largest text
/// sizes. `OnboardingView` draws the background and the fixed bars around it.
struct OnboardingPageLayout<Content: View>: View {
    private let hero: OnboardingHero
    private let isCurrent: Bool
    private let title: LocalizedStringKey
    private let explanation: LocalizedStringKey
    private let showsCloudNote: Bool
    private let content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(
        hero: OnboardingHero,
        isCurrent: Bool,
        title: LocalizedStringKey,
        explanation: LocalizedStringKey,
        showsCloudNote: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.hero = hero
        self.isCurrent = isCurrent
        self.title = title
        self.explanation = explanation
        self.showsCloudNote = showsCloudNote
        self.content = content()
    }

    /// Wide side margins keep the text in a comfortable column. At
    /// accessibility text sizes they narrow, so more words fit on a line.
    /// `OnboardingTopBar` and `OnboardingStepBar` use the same margins.
    private var sideMargin: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? HugoLayout.Spacing.spacious : HugoLayout.Spacing.section
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.section) {
                VStack(alignment: .leading, spacing: HugoLayout.Spacing.compact) {
                    switch hero {
                    case .appIcon(let symbols):
                        OnboardingWelcomeHero(symbols: symbols, isCurrent: isCurrent)
                    case .symbol(let symbol):
                        OnboardingHeroSymbol(symbol: symbol, isCurrent: isCurrent)
                    }
                    Text(title)
                        .font(.system(.largeTitle, design: .serif, weight: .bold))
                        .accessibilityAddTraits(.isHeader)
                    Text(explanation)
                }

                if showsCloudNote {
                    OnboardingNote(symbol: "checkmark.icloud.fill", text: "onboarding.cloudNote")
                        .transition(.opacity)
                }

                content
            }
            .padding(.horizontal, sideMargin)
            .padding(.vertical)
            .frame(maxWidth: .infinity, alignment: .leading)
            .readableContentWidth()
            .motion(Motion.presence, value: showsCloudNote)
        }
    }
}

#Preview {
    OnboardingPageLayout(
        hero: OnboardingStep.publisherStatus.hero,
        isCurrent: true,
        title: "onboarding.publisherStatus.title",
        explanation: "onboarding.publisherStatus.explanation",
        showsCloudNote: true
    ) {
        Text(verbatim: "Content")
    }
}
