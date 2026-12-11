import SwiftData
import SwiftUI

struct AddCategoryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @Query private var trackers: [Tracker]

    @ScaledMetric(relativeTo: .largeTitle) private var iconSize: CGFloat = HugoLayout.Size.categoryIcon
    @ScaledMetric(relativeTo: .largeTitle) private var tileSize: CGFloat = HugoLayout.Size.categoryIconTile

    @State private var name = ""
    @State private var type: TrackerType = .main
    @State private var isDefault = false
    @State private var iconName = "tag.fill"
    @State private var color: CategoryColor?
    @State private var colorIsCustom = false
    @State private var didSuggestColor = false
    @State private var iconPickerIsPresented = false
    @State private var errorMessage: String?

    init(initialKind: TrackerType = .main) {
        _type = State(initialValue: initialKind)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button {
                        iconPickerIsPresented = true
                    } label: {
                        VStack(spacing: HugoLayout.Spacing.compact) {
                            Image(systemName: iconName)
                                .font(.system(size: iconSize))
                                .foregroundStyle(CategoryColorStyle(color))
                                .frame(width: tileSize, height: tileSize)
                                .background(Color(.secondarySystemGroupedBackground))
                                .clipShape(.rect(cornerRadius: HugoLayout.CornerRadius.card))
                            Text("symbol.picker.select.label")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .listRowBackground(Color.clear)

                Section {
                    TextField("addTracker.field.name.placeholder", text: $name)
                }

                Section {
                    CategoryColorPicker(selection: $color, onCustomChange: { colorIsCustom = $0 })
                } header: {
                    Text("tracker.color.label")
                } footer: {
                    Text(
                        colorIsCustom
                            ? LocalizedStringKey("tracker.color.custom.footer")
                            : LocalizedStringKey("tracker.color.footer"))
                }

                Section {
                    CategoryKindPicker(kind: $type)
                        .categoryKindRow()
                } header: {
                    Text("tracker.type.label.long")
                }

                Section("tracker.options.label") {
                    Toggle("tracker.options.use-as-default", isOn: $isDefault)
                }
            }
            .editorialNavigationTitle("addTrackerSheet.title")
            .onAppear {
                guard !didSuggestColor else { return }
                didSuggestColor = true
                color = CategoryColorPreset.suggested(forNewCategoryAmong: trackers.map(\.categoryColor))
            }
            .sheet(isPresented: $iconPickerIsPresented) {
                SymbolPicker(set: .tracker, selectedSymbol: $iconName)
            }
            .toolbar {
                ToolbarItem {
                    HelpMenu(articles: HelpArticle.categories)
                }
                ToolbarSpacer(.fixed)
                ToolbarItem {
                    Button(role: .confirm, action: submit) {
                        Label("common.done", systemImage: "checkmark")
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .errorAlert(message: $errorMessage)
        }
    }

    private func submit() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let tracker = Tracker(
            name: trimmedName,
            type: type,
            iconName: iconName
        )
        tracker.setCategoryColor(color)
        context.insert(tracker)

        do {
            try context.save()
            if isDefault {
                DefaultCategoryService().setDefault(tracker)
            }
            dismiss()
        } catch {
            context.delete(tracker)
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    AddCategoryView()
        .modelContainer(.preview)
}
