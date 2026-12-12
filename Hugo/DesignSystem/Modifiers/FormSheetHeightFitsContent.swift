import SwiftUI

/// Opens a sheet as tall as its `Form`, so the sheet is reachable with one
/// hand. Two parts: `reportsFormSheetHeight()` goes on the `Form` and
/// measures it, and `formSheetHeightFitsContent` goes on the sheet's
/// `NavigationStack` and sizes the sheet. Pushed pages then keep the form's
/// height instead of measuring their own lists.
///
/// Pass `isTyping` while a field in the form has the keyboard up: the bottom
/// inset grows by the keyboard height, so the sheet keeps its height from
/// before typing until the keyboard is gone. At accessibility text sizes the
/// sheet opens at full height. Popovers on iPad ignore detents.
extension View {
    func reportsFormSheetHeight() -> some View {
        modifier(FormSheetHeightReporter())
    }

    func formSheetHeightFitsContent(isTyping: Bool = false, estimatedHeight: CGFloat) -> some View {
        modifier(FormSheetHeightFitsContent(isTyping: isTyping, estimatedHeight: estimatedHeight))
    }
}

private struct FormSheetHeightKey: PreferenceKey {
    static let defaultValue: CGFloat? = nil

    static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) {
        value = nextValue() ?? value
    }
}

private struct FormSheetHeightReporter: ViewModifier {
    @State private var height: CGFloat?

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) {
                $0.contentSize.height + $0.contentInsets.top + $0.contentInsets.bottom
            } action: { _, newHeight in
                height = newHeight
            }
            .preference(key: FormSheetHeightKey.self, value: height)
    }
}

private struct FormSheetHeightFitsContent: ViewModifier {
    let isTyping: Bool
    /// The sheet height before the form is measured.
    let estimatedHeight: CGFloat

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var contentHeight: CGFloat?
    /// True from the start of typing until the keyboard has hidden.
    @State private var isHeightFrozen = false

    func body(content: Content) -> some View {
        content
            .onPreferenceChange(FormSheetHeightKey.self) { height in
                if let height, !isHeightFrozen { contentHeight = height }
            }
            .onChange(of: isTyping) { _, isTyping in
                if isTyping { isHeightFrozen = true }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
                isHeightFrozen = false
            }
            .presentationDetents(detents)
    }

    private var detents: Set<PresentationDetent> {
        if dynamicTypeSize.isAccessibilitySize { return [.large] }
        return [.height(contentHeight ?? estimatedHeight)]
    }
}
