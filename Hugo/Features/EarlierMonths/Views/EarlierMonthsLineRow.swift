import SwiftUI

/// One line of a month in the earlier months form: its icon and name, and a whole-hours field.
/// A locked month shows a dash instead of the field; the reason is in the section footer.
struct EarlierMonthsLineRow: View {
    let model: EarlierMonthsFormModel
    let month: YearMonth
    let line: EarlierMonthsLine
    let isLocked: Bool
    let isEditing: FocusState<Bool>.Binding

    @ScaledMetric(relativeTo: .body) private var fieldWidth: CGFloat = 72

    private var binding: Binding<Int?> {
        Binding(
            get: { model.hours(for: month, line: line) },
            set: { model.setHours($0, for: month, line: line) })
    }

    private var lineName: String {
        line.id.isEmpty ? String(localized: "monthlyReport.detail.largeTotal.main.label") : line.name
    }

    var body: some View {
        LabeledContent {
            if isLocked {
                Text(verbatim: "—")
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: HugoLayout.Spacing.tight) {
                    TextField("earlierMonths.hours.placeholder", value: binding, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .frame(maxWidth: fieldWidth)
                        .focused(isEditing)
                        .accessibilityLabel(Text("earlierMonths.row.a11y.label.\(month.monthYearString()).\(lineName)"))
                    Text("earlierMonths.hours.unit")
                        .foregroundStyle(.secondary)
                }
            }
        } label: {
            Label {
                if line.id.isEmpty {
                    Text("monthlyReport.detail.largeTotal.main.label")
                } else {
                    Text(verbatim: line.name)
                }
            } icon: {
                Image(systemName: line.iconName)
            }
        }
        .disabled(isLocked)
        .foregroundStyle(isLocked ? .secondary : .primary)
        .accessibilityValue(isLocked ? Text("earlierMonths.locked.a11y") : Text(verbatim: ""))
    }
}
