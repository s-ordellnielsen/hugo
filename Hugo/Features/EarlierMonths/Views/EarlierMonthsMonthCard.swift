import SwiftUI

/// One month of the earlier months editor: its name, why it is locked if it is, and one row per line.
/// A locked month keeps its rows, dimmed and disabled, so the card still shows what the month holds.
struct EarlierMonthsMonthCard: View {
    let model: EarlierMonthsFormModel
    let month: YearMonth
    let lock: EarlierMonthLock?
    let isEditing: FocusState<Bool>.Binding

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.regular) {
            Text(month.monthYearString(locale: locale))
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            if let lock {
                Label {
                    Text(lock.explanation)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: HugoLayout.Spacing.compact) {
                ForEach(model.lines) { line in
                    EarlierMonthsLineRow(
                        model: model, month: month, line: line, isEditing: isEditing)
                }
            }
            .disabled(lock != nil)
            .foregroundStyle(lock == nil ? .primary : .secondary)
        }
        .padding(HugoLayout.Spacing.regular)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            lock == nil ? Color(.secondarySystemGroupedBackground) : Color(.tertiarySystemFill),
            in: .rect(cornerRadius: HugoLayout.CornerRadius.card))
    }
}
