import SwiftUI

/// The month cards of the earlier months editor, the help footer and the add-category button.
/// The caller owns the scroll view and the keyboard focus.
struct EarlierMonthsEditor: View {
    let model: EarlierMonthsFormModel
    let isEditing: FocusState<Bool>.Binding
    var onAddCreditCategory: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.section) {
            ForEach(model.months, id: \.self) { month in
                EarlierMonthsMonthCard(
                    model: model, month: month, lock: model.lock(for: month), isEditing: isEditing)
            }

            Text("earlierMonths.footer.help")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button("earlierMonths.addCredit.button", systemImage: "plus") {
                onAddCreditCategory()
            }
            .buttonStyle(.glass)
        }
    }
}
