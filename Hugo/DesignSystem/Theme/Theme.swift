import SwiftUI

// MARK: - Hugo Theme Tokens

/// Shared layout values for recurring Hugo interface elements.
enum HugoLayout {
    enum Spacing {
        static let tight: CGFloat = 4
        static let small: CGFloat = 6
        static let compact: CGFloat = 8
        static let regular: CGFloat = 12
        static let spacious: CGFloat = 16
        static let roomy: CGFloat = 20
        static let card: CGFloat = 24
        static let section: CGFloat = 32
    }

    enum CornerRadius {
        static let compactCard: CGFloat = 24
        static let card: CGFloat = 32
        static let calendarBar: CGFloat = 4
        /// The hover, drop and keyboard highlight around a Planner day.
        static let calendarDay: CGFloat = 8
    }

    enum Size {
        static let entryIcon: CGFloat = 32
        static let categoryIcon: CGFloat = 48
        static let categoryIconTile: CGFloat = 128
        static let prominentSymbol: CGFloat = 64
        /// Width of the symbol column in rows of a symbol, a title and a
        /// sentence, so the text of stacked rows lines up.
        static let rowSymbolWidth: CGFloat = 40
        static let labelReservedIconWidth: CGFloat = 24
        static let symbolPickerMinimumCellWidth: CGFloat = 70
        static let monthlyProgressDiameter: CGFloat = 360
        /// Distance between two ticks of the duration dial, which sit 5 minutes apart.
        static let durationDialSpacing: CGFloat = 14
        /// Distance between two minutes on the duration dial while it is zoomed in.
        static let durationDialFineSpacing: CGFloat = 18
        /// Height of the tick area. The ticks stand on its bottom edge.
        static let durationDialHeight: CGFloat = 36
        static let durationDialHourTickHeight: CGFloat = 32
        static let durationDialQuarterTickHeight: CGFloat = 22
        static let durationDialMinorTickHeight: CGFloat = 14
        static let durationDialFineTickHeight: CGFloat = 9
        static let durationDialHourTickWidth: CGFloat = 2.5
        static let durationDialQuarterTickWidth: CGFloat = 1.5
        static let durationDialMinorTickWidth: CGFloat = 1
        static let durationDialFineTickWidth: CGFloat = 1
        static let durationDialArrowSize: CGFloat = 12
        static let durationReadoutNumberSize: CGFloat = 48
        static let durationReadoutCaretWidth: CGFloat = 2
        static let addEntryCompactSheetHeight: CGFloat = 300
        /// A form sheet's height before its form is measured.
        static let formSheetEstimatedHeight: CGFloat = 640
        static let goalTrackHeight: CGFloat = 12
        static let calendarDayNumber: CGFloat = 32
        static let calendarDayMinHeight: CGFloat = 64
        static let calendarBarHeight: CGFloat = 6
        static let categoryPillWidth: CGFloat = 4
        static let colorSwatch: CGFloat = 32
        static let gradientSliderHeight: CGFloat = 36
        static let gradientSliderThumbRing: CGFloat = 4
        static let yearPickerCellWidth: CGFloat = 68
        static let yearPickerMaximumStripWidth: CGFloat = 320
        /// Widest a column of text should be at the default text size, as
        /// UIKit's readable content guide. Scaled with Dynamic Type where used.
        static let readableContentWidth: CGFloat = 672
        /// Ideal size of a form or detail shown in a popover on iPad. A sheet
        /// ignores it.
        static let popoverWidth: CGFloat = 400
        static let popoverHeight: CGFloat = 600
        /// Content width from which a screen shows two columns side by side.
        /// An 11" iPad in portrait stays below it; landscape is above it.
        static let twoColumnMinimumWidth: CGFloat = 880
        /// The Overview's left column on wide screens: the progress card.
        static let overviewProgressColumnWidth: CGFloat = 400
        /// The Planner's left column on wide screens: the month's numbers.
        static let plannerStatusColumnWidth: CGFloat = 380

        static let minimumHitTarget: CGFloat = 44
    }

    enum Typography {
        static let monthlyProgressHeroSize: CGFloat = 80
        static let eyebrowTracking: CGFloat = 1.5
    }

    enum Opacity {
        static let selectedSymbol: Double = 0.12
    }
}

extension Color {
    /// Hugo's signature opt-in accent color: mint, or the pink `SecretColor` when AKS mode is on.
    /// Enables: `.tint(.hugoAccent)`, `Color.hugoAccent`.
    nonisolated static var hugoAccent: Color {
        UserDefaults.standard.bool(forKey: UserDefaultsKeys.usesSecretAccent) ? Color("SecretColor") : .mint
    }

    /// Progress track background that is white in light mode and the system's
    /// default fill in dark mode, for tracks that sit on a grouped background.
    nonisolated static var hugoLightTrack: Color {
        Color(
            uiColor: UIColor { traits in
                traits.userInterfaceStyle == .dark ? .quaternarySystemFill : .white
            })
    }
}

extension ShapeStyle where Self == Color {
    /// Hugo's signature opt-in accent color. See `Color.hugoAccent`.
    /// Enables: `.foregroundStyle(.hugoAccent)`, `.background(.hugoAccent)`.
    nonisolated static var hugoAccent: Color { Color.hugoAccent }
}
