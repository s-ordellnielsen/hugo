import SwiftData
import SwiftUI

struct AddEntryView: View {
    @AppStorage(UserDefaultsKeys.defaultCategoryID) private var defaultCategoryID: String?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The sheet height before the form's content is measured.
    private static let estimatedSheetHeight: CGFloat = 640
    private static let maxDuration: TimeInterval = 24 * 60 * 60

    /// The height of the form's content, measured so the sheet fits it.
    @State private var contentHeight: CGFloat?
    @State private var isTypingDuration = false
    /// True from the start of typing until the keyboard has hidden.
    @State private var isHeightFrozen = false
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
                        bibleStudiesRow
                    }
                }
            }
            .onScrollGeometryChange(for: CGFloat.self) {
                $0.contentSize.height + $0.contentInsets.top + $0.contentInsets.bottom
            } action: { _, height in
                // The bottom inset grows by the keyboard height, so the sheet
                // keeps its height from before typing until the keyboard is gone.
                if !isHeightFrozen { contentHeight = height }
            }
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
        .presentationDetents(sheetDetents)
        .sensoryFeedback(.success, trigger: didSubmit)
        .onChange(of: isTypingDuration) { _, isTyping in
            if isTyping { isHeightFrozen = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
            isHeightFrozen = false
        }
        .task { form.reconcileSelection(with: trackers, defaultCategoryID: defaultCategoryID) }
        .onChange(of: trackers) { _, newTrackers in
            form.reconcileSelection(with: newTrackers, defaultCategoryID: defaultCategoryID)
        }
    }

    /// A sheet as tall as the form, so it is reachable with one hand. At
    /// accessibility text sizes the form needs the full height. Popovers on
    /// iPad ignore detents.
    private var sheetDetents: Set<PresentationDetent> {
        if dynamicTypeSize.isAccessibilitySize { return [.large] }
        return [.height(contentHeight ?? Self.estimatedSheetHeight)]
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

    /// A plain button while there are no Bible studies, since one is by far
    /// the most common count. Once there is one, a stepper adds more or
    /// takes the last one away.
    @ViewBuilder
    private var bibleStudiesRow: some View {
        // One row, so the two states can transition into each other.
        ZStack {
            if form.bibleStudies == 0 {
                Button {
                    changeBibleStudies(form.incrementBibleStudies, swapsRow: true)
                } label: {
                    Label {
                        Text("entry.biblestudies.add.label").foregroundStyle(.primary)
                    } icon: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(.primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .transition(.blurReplace)
            } else {
                Stepper(
                    onIncrement: { changeBibleStudies(form.incrementBibleStudies) },
                    onDecrement: { changeBibleStudies(form.decrementBibleStudies, swapsRow: form.bibleStudies == 1) }
                ) {
                    HStack {
                        Label {
                            Text("entry.biblestudies.label")
                        } icon: {
                            Image(systemName: "book.fill").foregroundStyle(.primary)
                        }
                        Spacer()
                        Text(form.bibleStudies, format: .number)
                            .foregroundStyle(.secondary)
                            .contentTransition(.numericText(value: Double(form.bibleStudies)))
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("entry.biblestudies.label")
                .accessibilityValue(Text(form.bibleStudies, format: .number))
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: changeBibleStudies(form.incrementBibleStudies)
                    case .decrement: changeBibleStudies(form.decrementBibleStudies, swapsRow: form.bibleStudies == 1)
                    @unknown default: break
                    }
                }
                .transition(.blurReplace)
            }
        }
        .sensoryFeedback(trigger: form.bibleStudies) { old, new in
            new > old ? .increase : .decrease
        }
    }

    /// Animates the change. The button and the stepper are separate rows, so
    /// the swap between them animates only when the change itself does.
    /// `swapsRow` is true when the change swaps the button and the stepper.
    /// That swap uses the quick animation, so the blur clears at once.
    private func changeBibleStudies(_ change: () -> Void, swapsRow: Bool = false) {
        let animation = swapsRow ? Motion.feedback : Motion.value
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : animation, change)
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
