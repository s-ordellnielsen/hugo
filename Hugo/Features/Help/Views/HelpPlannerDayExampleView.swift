import SwiftUI

/// The Planner day card: a stepper for logged Field Service time, and the real
/// `PlannerDayCell` with a text row for each bar beside it.
struct HelpPlannerDayExampleView: View {
    @State private var loggedMinutes = 60

    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var cellWidth: CGFloat = 56
    @ScaledMetric(relativeTo: .body) private var symbolWidth = HugoLayout.Size.labelReservedIconWidth

    private var example: HelpPlannerDayExample {
        HelpPlannerDayExample(
            day: CalendarDay(.now, calendar: calendar),
            fieldServiceName: String(
                localized: LocalizedStringResource("help.example.credit.fieldService", locale: locale)),
            creditName: "LDC",
            loggedFieldServiceMinutes: loggedMinutes)
    }

    var body: some View {
        let example = example
        let valueText = ServiceDurationFormatter.hoursString(
            from: TimeInterval(loggedMinutes) * 60, locale: locale)

        HelpCallout {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.roomy) {
                HelpExampleEyebrow(key: "help.example.credit.eyebrow")

                Stepper(value: $loggedMinutes, in: 0...180, step: 30) {
                    HStack {
                        Image(systemName: CategoryKindFact.systemImage(for: .main))
                            .foregroundStyle(.secondary)
                            .frame(width: symbolWidth)
                            .accessibilityHidden(true)
                        Text("help.example.planner.stepper")
                        Spacer(minLength: HugoLayout.Spacing.compact)
                        Text(valueText)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .contentTransition(.numericText())
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityValue(valueText)

                Group {
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: HugoLayout.Spacing.roomy) {
                            cell(example)
                            bars(example)
                        }
                    } else {
                        HStack(alignment: .top, spacing: HugoLayout.Spacing.spacious) {
                            cell(example)
                            bars(example)
                        }
                    }
                }
                .motion(Motion.value, value: example)
            }
        }
    }

    private func cell(_ example: HelpPlannerDayExample) -> some View {
        PlannerDayCell(day: example.day)
            .frame(width: cellWidth)
            .accessibilityHidden(true)
    }

    private func bars(_ example: HelpPlannerDayExample) -> some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.regular) {
            ForEach(example.day.bars) { bar in
                barRow(bar)
            }
        }
    }

    @ViewBuilder
    private func barRow(_ bar: PlannerBar) -> some View {
        let name = Text(verbatim: bar.categoryName)
            .fontWeight(.semibold)
        let value = barValue(bar)
            .foregroundStyle(.secondary)
            .contentTransition(.numericText())

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.compact) {
                name
                value
            }
            .accessibilityElement(children: .combine)
        } else {
            HStack(alignment: .firstTextBaseline) {
                name
                    .layoutPriority(1)
                Spacer(minLength: HugoLayout.Spacing.compact)
                value
                    .multilineTextAlignment(.trailing)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func barValue(_ bar: PlannerBar) -> Text {
        let logged = ServiceDurationFormatter.hoursString(from: bar.filledSeconds, locale: locale)
        switch bar.kind {
        case .plan:
            let planned = ServiceDurationFormatter.hoursString(from: bar.seconds, locale: locale)
            return Text(
                LocalizedStringResource(
                    "help.example.planner.planProgress",
                    defaultValue: "\(logged) of \(planned)",
                    comment:
                        "Logged time of a plan in the Planner day example; the arguments are durations such as 1 hour of 2 hours."
                ))
        case .unplanned:
            return Text(
                LocalizedStringResource(
                    "help.example.planner.notPlanned",
                    defaultValue: "\(logged), not planned",
                    comment:
                        "Logged time in a category with no plan in the Planner day example; the argument is a duration."
                ))
        }
    }
}

#Preview {
    ScrollView {
        HelpPlannerDayExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
}

#Preview("Dark") {
    ScrollView {
        HelpPlannerDayExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .preferredColorScheme(.dark)
}

#Preview("Accessibility text") {
    ScrollView {
        HelpPlannerDayExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .dynamicTypeSize(.accessibility3)
}
