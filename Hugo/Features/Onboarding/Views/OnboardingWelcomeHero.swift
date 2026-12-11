import SwiftUI

/// The top of the welcome page: the app icon, centered, with Hugo's features
/// springing out from behind it into an arc below.
///
/// The first time the page becomes current, the icon pops in, its needle
/// sweeps up to where it rests in the real icon, and the symbols fan out from
/// the middle with a soft haptic. With Reduce Motion on, everything fades in
/// at rest. VoiceOver skips it.
///
/// `AppIconFace` is the app icon without its needle, exported with Icon
/// Composer's `ictool` from a copy of `AppIcon.icon` whose `layer-2.svg` holds
/// only the ring. The needle is drawn here so it can move. Export the image
/// again when the icon changes.
struct OnboardingWelcomeHero: View {
    /// The icon's width and height.
    private static let iconSize: CGFloat = 88
    /// The width and height of each symbol's circle.
    private static let badgeSize: CGFloat = 44
    /// From the icon's center to the middle badge's center.
    private static let middleBadgeDrop: CGFloat = 96
    /// From the top of the icon to the bottom of the middle badge. Offsets
    /// take no layout space, so the frame reserves it.
    private static let height: CGFloat = iconSize / 2 + middleBadgeDrop + badgeSize / 2
    /// The radius of the arc the badges rest on.
    private static let arcRadius: CGFloat = 200
    /// The degrees between neighbouring badges on the arc.
    private static let badgeStep: Double = 16
    /// How long to wait for the full-screen cover to slide up at launch.
    private static let startDelay: Duration = .milliseconds(450)
    /// From the icon's pop to the burst, as the needle reaches its mark.
    private static let burstDelay: Duration = .milliseconds(200)
    /// The seconds between one pair of badges and the next, from the middle out.
    private static let badgeStagger: Double = 0.04
    /// Where the needle rests: the real icon's needle points up and to the right.
    private static let needleRest: Angle = .degrees(45)
    /// Where the needle starts: half a turn back.
    private static let needleStart: Angle = .degrees(-135)
    /// The icon popping in.
    private static let iconPop: Animation = .spring(duration: 0.45, bounce: 0.35)
    /// The needle sweeping to its mark.
    private static let needleSweep: Animation = .spring(duration: 0.6, bounce: 0.3).delay(0.08)
    /// A badge flying out to the arc.
    private static let badgeFly: Animation = .spring(duration: 0.5, bounce: 0.35)

    let symbols: [String]
    /// Whether this page is the one on screen.
    let isCurrent: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isIconShown = false
    @State private var isBurst = false

    /// Whether the icon and needle sit where they end up. Always true with
    /// Reduce Motion on, so only the opacity changes.
    private var isIconAtRest: Bool { isIconShown || reduceMotion }
    /// Whether the badges sit on the arc. Always true with Reduce Motion on.
    private var areBadgesOut: Bool { isBurst || reduceMotion }

    var body: some View {
        ZStack {
            ForEach(Array(symbols.enumerated()), id: \.element) { index, symbol in
                badge(symbol, index: index)
            }
            icon
        }
        .frame(width: Self.iconSize, height: Self.iconSize)
        .frame(maxWidth: .infinity)
        .frame(height: Self.height, alignment: .top)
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
                .shadow(color: .black.opacity(0.15), radius: 12, y: 6)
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

    /// One symbol in its circle. It starts hidden behind the icon and flies to
    /// its place on the arc, the middle ones first.
    private func badge(_ symbol: String, index: Int) -> some View {
        let step = Double(index) - Double(symbols.count - 1) / 2
        let angle = Angle.degrees(step * Self.badgeStep).radians
        let rest = CGSize(
            width: Self.arcRadius * sin(angle),
            height: Self.middleBadgeDrop - Self.arcRadius * (1 - cos(angle))
        )
        // Fixed sizes are intentional: this is a decorative illustration, not text.
        return Image(systemName: symbol)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(.hugoAccent)
            .frame(width: Self.badgeSize, height: Self.badgeSize)
            .background {
                Circle()
                    .fill(Color(.secondarySystemGroupedBackground))
                    .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
            }
            .rotationEffect(areBadgesOut ? .zero : .degrees(step * -25))
            .scaleEffect(areBadgesOut ? 1 : 0.3)
            .offset(areBadgesOut ? rest : .zero)
            .opacity(isBurst ? 1 : 0)
            .motion(Self.badgeFly.delay(abs(step) * Self.badgeStagger), value: isBurst)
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
