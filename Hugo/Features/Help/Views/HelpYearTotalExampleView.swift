import SwiftUI

/// The year total card: September and October under a chosen rounding rule, and the total.
struct HelpYearTotalExampleView: View {
    @State private var rule: RoundingRule = .defaultValue

    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var example: HelpYearTotalExample {
        HelpYearTotalExample(rule: rule, year: TheocraticYear.containing(.now, calendar: calendar))
    }

    var body: some View {
        let example = example

        HelpCallout {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.roomy) {
                HelpExampleEyebrow(key: "help.example.credit.eyebrow")

                Picker(selection: $rule) {
                    ForEach(RoundingRule.allCases) { option in
                        Text(option.localizedName).tag(option)
                    }
                } label: {
                    Text("help.example.year.rule")
                }
                .pickerStyle(.menu)

                VStack(spacing: HugoLayout.Spacing.regular) {
                    monthRow(
                        title: septemberName(example),
                        caption: Text(
                            LocalizedStringResource(
                                "help.example.year.submitted",
                                defaultValue: "Logged \(hours(HelpYearTotalExample.septemberLoggedSeconds)), submitted",
                                comment:
                                    "Second line of the submitted month in the year total example; the argument is a duration."
                            )),
                        value: hours(example.septemberReportedSeconds),
                        footnote: nil,
                        emphasized: false)

                    Divider()

                    monthRow(
                        title: octoberName(example),
                        caption: Text(
                            LocalizedStringResource(
                                "help.example.year.notSubmitted",
                                defaultValue:
                                    "Logged \(hours(HelpYearTotalExample.octoberLoggedSeconds)), not submitted",
                                comment:
                                    "Second line of the month that is not submitted in the year total example; the argument is a duration."
                            )),
                        value: hours(example.octoberCountedSeconds),
                        footnote: carriedInFootnote(example),
                        emphasized: false)

                    Divider()

                    monthRow(
                        title: Text("help.example.year.total"),
                        caption: nil,
                        value: hours(example.yearTotalSeconds),
                        footnote: nil,
                        emphasized: true)
                }
                .motion(Motion.value, value: example)
            }
        }
    }

    private func hours(_ seconds: TimeInterval) -> String {
        ServiceDurationFormatter.hoursString(from: seconds, locale: locale)
    }

    private func septemberName(_ example: HelpYearTotalExample) -> Text {
        Text(verbatim: monthName(example.september))
    }

    private func octoberName(_ example: HelpYearTotalExample) -> Text {
        Text(verbatim: monthName(example.october))
    }

    private func monthName(_ month: YearMonth) -> String {
        month.monthName(locale: locale, calendar: calendar).capitalized(with: locale)
    }

    /// The carried-in line under October, when Transfer moved time from September.
    private func carriedInFootnote(_ example: HelpYearTotalExample) -> Text? {
        guard example.octoberCarriedInSeconds > 0 else { return nil }
        let duration = ServiceDurationFormatter.accessibilityString(
            from: example.octoberCarriedInSeconds, locale: locale)
        let sourceMonth = monthName(example.september)
        return Text("report.line.carried-in.\(duration).\(sourceMonth)")
    }

    @ViewBuilder
    private func monthRow(
        title: Text,
        caption: Text?,
        value: String,
        footnote: Text?,
        emphasized: Bool
    ) -> some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: HugoLayout.Spacing.compact))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))

        layout {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.compact) {
                title
                    .fontWeight(emphasized ? .semibold : .regular)
                if let caption {
                    caption
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let footnote {
                    HStack(spacing: HugoLayout.Spacing.compact) {
                        Image(systemName: "arrow.down.right")
                            .accessibilityHidden(true)
                        footnote
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(value)
                .monospacedDigit()
                .fontWeight(emphasized ? .semibold : .regular)
                .foregroundStyle(emphasized ? .primary : .secondary)
                .contentTransition(.numericText())
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ScrollView {
        HelpYearTotalExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
}

#Preview("Dark") {
    ScrollView {
        HelpYearTotalExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .preferredColorScheme(.dark)
}

#Preview("Accessibility text") {
    ScrollView {
        HelpYearTotalExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .dynamicTypeSize(.accessibility3)
}
