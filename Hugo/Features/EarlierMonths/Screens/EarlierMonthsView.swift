import SwiftData
import SwiftUI

/// The sheet for typing the whole hours of earlier months in one theocratic year. Opened from the
/// month detail page of a hand-entered month, and later from a year picker.
struct EarlierMonthsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var model: EarlierMonthsFormModel
    @State private var errorMessage: String?
    @State private var isAddingCategory = false
    @FocusState private var isEditing: Bool

    init(year: TheocraticYear) {
        _model = State(initialValue: EarlierMonthsFormModel(year: year))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                content
                    .padding(HugoLayout.Spacing.regular)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(.systemGroupedBackground))
            .editorialNavigationTitle("earlierMonths.title")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.dismiss", role: .cancel) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("earlierMonths.save.button") {
                        save()
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("common.done") {
                        isEditing = false
                    }
                }
            }
        }
        .task { load() }
        .errorAlert(message: $errorMessage)
        .sheet(isPresented: $isAddingCategory, onDismiss: load) {
            AddCategoryView(initialKind: .separate)
        }
    }

    @ViewBuilder
    private var content: some View {
        if model.hasLoaded && model.months.isEmpty {
            ContentUnavailableView(
                "earlierMonths.empty.title",
                systemImage: "calendar",
                description: Text("earlierMonths.empty.description"))
        } else {
            EarlierMonthsEditor(
                model: model,
                isEditing: $isEditing,
                onAddCreditCategory: { isAddingCategory = true })
        }
    }

    private func load() {
        do {
            try model.load(using: EarlierMonthsService(context: modelContext))
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func save() {
        do {
            try model.save(using: EarlierMonthsService(context: modelContext))
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    EarlierMonthsView(year: TheocraticYear.containing(.now))
        .modelContainer(.preview)
}
