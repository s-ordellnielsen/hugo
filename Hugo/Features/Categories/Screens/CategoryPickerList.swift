import SwiftData
import SwiftUI

/// The category list without its own navigation stack, so a form can push it.
/// Choosing a category pops it, or dismisses the sheet it is the root of.
struct CategoryPickerList: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var selection: Tracker?

    @Query private var trackers: [Tracker] = []

    @State private var showAddCategoryView: Bool = false

    var body: some View {
        List {
            ForEach(TrackerType.allCases, id: \.self) { type in
                let filtered = trackers.filter { $0.type == type }

                if !filtered.isEmpty {
                    Section(type.label) {
                        ForEach(filtered, id: \.id) { tracker in
                            Button {
                                selection = tracker
                                dismiss()
                            } label: {
                                HStack {
                                    Label {
                                        Text(tracker.name)
                                    } icon: {
                                        Image(systemName: tracker.iconName)
                                            .foregroundStyle(CategoryColorStyle(tracker.categoryColor))
                                    }
                                    Spacer()
                                    if selection?.id == tracker.id {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                            .foregroundStyle(.primary)
                            .accessibilityAddTraits(
                                selection?.id == tracker.id ? [.isButton, .isSelected] : .isButton)
                        }
                    }
                }
            }
        }
        .editorialNavigationTitle("trackerPicker.title")
        .toolbar {
            ToolbarItem {
                Button {
                    showAddCategoryView = true
                } label: {
                    Label("addTrackerSheet.title", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddCategoryView) {
            AddCategoryView()
        }
    }
}

#Preview {
    @Previewable @State var selection: Tracker? = nil

    NavigationStack {
        CategoryPickerList(selection: $selection)
    }
    .modelContainer(.preview)
}
