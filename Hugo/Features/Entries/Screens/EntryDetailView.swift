import SwiftData
import SwiftUI

struct EntryDetailView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    var entry: Entry

    @State private var deleteConfirmationShown: Bool = false
    @State private var deletionError: String?

    private var category: EntryCategory { entry.resolvedCategory() }

    var body: some View {
        @Bindable var entry = entry
        NavigationStack {
            Form {
                Section {
                    DurationInput(
                        duration: $entry.duration,
                        maxDuration: max(24 * 60 * 60, entry.duration)
                    )
                    // DurationInput pads itself inside its swipe area.
                    .listRowInsets(EdgeInsets())
                } header: {
                    titleHeader
                }

                Section {
                    DatePicker(
                        selection: $entry.date, in: ...max(Date.now, entry.date),
                        displayedComponents: .date
                    ) {
                        Label("entry.date.label", systemImage: "calendar")
                    }
                    DatePicker(
                        selection: $entry.date, displayedComponents: .hourAndMinute
                    ) {
                        Label("entry.time.label", systemImage: "clock")
                    }
                }

                Section("entry.category.label") {
                    // Pushed, not a second sheet, so choosing a category does
                    // not lay out two sheets at once. The link draws the chevron.
                    NavigationLink {
                        CategoryPickerList(
                            selection: Binding(
                                get: { entry.tracker },
                                set: { newValue in
                                    entry.tracker = newValue
                                    entry.refreshStoredTracker()
                                }
                            )
                        )
                    } label: {
                        categoryLabel
                    }
                }

                if BibleStudiesRule.showsControl(
                    categoryAllows: category.allowsBibleStudies, count: entry.bibleStudies)
                {
                    Section {
                        BibleStudiesRow(count: $entry.bibleStudies)
                    }
                }

                // A visible row, as in Contacts and Calendar. A toolbar
                // secondary action would hide it in an overflow menu on iPhone.
                Section {
                    Button("entry.delete.label", systemImage: "trash", role: .destructive) {
                        deleteConfirmationShown = true
                    }
                    .frame(maxWidth: .infinity)
                    .confirmationDialog(
                        "entry.delete.confirmation.label",
                        isPresented: $deleteConfirmationShown,
                        titleVisibility: .visible
                    ) {
                        Button("entry.delete.confirmation.action", role: .destructive) {
                            do {
                                try context.performIsolatedChange { context.delete(entry) }
                                dismiss()
                            } catch {
                                deletionError = error.localizedDescription
                            }
                        }
                    } message: {
                        Text("entry.delete.confirmation.message")
                    }
                }
            }
            .contentMargins(.top, 0, for: .scrollContent)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("navigation.done", systemImage: "checkmark") { dismiss() }
                        .keyboardShortcut(.defaultAction)
                }
            }
            .errorAlert(message: $deletionError)
        }
    }

    private var titleHeader: some View {
        VStack(alignment: .leading, spacing: HugoLayout.Spacing.compact) {
            Label {
                Text(category.name)
                    .font(.system(.title2, design: .serif, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: category.iconName)
                    .font(.system(.title2, weight: .semibold))
            }
            .labelStyle(.titleAndIcon)
            .foregroundStyle(Color.primary)
            .accessibilityAddTraits(.isHeader)
            Text("entry.duration.label")
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
        }
        .textCase(nil)
        .padding(.bottom, HugoLayout.Spacing.compact)
    }

    /// The category in its color. With Increase Contrast on, the name stays
    /// in the normal text color and only the icon is tinted.
    private var categoryLabel: some View {
        let category = entry.resolvedCategory()
        let style = CategoryColorStyle(category.color)
        let nameStyle =
            colorSchemeContrast == .increased ? AnyShapeStyle(.primary) : AnyShapeStyle(style)
        return Label {
            Text(category.name).foregroundStyle(nameStyle)
        } icon: {
            Image(systemName: category.iconName).foregroundStyle(style)
        }
    }
}

#Preview {
    let entry = Entry(date: Date(), duration: 3600, tracker: nil)

    EntryDetailView(entry: entry)
}
