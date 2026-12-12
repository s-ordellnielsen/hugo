import SwiftData
import SwiftUI

/// Edit Entry. Laid out like Add Entry, and every change saves as it is made,
/// so Done only closes the sheet.
struct EntryDetailView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.calendar) private var calendar
    var entry: Entry

    @State private var isTypingDuration = false
    @State private var isTimePickerPresented = false
    @State private var deleteConfirmationShown: Bool = false
    @State private var deletionError: String?

    private var category: EntryCategory { entry.resolvedCategory() }

    var body: some View {
        @Bindable var entry = entry
        NavigationStack {
            Form {
                Section {
                    DatePicker(
                        "entry.date.label", selection: $entry.date, in: ...max(Date.now, entry.date),
                        displayedComponents: .date)
                    Button {
                        isTimePickerPresented = true
                    } label: {
                        HStack {
                            Text("entry.time.label")
                            Spacer()
                            Text(entry.date.formatted(date: .omitted, time: .shortened))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section("entry.duration.label") {
                    DurationInput(
                        duration: $entry.duration,
                        isTyping: $isTypingDuration,
                        maxDuration: max(24 * 60 * 60, entry.duration)
                    )
                    // DurationInput pads itself inside its swipe area.
                    .listRowInsets(EdgeInsets())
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
            }
            .reportsFormSheetHeight()
            .editorialNavigationTitle("entry.edit.title")
            .toolbar {
                // Leading, where Add Entry has its close button. A secondary
                // action would hide Delete in an overflow menu on iPhone.
                ToolbarItem(placement: .topBarLeading) {
                    Button("entry.delete.label", systemImage: "trash", role: .destructive) {
                        deleteConfirmationShown = true
                    }
                    .tint(.red)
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
                ToolbarItem(placement: .confirmationAction) {
                    Button("navigation.done", systemImage: "checkmark") { dismiss() }
                        .keyboardShortcut(.defaultAction)
                        .buttonStyle(.glassProminent)
                        .tint(.hugoAccent)
                }
            }
            .sheet(isPresented: $isTimePickerPresented) {
                EntryTimePickerView(date: timeBinding, isClearable: false)
                    .presentationDetents([.height(HugoLayout.Size.addEntryCompactSheetHeight)])
            }
            .errorAlert(message: $deletionError)
        }
        .formSheetHeightFitsContent(
            isTyping: isTypingDuration, estimatedHeight: HugoLayout.Size.formSheetEstimatedHeight)
    }

    /// The entry's time for the wheel. Picking a time keeps the entry's day.
    private var timeBinding: Binding<Date?> {
        Binding(
            get: { entry.date },
            set: { newValue in
                guard let newValue else { return }
                let time = calendar.dateComponents([.hour, .minute], from: newValue)
                entry.date =
                    calendar.date(
                        bySettingHour: time.hour ?? 0, minute: time.minute ?? 0, second: 0, of: entry.date)
                    ?? entry.date
            }
        )
    }

    /// The category in its color. With Increase Contrast on, the name stays
    /// in the normal text color and only the icon is tinted.
    private var categoryLabel: some View {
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
        .modelContainer(.preview)
}
