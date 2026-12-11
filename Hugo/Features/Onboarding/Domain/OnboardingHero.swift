/// What the top of an onboarding page shows.
nonisolated enum OnboardingHero {
    /// The app icon, centered, with these symbols springing out below it.
    case appIcon(symbols: [String])
    /// One large symbol that draws itself in.
    case symbol(String)

    /// Every SF Symbol the hero shows. `Image(systemName:)` fails silently on
    /// a bad name, so a test checks each one exists.
    var symbolNames: [String] {
        switch self {
        case .appIcon(let symbols): symbols
        case .symbol(let symbol): [symbol]
        }
    }
}
