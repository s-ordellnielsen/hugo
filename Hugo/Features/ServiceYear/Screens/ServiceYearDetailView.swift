import SwiftData
import SwiftUI

struct ServiceYearDetailView: View {
    let report: TheocraticYearReport
    /// Nil when the publisher status has no yearly goal.
    let progress: YearlyGoalProgress?
    /// The year's school credits, by month, for the month pages.
    var schoolCredits: [YearMonth: [SchoolCredit]] = [:]

    @State private var isShowingNeededInfo = false

    var body: some View {
        List {
            heroSection
            if let progress {
                goalSection(progress)
            }
            totalsSection
            categoriesSection
            monthsSection
        }
        .readableListWidth()
        .editorialNavigationTitle(report.year.displayName)
        .navigationSubtitle("year.detail.subtitle")
        .toolbar {
            ToolbarItem {
                HelpMenu(articles: HelpArticle.year)
            }
        }
    }

    /// What is left to reach the yearly goal. Hidden once the goal is met or the year is over.
    @ViewBuilder
    private func goalSection(_ progress: YearlyGoalProgress) -> some View {
        if let needed = progress.neededPerMonthSeconds {
            Section("year.detail.section.goal") {
                LabeledContent("year.detail.remaining") {
                    duration(progress.remainingSeconds)
                }
                LabeledContent {
                    duration(needed)
                } label: {
                    HStack(spacing: HugoLayout.Spacing.compact) {
                        Text("year.detail.neededPerMonth")
                        neededInfoButton
                    }
                }
            }
        }
    }

    /// An info button next to "Needed each month from now". Tapping it explains how the figure is worked out.
    private var neededInfoButton: some View {
        Button("year.detail.neededPerMonth.info.a11y", systemImage: "info.circle") {
            isShowingNeededInfo = true
        }
        .labelStyle(.iconOnly)
        .imageScale(.small)
        .buttonStyle(.borderless)
        .tint(.hugoAccent)
        .popover(isPresented: $isShowingNeededInfo) {
            Text("year.detail.neededPerMonth.info")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .padding()
                .frame(maxWidth: 320)
                .presentationCompactAdaptation(.popover)
        }
    }

    /// The counted time as a serif headline, like the year card, with the goal
    /// bar under it. Without a yearly goal it is the year total.
    private var heroSection: some View {
        let seconds = progress?.creditedSeconds ?? report.totalSeconds
        return Section {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.regular) {
                VStack(alignment: .leading, spacing: HugoLayout.Spacing.tight) {
                    Text(ServiceDurationFormatter.hoursString(from: seconds))
                        .font(.system(.largeTitle, design: .serif, weight: .bold))
                        .monospacedDigit()
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    heroLabel
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let progress, progress.hasGoalBar {
                    YearGoalBarView(progress: progress, showsPace: true, markerShowsAmount: true)
                }
            }
            .padding(.vertical, HugoLayout.Spacing.compact)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(progress?.spokenSummary ?? ServiceDurationFormatter.hoursString(from: seconds))
        }
    }

    /// What the headline number is: counted time against the yearly goal, or the year total.
    @ViewBuilder
    private var heroLabel: some View {
        if let progress {
            Text("year.detail.hero.counted.\(ServiceDurationFormatter.hoursString(from: progress.yearlyGoalSeconds))")
        } else {
            Text("year.header.total.label")
        }
    }

    private var totalsSection: some View {
        Section("year.detail.section.totals") {
            LabeledContent("monthlyReport.detail.largeTotal.main.label") {
                duration(report.mainDuration)
            }
            LabeledContent("monthlyReport.detail.largeTotal.separate.label") {
                duration(report.separateDuration)
            }
            if report.schoolCreditSeconds > 0 {
                LabeledContent("year.detail.schoolCredit") {
                    duration(report.schoolCreditSeconds)
                }
            }
            LabeledContent("monthlyReport.detail.largeTotal.total.label") {
                duration(report.totalSeconds)
            }
            LabeledContent("report.bible-studies") {
                Text(report.totalBibleStudies, format: .number)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var categoriesSection: some View {
        let categories = report.categoryTotals
        let total = categories.reduce(0) { $0 + $1.duration }
        if !categories.isEmpty {
            Section("year.detail.section.categories") {
                ForEach(categories) { category in
                    VStack(spacing: HugoLayout.Spacing.compact) {
                        LabeledContent {
                            duration(category.duration)
                        } label: {
                            Label(category.name, systemImage: category.iconName)
                        }
                        ProgressView(value: category.duration, total: max(total, 1))
                            .tint(.hugoAccent)
                    }
                    .padding(.vertical, HugoLayout.Spacing.tight)
                }
            }
        }
    }

    @ViewBuilder
    private var monthsSection: some View {
        let lines = YearDetailMonthLine.lines(report: report, progress: progress)
        if !lines.isEmpty {
            Section("year.detail.section.months") {
                if lines.contains(where: { $0.countedSeconds > 0 }) {
                    YearMonthChartView(
                        year: report.year, lines: lines, monthlyGoalSeconds: progress?.monthlyGoalSeconds)
                }
                ForEach(lines) { line in
                    NavigationLink {
                        MonthDetailView(month: line.month, schoolCredits: schoolCredits[line.id] ?? [])
                    } label: {
                        LabeledContent {
                            VStack(alignment: .trailing) {
                                duration(line.countedSeconds)
                                if line.showsTotal {
                                    Text(ServiceDurationFormatter.hoursString(from: line.totalSeconds))
                                        .font(.caption)
                                        .monospacedDigit()
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        } label: {
                            Text(line.month.displayName)
                        }
                    }
                }
            }
        }
    }

    private func duration(_ seconds: TimeInterval) -> some View {
        Text(ServiceDurationFormatter.hoursString(from: seconds))
            .monospacedDigit()
            .foregroundStyle(.secondary)
    }
}

#Preview {
    let report = ReportPreviewFixtures.yearReport
    let progress = PublisherStatus.status(for: "regular-pioneer").flatMap {
        YearlyGoalProgress.make(report: report, status: $0)
    }
    NavigationStack {
        ServiceYearDetailView(report: report, progress: progress)
    }
    .modelContainer(.preview)
}
