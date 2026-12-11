import SwiftUI

/// The Planner day card: the real `PlannerDayCell` with a 2 hour Field Service plan, and a
/// stepper for logged Field Service time that fills the plan's bar.
struct HelpPlannerDayExampleView: View {
    @State private var loggedMinutes = 60

    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var cellWidth: CGFloat = 56

    private var example: HelpPlannerDayExample {
        HelpPlannerDayExample(
            day: CalendarDay(.now, calendar: calendar),
            fieldServiceName: String(
                localized: LocalizedStringResource("help.example.credit.fieldService", locale: locale)),
            loggedFieldServiceMinutes: loggedMinutes)
    }

    var body: some View {
        let example = example

        HelpCallout {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.roomy) {
                HelpExampleEyebrow(key: "help.example.credit.eyebrow")

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: HugoLayout.Spacing.roomy) {
                        cell(example)
                        stepper(example)
                    }
                } else {
                    HStack(spacing: HugoLayout.Spacing.spacious) {
                        cell(example)
                        stepper(example)
                    }
                }
            }
        }
    }

    private func cell(_ example: HelpPlannerDayExample) -> some View {
        PlannerDayCell(day: example.day)
            .frame(width: cellWidth)
            .motion(Motion.value, value: example)
            .accessibilityHidden(true)
    }

    private func stepper(_ example: HelpPlannerDayExample) -> some View {
        let progress = progressText(example)
        return Stepper(value: $loggedMinutes, in: 0...120, step: 30) {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.compact) {
                Text("help.example.planner.stepper")
                Text(progress)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
                    .accessibilityHidden(true)
            }
        }
        .accessibilityValue(progress)
    }

    private func progressText(_ example: HelpPlannerDayExample) -> String {
        let logged = ServiceDurationFormatter.hoursString(from: example.loggedFieldServiceSeconds, locale: locale)
        let planned = ServiceDurationFormatter.hoursString(from: HelpPlannerDayExample.plannedSeconds, locale: locale)
        return String(
            localized: LocalizedStringResource(
                "help.example.planner.planProgress",
                defaultValue: "\(logged) of \(planned)",
                locale: locale,
                comment: "Logged time of the plan in the Planner day example, such as 1 hour of 2 hours."
            ))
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
