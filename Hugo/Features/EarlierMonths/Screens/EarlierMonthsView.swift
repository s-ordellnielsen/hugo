import SwiftData
import SwiftUI

/// The sheet for typing the whole hours of earlier months in one theocratic year. A native form,
/// one section per month. Opened from the publisher status page and from a hand-entered month.
struct EarlierMonthsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    @State private var model: EarlierMonthsFormModel
    @State private var errorMessage: String?
    @State private var isAddingCategory = false
    @FocusState private var isEditing: Bool

    init(year: TheocraticYear) {
        _model = State(initialValue: EarlierMonthsFormModel(year: year))
    }

    var body: some View {
        NavigationStack {
            content
                .editorialNavigationTitle("earlierMonths.title")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("common.dismiss", systemImage: "xmark", role: .cancel) { dismiss() }
                            .keyboardShortcut(.cancelAction)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("earlierMonths.save.button", systemImage: "checkmark", action: save)
                            .keyboardShortcut(.defaultAction)
                            .buttonStyle(.glassProminent)
                            .tint(.hugoAccent)
                    }
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("common.done", systemImage: "keyboard.chevron.compact.down") {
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
            Form {
                ForEach(model.months, id: \.self) { month in
                    let lock = model.lock(for: month)
                    Section {
                        ForEach(model.lines) { line in
                            EarlierMonthsLineRow(
                                model: model, month: month, line: line,
                                isLocked: lock != nil, isEditing: $isEditing)
                        }
                    } header: {
                        Text(month.monthYearString(locale: locale))
                    } footer: {
                        if let lock {
                            Label {
                                Text(lock.explanation)
                            } icon: {
                                Image(systemName: "lock.fill")
                            }
                        }
                    }
                }
                Section {
                    Button("earlierMonths.addCredit.button", systemImage: "plus") {
                        isAddingCategory = true
                    }
                } footer: {
                    Text("earlierMonths.footer.help")
                }
            }
            .scrollDismissesKeyboard(.interactively)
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
