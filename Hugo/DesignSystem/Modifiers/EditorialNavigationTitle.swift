import SwiftUI

/// Shows the navigation title in the app's serif style. The title is also set
/// with `navigationTitle`, so the back-button menu and VoiceOver still read it.
/// Use it on screens that show the user's own content, on tab roots and on
/// sheets that start an action. Settings sub-pages and small pickers keep the
/// system title. Help pages pass `isVisible` so the bar shows the title once
/// the page's own title has scrolled away.
extension View {
    func editorialNavigationTitle(
        _ titleKey: LocalizedStringResource,
        isVisible: Bool = true
    ) -> some View {
        editorialNavigationTitle(String(localized: titleKey), isVisible: isVisible)
    }

    @_disfavoredOverload
    func editorialNavigationTitle<Title: StringProtocol>(
        _ title: Title,
        isVisible: Bool = true
    ) -> some View {
        let title = String(title)
        return
            self
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    EditorialNavigationTitle(title: title, isVisible: isVisible)
                }
            }
    }
}

private struct EditorialNavigationTitle: View {
    let title: String
    let isVisible: Bool

    var body: some View {
        Text(title)
            .font(.system(.headline, design: .serif, weight: .bold))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            // Like the system navigation bar: stop growing at the largest
            // standard size, and show the title enlarged on long-press.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .accessibilityShowsLargeContentViewer()
            .opacity(isVisible ? 1 : 0)
            .accessibilityHidden(!isVisible)
    }
}
