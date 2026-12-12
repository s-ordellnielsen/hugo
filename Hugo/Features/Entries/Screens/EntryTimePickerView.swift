import SwiftUI

/// A wheel for an entry's time. Add Entry can clear the time to go back to
/// the estimated one. Edit Entry always has a time, so it passes
/// `isClearable: false`.
struct EntryTimePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var date: Date?
    let isClearable: Bool
    @State private var selectedDate: Date

    init(date: Binding<Date?>, isClearable: Bool = true) {
        _date = date
        self.isClearable = isClearable
        _selectedDate = State(initialValue: date.wrappedValue ?? .now)
    }

    var body: some View {
        NavigationStack {
            DatePicker("entry.add.time.select.label", selection: $selectedDate, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .editorialNavigationTitle("entry.add.time.select.label")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem {
                        Button("navigation.done", systemImage: "checkmark") {
                            date = selectedDate
                            dismiss()
                        }
                    }
                    if isClearable, date != nil {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("navigation.clear", systemImage: "trash") {
                                date = nil
                                dismiss()
                            }
                        }
                    }
                }
        }
    }
}
