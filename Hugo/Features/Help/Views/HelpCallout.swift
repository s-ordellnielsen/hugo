import SwiftUI

/// The card for a `>` quote and for a GitHub alert. A quote has no symbol or
/// title. An alert has a symbol on the leading side and a title above its
/// content.
struct HelpCallout<Content: View>: View {
    private let kind: HelpAlertKind?
    private let content: Content

    @ScaledMetric(relativeTo: .title3) private var symbolWidth = HugoLayout.Size.labelReservedIconWidth

    init(kind: HelpAlertKind? = nil, @ViewBuilder content: () -> Content) {
        self.kind = kind
        self.content = content()
    }

    var body: some View {
        Group {
            if let kind {
                HStack(alignment: .firstTextBaseline, spacing: HugoLayout.Spacing.regular) {
                    Image(systemName: kind.systemImage)
                        .font(.title3)
                        .foregroundStyle(Self.color(for: kind))
                        .frame(width: symbolWidth)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: HugoLayout.Spacing.compact) {
                        Text(kind.title)
                            .font(.headline)
                        content.font(.body)
                    }
                }
                .accessibilityElement(children: .combine)
            } else {
                content
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(HugoLayout.Spacing.card)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: .rect(cornerRadius: HugoLayout.CornerRadius.compactCard)
        )
    }

    private static func color(for kind: HelpAlertKind) -> Color {
        switch kind {
        case .note, .tip, .important: .hugoAccent
        case .warning: .orange
        case .caution: .red
        }
    }
}
