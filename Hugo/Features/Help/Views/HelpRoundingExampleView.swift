import SwiftUI

/// A static pill that shows what a rounding rule does to one logged duration,
/// for example 1 hour 30 minutes becoming 2 hours.
struct HelpRoundingExampleView: View {
    let rule: RoundingRule
    let minutes: Int

    @Environment(\.locale) private var locale

    var body: some View {
        let example = HelpRoundingExample(rule: rule, minutes: minutes)
        let before = ServiceDurationFormatter.hoursString(from: example.loggedSeconds, locale: locale)
        let after = ServiceDurationFormatter.hoursString(from: example.submittedSeconds, locale: locale)
        let transferred = example.transferredSeconds.map {
            ServiceDurationFormatter.hoursString(from: $0, locale: locale)
        }

        ViewThatFits(in: .horizontal) {
            row(before: before, after: after, transferred: transferred)
            stacked(before: before, after: after, transferred: transferred)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel(for: example))
    }

    private func row(before: String, after: String, transferred: String?) -> some View {
        HStack(spacing: HugoLayout.Spacing.compact) {
            Text(before)
                .foregroundStyle(.secondary)
            Image(systemName: "arrow.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
            Text(after)
                .fontWeight(.semibold)
            if let transferred {
                transferNote(transferred)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .monospacedDigit()
        .padding(.vertical, HugoLayout.Spacing.compact)
        .padding(.horizontal, HugoLayout.Spacing.regular)
        .background(Color(.tertiarySystemFill), in: .capsule)
    }

    private func stacked(before: String, after: String, transferred: String?) -> some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.tight) {
            Text(before)
                .foregroundStyle(.secondary)
            HStack(spacing: HugoLayout.Spacing.compact) {
                Image(systemName: "arrow.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                Text(after)
                    .fontWeight(.semibold)
            }
            if let transferred {
                transferNote(transferred)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .monospacedDigit()
        .padding(.vertical, HugoLayout.Spacing.compact)
        .padding(.horizontal, HugoLayout.Spacing.regular)
        .background(
            Color(.tertiarySystemFill),
            in: .rect(cornerRadius: HugoLayout.CornerRadius.compactCard)
        )
    }

    private func transferNote(_ transferred: String) -> Text {
        Text(
            LocalizedStringResource(
                "help.example.rounding.transferNote",
                defaultValue: "+ \(transferred) next month",
                comment: "Note in the transfer example pill; the argument is a duration such as 30 min."
            )
        )
    }

    private func accessibilityLabel(for example: HelpRoundingExample) -> Text {
        let spokenBefore = ServiceDurationFormatter.accessibilityString(from: example.loggedSeconds, locale: locale)
        let spokenAfter = ServiceDurationFormatter.accessibilityString(from: example.submittedSeconds, locale: locale)
        if let transferredSeconds = example.transferredSeconds {
            let spokenTransferred = ServiceDurationFormatter.accessibilityString(
                from: transferredSeconds, locale: locale)
            return Text(
                LocalizedStringResource(
                    "help.example.rounding.transfer.a11y",
                    defaultValue:
                        "\(spokenBefore) becomes \(spokenAfter), and \(spokenTransferred) moves to next month",
                    comment:
                        "Spoken text of the transfer rounding example; arguments are durations such as 1 hour, 30 minutes."
                )
            )
        }
        return Text(
            LocalizedStringResource(
                "help.example.rounding.a11y",
                defaultValue: "\(spokenBefore) becomes \(spokenAfter)",
                comment: "Spoken text of a rounding example; arguments are durations such as 1 hour, 30 minutes."
            )
        )
    }
}

#Preview {
    ScrollView {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.regular) {
            HelpRoundingExampleView(rule: .up, minutes: 90)
            HelpRoundingExampleView(rule: .down, minutes: 90)
            HelpRoundingExampleView(rule: .transfer, minutes: 90)
            HelpRoundingExampleView(rule: .transfer, minutes: 60)
        }
        .padding()
    }
    .background(Color(.systemGroupedBackground))
}
