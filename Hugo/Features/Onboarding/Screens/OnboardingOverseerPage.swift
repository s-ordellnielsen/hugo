import SwiftUI

/// Onboarding page 2 of 2: the group overseer, chosen from Contacts. It saves
/// the same settings as Settings → Report → Group Overseer
/// (`OverseerSettingsView`). Continue is always on, so this page is optional.
/// Typing the details by hand is only offered in Settings.
struct OnboardingOverseerPage: View {
    let flow: OnboardingFlow
    /// Whether this page is the one on screen.
    let isCurrent: Bool

    @State private var isPickingContact = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var pickTitle: LocalizedStringKey {
        flow.overseer.fullName.isEmpty ? "report.overseer.pick" : "onboarding.overseer.change"
    }

    /// The symbol beside the name normally, and above it at accessibility
    /// text sizes, so the name keeps the card's full width.
    private var nameLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: HugoLayout.Spacing.compact))
            : AnyLayout(HStackLayout(alignment: .center, spacing: HugoLayout.Spacing.regular))
    }

    var body: some View {
        OnboardingPageLayout(
            hero: OnboardingStep.overseer.hero,
            isCurrent: isCurrent,
            title: "onboarding.overseer.title",
            explanation: "onboarding.overseer.introduction"
        ) {
            card

            // The animation sits on a container that stays, so the bubble's
            // insertion transition plays.
            VStack {
                if let report = flow.reportPreview {
                    OnboardingGreetingBubble(
                        text: report,
                        caption: "onboarding.overseer.greetingCaption",
                        footnote: "onboarding.overseer.greetingFootnote"
                    )
                    .transition(
                        reduceMotion
                            ? .opacity
                            : .move(edge: .bottom).combined(with: .opacity)
                    )
                }
            }
            .motion(Motion.presence, value: flow.reportPreview)
        }
        .background {
            OverseerContactPicker(isPresented: $isPickingContact) {
                pickedFullName, pickedPhone, pickedFirst, pickedLast in
                flow.chooseOverseer(
                    OverseerChoice(
                        fullName: pickedFullName,
                        phoneNumber: pickedPhone,
                        firstName: pickedFirst,
                        lastName: pickedLast
                    ))
            }
        }
    }

    private var card: some View {
        let overseer = flow.overseer
        return VStack(alignment: .leading, spacing: HugoLayout.Spacing.spacious) {
            nameLayout {
                Image(systemName: overseer.fullName.isEmpty ? "person.crop.circle" : "person.crop.circle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(overseer.fullName.isEmpty ? Color.secondary : Color.hugoAccent)
                    .contentTransition(.symbolEffect(.replace))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: HugoLayout.Spacing.tight) {
                    Text(overseer.fullName.isEmpty ? String(localized: "report.overseer.empty") : overseer.fullName)
                        .font(.headline)
                    if !overseer.fullName.isEmpty, !overseer.phoneNumber.isEmpty {
                        Text(overseer.phoneNumber)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .accessibilityElement(children: .combine)

            Button {
                isPickingContact = true
            } label: {
                Text(pickTitle)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            .controlSize(.large)

            // Onboarding only offers Contacts. The note also tells users who
            // would rather not use Contacts that they can continue and type
            // the details in `OverseerSettingsView`.
            Text("onboarding.overseer.contactsNote")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(HugoLayout.Spacing.card)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: HugoLayout.CornerRadius.card))
        .motion(Motion.presence, value: overseer.fullName)
    }
}

#Preview {
    OnboardingOverseerPage(flow: OnboardingFlow(), isCurrent: true)
}
