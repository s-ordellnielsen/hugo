import SwiftData
import SwiftUI

struct AddEntryView: View {
    @AppStorage(UserDefaultsKeys.defaultCategoryID) private var defaultCategoryID: String?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    private static let maxDuration: TimeInterval = 24 * 60 * 60

    @State private var isTypingDuration = false
    @State private var didSubmit = false

    @Query private var trackers: [Tracker]

    @State private var form: AddEntryFormModel

    init(
        seededDate: Date? = nil,
        seededDuration: TimeInterval? = nil,
        preferredTrackerID: UUID? = nil,
        seededStartMinute: Int? = nil
    ) {
        _form = State(
            initialValue: AddEntryFormModel(
                seededDate: seededDate, seededDuration: seededDuration,
                preferredTrackerID: preferredTrackerID, seededStartMinute: seededStartMinute))
    }

    var body: some View {
        @Bindable var form = form
        NavigationStack {
            Form {
                Section {
                    DatePicker("entry.date.label", selection: $form.date, in: ...Date.now, displayedComponents: .date)
                    Button {
                        form.isTimePickerPresented = true
                    } label: {
                        HStack {
                            Text("entry.time.label")
                            Spacer()
                            timeLabel
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section("entry.duration.label") {
                    DurationInput(
                        duration: $form.durationInSeconds,
                        isTyping: $isTypingDuration,
                        maxDuration: Self.maxDuration
                    )
                    // DurationInput pads itself inside its swipe area.
                    .listRowInsets(EdgeInsets())
                }
                Section("entry.category.label") {
                    // Pushed, not a second sheet, so choosing a category does
                    // not lay out two sheets at once. The link draws the chevron.
                    NavigationLink {
                        CategoryPickerList(selection: $form.selectedTracker)
                    } label: {
                        categoryLabel
                    }
                }
                if form.showsBibleStudies {
                    Section {
                        BibleStudiesRow(count: $form.bibleStudies)
                    }
                }
            }
            .reportsFormSheetHeight()
            .editorialNavigationTitle("entry.add.label")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("navigation.dismiss", systemImage: "xmark", role: .cancel) { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
                ToolbarItem {
                    Button("entry.add.label", systemImage: "plus", action: submit)
                        .keyboardShortcut(.defaultAction)
                        .buttonStyle(.glassProminent)
                        .tint(.hugoAccent)
                        .disabled(form.isSubmitDisabled)
                }
            }
            .sheet(isPresented: $form.isTimePickerPresented) {
                EntryTimePickerView(date: $form.time)
                    .presentationDetents([.height(HugoLayout.Size.addEntryCompactSheetHeight)])
            }
            .errorAlert(message: $form.validationMessage)
        }
        .formSheetHeightFitsContent(
            isTyping: isTypingDuration, estimatedHeight: HugoLayout.Size.formSheetEstimatedHeight
        )
        .sensoryFeedback(.success, trigger: didSubmit)
        .task { form.reconcileSelection(with: trackers, defaultCategoryID: defaultCategoryID) }
        .onChange(of: trackers) { _, newTrackers in
            form.reconcileSelection(with: newTrackers, defaultCategoryID: defaultCategoryID)
        }
    }

    private func submit() {
        guard let draft = form.draft() else { return }
        let entry = Entry(
            date: draft.date, duration: draft.duration, tracker: draft.tracker, bibleStudies: draft.bibleStudies)
        context.insert(entry)
        do {
            try context.save()
            didSubmit = true
            dismiss()
        } catch {
            context.delete(entry)
            form.validationMessage = error.localizedDescription
        }
    }

    /// The selected category in its color, or "no category" in the accent
    /// color, so the row reads as a button. With Increase Contrast on, the
    /// name stays in the normal text color and only the icon is tinted.
    @ViewBuilder
    private var categoryLabel: some View {
        let style = CategoryColorStyle(form.selectedTracker?.categoryColor)
        let nameStyle =
            colorSchemeContrast == .increased ? AnyShapeStyle(.primary) : AnyShapeStyle(style)
        if let tracker = form.selectedTracker {
            Label {
                Text(tracker.name).foregroundStyle(nameStyle)
            } icon: {
                Image(systemName: tracker.iconName).foregroundStyle(style)
            }
        } else {
            Label {
                Text("entry.add.tracker.none").foregroundStyle(nameStyle)
            } icon: {
                Image(systemName: "circle").foregroundStyle(style)
            }
        }
    }

    @ViewBuilder
    private var timeLabel: some View {
        if let time = form.time {
            Text(formatTime(time))
                .foregroundStyle(.secondary)
        } else {
            // No time chosen. Show the time that will be saved, with a symbol
            // that marks it as an estimate.
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .imageScale(.small)
                    .accessibilityLabel("entry.add.time.estimated")
                Text(formatTime(form.inferredTime))
            }
            .foregroundStyle(.tertiary)
        }
    }

    private func formatTime(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }
}

#Preview {
    AddEntryView().modelContainer(.preview)
}
