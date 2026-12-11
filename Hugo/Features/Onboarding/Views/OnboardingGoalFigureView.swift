import SwiftUI

/// The hours the chosen publisher status asks for, shown large. A yearly goal
/// shows the monthly figure large and the yearly figure below it.
struct OnboardingGoalFigureView: View {
    let figure: OnboardingGoalFigure

    var body: some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.tight) {
            if let monthly = figure.monthlyHours {
                Text(
                    LocalizedStringResource(
                        "publisher.status.goal.description.monthly", defaultValue: "\(monthly) hours per month",
                        comment: "A publisher status goal expressed as a number of hours per month.")
                )
                .font(.system(.largeTitle, design: .serif, weight: .bold))
                .monospacedDigit()
                .contentTransition(.numericText())
                .motion(Motion.value, value: monthly)
                .minimumScaleFactor(0.7)
                .lineLimit(2)

                if let yearly = figure.yearlyHours {
                    Text(
                        LocalizedStringResource(
                            "publisher.status.goal.description.yearly", defaultValue: "\(yearly) hours per year",
                            comment: "A publisher status goal expressed as a number of hours per year.")
                    )
                    .font(.title3)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
                    .motion(Motion.value, value: yearly)
                    .minimumScaleFactor(0.7)
                    .lineLimit(2)
                }
            } else {
                Text("publisher.status.goal.description.none")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    OnboardingGoalFigureView(figure: OnboardingGoalFigure(status: PublisherStatus.status(for: "regular-pioneer")))
        .padding()
}
