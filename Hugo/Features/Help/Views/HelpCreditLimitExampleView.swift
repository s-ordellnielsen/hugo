import SwiftUI

/// The "Try it" card for the Field Service and Credit article. Two steppers
/// change the hours, and the bar and rows show what counts toward the goal.
struct HelpCreditLimitExampleView: View {
    @State private var fieldServiceHours = 45
    @State private var creditHours = 15

    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .body) private var symbolWidth = HugoLayout.Size.labelReservedIconWidth

    var body: some View {
        if let rule = HelpCreditLimitExample.regularPioneerRule {
            content(
                HelpCreditLimitExample(
                    rule: rule,
                    fieldServiceHours: fieldServiceHours,
                    creditHours: creditHours
                )
            )
        }
    }

    private func content(_ example: HelpCreditLimitExample) -> some View {
        HelpCallout {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.regular) {
                Text("help.example.credit.eyebrow")
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
                    .tracking(HugoLayout.Typography.eyebrowTracking)
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)

                HelpHoursStepperRow(
                    symbol: CategoryKindFact.systemImage(for: .main),
                    name: Text("help.example.credit.fieldService"),
                    hours: $fieldServiceHours,
                    symbolWidth: symbolWidth
                )
                HelpHoursStepperRow(
                    symbol: CategoryKindFact.systemImage(for: .separate),
                    name: Text(verbatim: "LDC"),
                    hours: $creditHours,
                    symbolWidth: symbolWidth
                )

                MarkedProgressBar(
                    filled: example.countedFraction,
                    extended: example.sentFraction,
                    marker: example.limitFraction,
                    trackColor: .hugoLightTrack
                ) {
                    Text(
                        LocalizedStringResource(
                            "help.example.credit.limit",
                            defaultValue: "Limit: \(hoursText(example.limitSeconds))",
                            comment: "Label at the marker on the example bar; the argument is hours such as 55 hours."
                        )
                    )
                    .font(.caption)
                }

                VStack(spacing: HugoLayout.Spacing.compact) {
                    resultRow(
                        label: Text("year.header.counted.label"),
                        value: hoursText(example.countedSeconds),
                        emphasized: true
                    )
                    Divider()
                    resultRow(
                        label: Text("help.example.credit.onlyReported"),
                        value: hoursText(example.onlyReportedSeconds),
                        emphasized: false
                    )
                    Divider()
                    resultRow(
                        label: Text("help.example.credit.sent"),
                        value: hoursText(example.sentSeconds),
                        emphasized: false
                    )
                }
                .motion(Motion.value, value: example)
            }
        }
    }

    private func hoursText(_ seconds: TimeInterval) -> String {
        ServiceDurationFormatter.hoursString(from: seconds, locale: locale)
    }

    private func resultRow(label: Text, value: String, emphasized: Bool) -> some View {
        HStack {
            label
                .fontWeight(emphasized ? .semibold : .regular)
            Spacer()
            Text(value)
                .monospacedDigit()
                .foregroundStyle(emphasized ? .primary : .secondary)
                .fontWeight(emphasized ? .semibold : .regular)
                .contentTransition(.numericText())
        }
        .accessibilityElement(children: .combine)
    }
}

/// One stepper row for the example card: a fixed-width symbol column, the
/// name, and the hours in 1-hour steps.
private struct HelpHoursStepperRow: View {
    let symbol: String
    let name: Text
    @Binding var hours: Int
    let symbolWidth: CGFloat

    @Environment(\.locale) private var locale

    var body: some View {
        let valueText = ServiceDurationFormatter.hoursString(
            from: TimeInterval(hours) * 3_600,
            locale: locale
        )
        Stepper(value: $hours, in: 0...100, step: 1) {
            HStack(spacing: HugoLayout.Spacing.regular) {
                Image(systemName: symbol)
                    .foregroundStyle(.secondary)
                    .frame(width: symbolWidth)
                    .accessibilityHidden(true)
                name
                Spacer(minLength: HugoLayout.Spacing.compact)
                Text(valueText)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
                    .accessibilityHidden(true)
            }
        }
        .accessibilityValue(valueText)
    }
}

#Preview {
    ScrollView {
        HelpCreditLimitExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
}

#Preview("Dark") {
    ScrollView {
        HelpCreditLimitExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .preferredColorScheme(.dark)
}

#Preview("Large text") {
    ScrollView {
        HelpCreditLimitExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .dynamicTypeSize(.accessibility3)
}
