import Charts
import SwiftUI

/// Counted time per month across the theocratic year, one bar per month that
/// has started. Months to come stay empty so the year always spans the full
/// width. A dashed line marks the monthly goal when the status has one. The
/// month rows below the chart carry the same numbers, so VoiceOver skips it.
struct YearMonthChartView: View {
    let year: TheocraticYear
    let lines: [YearDetailMonthLine]
    /// Nil when the publisher status has no yearly goal.
    let monthlyGoalSeconds: TimeInterval?

    private var goalHours: Double? {
        monthlyGoalSeconds.map { $0 / 3_600 }
    }

    /// Room above the tallest bar or the goal line for the goal's label.
    private var yUpperBound: Double {
        let tallest = lines.map { $0.countedSeconds / 3_600 }.max() ?? 0
        return max(tallest, goalHours ?? 0, 1) * 1.25
    }

    var body: some View {
        let range = year.dateRange()
        Chart {
            ForEach(lines) { line in
                BarMark(
                    x: .value("Month", line.month.id.date(), unit: .month),
                    y: .value("Hours", line.countedSeconds / 3_600)
                )
                .foregroundStyle(.hugoAccent.gradient)
                .clipShape(.rect(cornerRadius: 4))
            }
            if let goalHours, let monthlyGoalSeconds {
                RuleMark(y: .value("Goal", goalHours))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .foregroundStyle(.secondary)
                    .annotation(position: .top, alignment: .leading, spacing: 2) {
                        Text(ServiceDurationFormatter.hoursString(from: monthlyGoalSeconds))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
            }
        }
        .chartXScale(domain: range.lowerBound...range.upperBound)
        .chartYScale(domain: 0...yUpperBound)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) { _ in
                AxisValueLabel(format: .dateTime.month(.narrow), centered: true)
            }
        }
        .frame(height: 150)
        .accessibilityHidden(true)
    }
}

#Preview {
    let report = ReportPreviewFixtures.yearReport
    let progress = PublisherStatus.status(for: "regular-pioneer").flatMap {
        YearlyGoalProgress.make(report: report, status: $0)
    }
    List {
        Section("By month") {
            YearMonthChartView(
                year: report.year,
                lines: YearDetailMonthLine.lines(report: report, progress: progress),
                monthlyGoalSeconds: progress?.monthlyGoalSeconds)
        }
    }
}
