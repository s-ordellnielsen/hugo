import SwiftUI

/// The top of the welcome page: the app icon, centered, with Hugo's features
/// bursting out from behind it in every direction.
///
/// The first time the page becomes current, the icon pops in, its needle
/// sweeps up to where it rests in the real icon, and the symbols burst out
/// with a soft haptic. Each symbol has its own size, delay, speed and tilt
/// (`Burst.all`), so the scatter feels loose rather than lined up. With Reduce
/// Motion on, everything fades in at rest. VoiceOver skips it.
///
/// `AppIconFace` is the app icon without its needle, exported with Icon
/// Composer's `ictool` from a copy of `AppIcon.icon` whose `layer-2.svg` holds
/// only the ring. The needle is drawn here so it can move. Export the image
/// again when the icon changes.
struct OnboardingWelcomeHero: View {
    /// The icon's width and height.
    private static let iconSize: CGFloat = 120
    /// From the icon's center up to the top of the highest badge.
    private static let reachAbove: CGFloat = 116
    /// From the icon's center down to the bottom of the lowest badge.
    private static let reachBelow: CGFloat = 128
    /// How long to wait for the full-screen cover to slide up at launch.
    private static let startDelay: Duration = .milliseconds(450)
    /// From the icon's pop to the burst, as the needle reaches its mark.
    private static let burstDelay: Duration = .milliseconds(200)
    /// Where the needle rests: the real icon's needle points up and to the right.
    private static let needleRest: Angle = .degrees(45)
    /// Where the needle starts: half a turn back.
    private static let needleStart: Angle = .degrees(-135)
    /// The icon popping in.
    private static let iconPop: Animation = .spring(duration: 0.45, bounce: 0.35)
    /// The needle sweeping to its mark.
    private static let needleSweep: Animation = .spring(duration: 0.6, bounce: 0.3).delay(0.08)

    /// The symbols, in the order of `Burst.all`.
    let symbols: [String]
    /// Whether this page is the one on screen.
    let isCurrent: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isIconShown = false
    @State private var isBurst = false

    /// Whether the icon and needle sit where they end up. Always true with
    /// Reduce Motion on, so only the opacity changes.
    private var isIconAtRest: Bool { isIconShown || reduceMotion }
    /// Whether the badges sit where they land. Always true with Reduce Motion on.
    private var areBadgesOut: Bool { isBurst || reduceMotion }

    var body: some View {
        ZStack {
            ForEach(Array(zip(symbols, Burst.all)), id: \.0) { symbol, burst in
                badge(symbol, burst: burst)
            }
            icon
        }
        .frame(width: Self.iconSize, height: Self.iconSize)
        // Offsets take no layout space, so the padding reserves room for the badges.
        .padding(.top, Self.reachAbove - Self.iconSize / 2)
        .padding(.bottom, Self.reachBelow - Self.iconSize / 2)
        .frame(maxWidth: .infinity)
        .padding(.vertical, HugoLayout.Spacing.regular)
        .accessibilityHidden(true)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: isBurst) { _, burst in
            burst && !reduceMotion
        }
        .task(id: isCurrent) { await play() }
    }

    private var icon: some View {
        ZStack {
            Image(.appIconFace)
                .resizable()
                .shadow(color: .black.opacity(0.15), radius: 14, y: 7)
            NeedleShape()
                .stroke(
                    Color(.appIconNeedle),
                    style: StrokeStyle(lineWidth: Self.iconSize * 64 / 1024, lineCap: .round)
                )
                .rotationEffect(isIconAtRest ? Self.needleRest : Self.needleStart)
                .animation(reduceMotion ? nil : Self.needleSweep, value: isIconShown)
        }
        .frame(width: Self.iconSize, height: Self.iconSize)
        .scaleEffect(isIconAtRest ? 1 : 0.6)
        .opacity(isIconShown ? 1 : 0)
        .motion(Self.iconPop, value: isIconShown)
        .keyframeAnimator(initialValue: 1.0, trigger: isBurst && !reduceMotion) { content, scale in
            content.scaleEffect(scale)
        } keyframes: { _ in
            CubicKeyframe(0.92, duration: 0.08)
            SpringKeyframe(1, duration: 0.4, spring: Spring(duration: 0.4, bounce: 0.5))
        }
    }

    /// One symbol in its circle. It starts small and hidden behind the icon,
    /// then flies out to its place on its own timing.
    private func badge(_ symbol: String, burst: Burst) -> some View {
        // Fixed sizes are intentional: this is a decorative illustration, not text.
        Image(systemName: symbol)
            .font(.system(size: burst.size * 0.45, weight: .semibold))
            .foregroundStyle(.hugoAccent)
            .frame(width: burst.size, height: burst.size)
            .background {
                Circle()
                    .fill(Color(.secondarySystemGroupedBackground))
                    .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
            }
            .rotationEffect(areBadgesOut ? .zero : .degrees(burst.tilt))
            .scaleEffect(areBadgesOut ? 1 : 0.2)
            .offset(areBadgesOut ? burst.offset : .zero)
            .opacity(isBurst ? 1 : 0)
            .motion(
                .spring(duration: burst.duration, bounce: burst.bounce).delay(burst.delay),
                value: isBurst
            )
    }

    /// Plays once per onboarding. Going back to the page does not replay it,
    /// matching the rows.
    private func play() async {
        guard isCurrent, !isBurst else { return }
        do { try await Task.sleep(for: Self.startDelay) } catch { return }
        isIconShown = true
        if !reduceMotion {
            do { try await Task.sleep(for: Self.burstDelay) } catch { return }
        }
        isBurst = true
    }
}

/// Where one badge lands and how it gets there. The values are picked by hand
/// to look random while keeping every badge clear of the icon, its
/// neighbours and the page margins.
private nonisolated struct Burst {
    /// From the icon's center to the badge's center.
    let offset: CGSize
    /// The circle's width and height.
    let size: CGFloat
    /// Seconds after the burst starts.
    let delay: Double
    let duration: Double
    let bounce: Double
    /// The rotation, in degrees, the badge starts with and spins out of.
    let tilt: Double

    /// One entry per symbol: left, lower left, below, lower right, right,
    /// upper left, upper right.
    static let all: [Burst] = [
        Burst(offset: CGSize(width: -128, height: -40), size: 46, delay: 0.00, duration: 0.50, bounce: 0.35, tilt: 30),
        Burst(offset: CGSize(width: -92, height: 62), size: 50, delay: 0.06, duration: 0.56, bounce: 0.30, tilt: 20),
        Burst(offset: CGSize(width: 8, height: 104), size: 44, delay: 0.02, duration: 0.46, bounce: 0.40, tilt: -15),
        Burst(offset: CGSize(width: 104, height: 58), size: 40, delay: 0.09, duration: 0.60, bounce: 0.35, tilt: -35),
        Burst(offset: CGSize(width: 132, height: -46), size: 48, delay: 0.03, duration: 0.52, bounce: 0.30, tilt: -25),
        Burst(offset: CGSize(width: -58, height: -96), size: 38, delay: 0.11, duration: 0.62, bounce: 0.40, tilt: 40),
        Burst(offset: CGSize(width: 70, height: -94), size: 36, delay: 0.07, duration: 0.58, bounce: 0.45, tilt: -40),
    ]
}

/// The app icon's needle, pointing straight up from the center of its rect.
/// In the icon's 1024-point canvas it runs 256 points from the center and is
/// 64 wide with round ends, so the round cap reaches into the ring.
private nonisolated struct NeedleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.midY - rect.width * 256 / 1024))
        return path
    }
}

#Preview {
    OnboardingWelcomeHero(symbols: OnboardingStep.welcome.hero.symbolNames, isCurrent: true)
        .background(Color(.systemGroupedBackground))
}
