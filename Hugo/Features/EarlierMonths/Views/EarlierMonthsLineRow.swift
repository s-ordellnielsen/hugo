import SwiftUI

/// One line of a month: its icon and name, and a whole-hours field. Side by side when there is room,
/// stacked when the text is large or the row is narrow.
struct EarlierMonthsLineRow: View {
    let model: EarlierMonthsFormModel
    let month: YearMonth
    let line: EarlierMonthsLine
    let isEditing: FocusState<Bool>.Binding

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var fieldWidth: CGFloat = 96

    private var binding: Binding<Int?> {
        Binding(
            get: { model.hours(for: month, line: line) },
            set: { model.setHours($0, for: month, line: line) })
    }

    private var lineName: String {
        line.id.isEmpty ? String(localized: "monthlyReport.detail.largeTotal.main.label") : line.name
    }

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                stacked
            } else {
                ViewThatFits(in: .horizontal) {
                    inline
                    stacked
                }
            }
        }
        .frame(minHeight: HugoLayout.Size.minimumHitTarget)
    }

    private var inline: some View {
        HStack(spacing: HugoLayout.Spacing.regular) {
            title
            Spacer(minLength: HugoLayout.Spacing.regular)
            field
                .frame(width: fieldWidth)
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.tight) {
            title
            field
                .frame(maxWidth: .infinity)
        }
    }

    private var title: some View {
        HStack(spacing: HugoLayout.Spacing.compact) {
            Image(systemName: line.iconName)
                .accessibilityHidden(true)
            if line.id.isEmpty {
                Text("monthlyReport.detail.largeTotal.main.label")
            } else {
                Text(verbatim: line.name)
            }
        }
    }

    private var field: some View {
        TextField("earlierMonths.hours.placeholder", value: binding, format: .number)
            .keyboardType(.numberPad)
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
            .focused(isEditing)
            .accessibilityLabel(Text("earlierMonths.row.a11y.label.\(month.monthYearString()).\(lineName)"))
    }
}
