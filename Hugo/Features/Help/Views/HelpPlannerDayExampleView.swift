import SwiftUI

/// The Planner day card: the real `PlannerDayCell` with a 2 hour Field Service plan, above a
/// stepper for logged Field Service time that fills the plan's bar.
struct HelpPlannerDayExampleView: View {
    @State private var loggedMinutes = 60

    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @ScaledMetric(relativeTo: .body) private var cellWidth: CGFloat = 72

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
                cell(example)
                stepper(example)
            }
        }
    }

    /// The day on a small tile of its own, centered above the stepper. The tile has the card's
    /// color and a soft shadow, with the Planner day's corner radius.
    private func cell(_ example: HelpPlannerDayExample) -> some View {
        PlannerDayCell(day: example.day)
            .frame(width: cellWidth)
            .padding(.vertical, HugoLayout.Spacing.regular)
            .padding(.horizontal, HugoLayout.Spacing.compact)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: .rect(cornerRadius: HugoLayout.CornerRadius.calendarDay)
            )
            .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
            .motion(Motion.value, value: example)
            .frame(maxWidth: .infinity)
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
