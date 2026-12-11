import SwiftData
import SwiftUI

/// Onboarding page for the earlier months of the current service year. It is content only: the
/// state lives in `EarlierMonthsFormModel`, which `OnboardingView` owns so Continue can save it.
struct OnboardingEarlierMonthsPage: View {
    let model: EarlierMonthsFormModel
    /// Whether this page is the one on screen.
    let isCurrent: Bool

    @Environment(\.modelContext) private var modelContext
    @FocusState private var isEditing: Bool
    @State private var isAddingCategory = false
    @State private var errorMessage: String?

    var body: some View {
        OnboardingPageLayout(
            heroSymbol: OnboardingStep.earlierMonths.heroSymbol,
            isCurrent: isCurrent,
            title: "onboarding.earlierMonths.title",
            explanation: "onboarding.earlierMonths.explanation"
        ) {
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
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("common.done") {
                    isEditing = false
                }
            }
        }
        .task(id: isCurrent) {
            guard isCurrent, !model.hasLoaded else { return }
            load()
        }
        .errorAlert(message: $errorMessage)
        .sheet(isPresented: $isAddingCategory, onDismiss: load) {
            AddCategoryView(initialKind: .separate)
        }
    }

    private func load() {
        do {
            try model.load(using: EarlierMonthsService(context: modelContext))
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    OnboardingEarlierMonthsPage(model: EarlierMonthsFormModel(), isCurrent: true)
        .modelContainer(.preview)
}
