import SwiftData
import SwiftUI

struct TheocraticYearTotalsView: View {
    let report: TheocraticYearReport
    /// Nil when the publisher status has no yearly goal.
    let progress: YearlyGoalProgress?

    private var primarySeconds: TimeInterval {
        progress?.creditedSeconds ?? report.totalSeconds
    }

    var body: some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.regular) {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.tight) {
                HStack(alignment: .center) {
                    Text(ServiceDurationFormatter.hoursString(from: primarySeconds))
                        .font(.system(.largeTitle, design: .serif, weight: .bold))
                        .monospacedDigit()
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                        .contentTransition(.numericText())
                        .motion(Motion.value, value: primarySeconds)
                    Spacer(minLength: HugoLayout.Spacing.regular)
                    Image(systemName: "chevron.right")
                        .font(.footnote)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }

                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        label
                        Spacer(minLength: HugoLayout.Spacing.regular)
                        actualTotal
                    }
                    VStack(alignment: .leading, spacing: HugoLayout.Spacing.tight) {
                        label
                        actualTotal
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }

            if let progress, progress.hasGoalBar {
                YearGoalBarView(progress: progress, showsPace: true)
                    .padding(.top, HugoLayout.Spacing.compact)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, HugoLayout.Spacing.card)
        .padding(.vertical, HugoLayout.Spacing.roomy)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityHint("year.header.a11y.hint")
    }

    /// What the big number is: credited time with a yearly goal, the year total without one.
    private var label: some View {
        Text(progress == nil ? "year.header.total.label" : "year.header.counted.label")
    }

    /// The year total, shown only when it differs from the credited time.
    @ViewBuilder
    private var actualTotal: some View {
        if let progress, progress.showsYearTotal {
            Text(
                String(
                    localized: "year.header.actual",
                    defaultValue:
                        "Actual total \(ServiceDurationFormatter.hoursString(from: progress.yearTotalSeconds))",
                    comment:
                        "Real total of the year, shown when it differs from the counted time. The argument is a duration."
                )
            )
        }
    }

    private var accessibilityLabelText: String {
        progress?.spokenSummary ?? ServiceDurationFormatter.hoursString(from: primarySeconds)
    }
}

#Preview("Yearly goal") {
    let report = ReportPreviewFixtures.yearReport
    let progress = PublisherStatus.status(for: "regular-pioneer").flatMap {
        YearlyGoalProgress.make(report: report, status: $0)
    }
    TheocraticYearTotalsView(report: report, progress: progress)
        .padding()
        .modelContainer(.preview)
}

#Preview("No yearly goal") {
    TheocraticYearTotalsView(report: ReportPreviewFixtures.yearReport, progress: nil)
        .padding()
        .modelContainer(.preview)
}

#Preview("Yearly goal, dark, largest text") {
    let report = ReportPreviewFixtures.yearReport
    let progress = PublisherStatus.status(for: "regular-pioneer").flatMap {
        YearlyGoalProgress.make(report: report, status: $0)
    }
    TheocraticYearTotalsView(report: report, progress: progress)
        .padding()
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
        .modelContainer(.preview)
}

#Preview("Yearly goal, Danish") {
    let report = ReportPreviewFixtures.yearReport
    let progress = PublisherStatus.status(for: "regular-pioneer").flatMap {
        YearlyGoalProgress.make(report: report, status: $0)
    }
    TheocraticYearTotalsView(report: report, progress: progress)
        .padding()
        .environment(\.locale, Locale(identifier: "da_DK"))
        .modelContainer(.preview)
}
