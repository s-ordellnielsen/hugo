import SwiftData
import SwiftUI

/// The category list in its own sheet, with a cancel button.
struct CategoryPicker: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var selection: Tracker?

    var body: some View {
        NavigationStack {
            CategoryPickerList(selection: $selection)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(role: .cancel) {
                            dismiss()
                        }
                        .keyboardShortcut(.cancelAction)
                    }
                }
        }
    }
}

#Preview {
    @Previewable @State var selection: Tracker? = nil

    CategoryPicker(selection: $selection)
        .modelContainer(.preview)
}
