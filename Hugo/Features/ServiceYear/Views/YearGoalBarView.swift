import SwiftUI

/// The yearly goal bar with its "Target today" marker and the goal at the end
/// of the scale below it. Draws nothing when `progress.hasGoalBar` is false.
/// The bar hides its drawing from VoiceOver, so the caller adds an
/// accessibility label such as `progress.spokenSummary`.
struct YearGoalBarView: View {
    let progress: YearlyGoalProgress
    /// Adds the pace sentence between the bar and the scale caption.
    var showsPace = false
    /// Adds the target-today amount to the marker label.
    var markerShowsAmount = false

    var body: some View {
        if let fillFraction = progress.fillFraction,
            let scaleEndSeconds = progress.scaleEndSeconds, let scaleEndMonth = progress.scaleEndMonth
        {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.compact) {
                MarkedProgressBar(
                    filled: fillFraction,
                    marker: progress.markerFraction,
                    trackColor: .hugoLightTrack
                ) {
                    markerLabel
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if showsPace, let paceSentence = progress.paceSentence {
                    Text(paceSentence)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                Text(
                    "year.goalBar.scaleEnd.\(ServiceDurationFormatter.hoursString(from: scaleEndSeconds)).\(scaleEndMonth.monthName())"
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

extension YearGoalBarView {
    @ViewBuilder
    fileprivate var markerLabel: some View {
        if markerShowsAmount, let expected = progress.expectedSeconds, progress.markerFraction != nil {
            Text("year.goalBar.marker.\(ServiceDurationFormatter.hoursString(from: expected))")
        } else {
            Text("year.goalBar.marker")
        }
    }
}

#Preview {
    let report = ReportPreviewFixtures.yearReport
    let progress = PublisherStatus.status(for: "regular-pioneer").flatMap {
        YearlyGoalProgress.make(report: report, status: $0)
    }
    if let progress {
        YearGoalBarView(progress: progress, showsPace: true)
            .padding()
    }
}
