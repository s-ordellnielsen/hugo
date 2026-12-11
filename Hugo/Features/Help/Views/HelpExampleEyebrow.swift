import SwiftUI

/// The small uppercase heading at the top of an example card.
struct HelpExampleEyebrow: View {
    let key: LocalizedStringKey

    var body: some View {
        Text(key)
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .tracking(HugoLayout.Typography.eyebrowTracking)
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }
}
