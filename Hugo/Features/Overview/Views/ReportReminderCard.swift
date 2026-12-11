import SwiftUI

/// Compact reminder on the Overview tab prompting the user to submit the report
/// for `month`. Tapping opens the submit sheet with a zoom from the card.
/// Flicking it sideways throws it away and calls `onDismiss`, which hides it
/// for this month only.
/// Submitting the report also removes it.
struct ReportReminderCard: View {
    let month: YearMonth
    let onDismiss: () -> Void

    @Namespace private var transition
    @State private var isPresentingSubmitSheet = false
    @State private var dragOffset: CGFloat = 0
    @State private var hasEntered = false
    @State private var hasAppeared = false
    @State private var isHorizontalDrag: Bool?
    @State private var isDiscarded = false
    @State private var horizontalDragEnded: Date = .distantPast
    @State private var cardWidth: CGFloat = 400
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .headline) private var badgeSize: CGFloat = HugoLayout.Size.categoryIcon - 4

    private static let sourceID = "reportReminder"
    /// Distance in points after which letting go dismisses the card.
    private static let dismissDistance: CGFloat = 100
    /// Points of drag per degree of tilt, and the largest tilt while dragging.
    private static let pointsPerDegree: CGFloat = 12
    private static let maximumDragTilt: Double = 14
    /// The tilt a thrown card ends at.
    private static let thrownTilt: Double = 24

    private var monthName: String {
        month.date().formatted(.dateTime.month(.wide))
    }

    private var dragProgress: Double {
        min(abs(dragOffset) / Self.dismissDistance, 1)
    }

    /// The card tilts like a card held at its bottom edge, so a flick looks
    /// like throwing it away. Reduce Motion removes the tilt.
    private var tilt: Angle {
        guard !reduceMotion else { return .zero }
        let degrees = Double(dragOffset / Self.pointsPerDegree)
        let limit = isDiscarded ? Self.thrownTilt : Self.maximumDragTilt
        return .degrees(max(-limit, min(limit, degrees)))
    }

    var body: some View {
        ZStack {
            dismissHint
            card
                .shadow(color: .black.opacity(0.1), radius: 12, y: 4)
                .rotationEffect(tilt, anchor: UnitPoint(x: 0.5, y: 1.5))
                .offset(x: dragOffset)
                .opacity((hasEntered ? 1 : 0) * (1 - 0.4 * dragProgress) * (isDiscarded ? 0 : 1))
                .blur(radius: hasEntered || reduceMotion ? 0 : 8)
                .offset(y: hasEntered || reduceMotion ? 0 : 20)
        }
        .simultaneousGesture(dragGesture)
        .onGeometryChange(for: CGFloat.self) {
            $0.size.width
        } action: {
            cardWidth = $0
        }
        .sensoryFeedback(.selection, trigger: dragProgress == 1)
        .sensoryFeedback(.impact(weight: .medium), trigger: isDiscarded) { _, isThrown in isThrown }
        .accessibilityAction(named: Text("report.reminder.dismiss")) { onDismiss() }
        .task { await playIntro() }
        .sheet(isPresented: $isPresentingSubmitSheet) {
            NavigationStack {
                SubmitReportView(month: month)
            }
            .navigationTransition(.zoom(sourceID: Self.sourceID, in: transition))
        }
    }

    private var card: some View {
        Button {
            // A flick also ends with the finger lifting on the button. Ignore
            // that release, whichever of the two gestures reports it first.
            guard isHorizontalDrag != true, Date.now.timeIntervalSince(horizontalDragEnded) > 0.3 else {
                return
            }
            isPresentingSubmitSheet = true
        } label: {
            HStack(spacing: HugoLayout.Spacing.spacious) {
                Image(systemName: "doc.badge.clock.fill")
                    .symbolEffect(.bounce, options: .nonRepeating, value: hasAppeared)
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: badgeSize, height: badgeSize)
                    .background(.hugoAccent, in: .circle)

                VStack(alignment: .leading, spacing: HugoLayout.Spacing.tight) {
                    // Text stays primary or secondary: mint is too light for text
                    // on a white card. The badge carries the accent.
                    Text("report.reminder.title.\(monthName)")
                        .font(.headline)
                    Text("report.reminder.subtitle")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, HugoLayout.Spacing.roomy)
            .padding(.horizontal, HugoLayout.Spacing.roomy)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: HugoLayout.CornerRadius.compactCard))
            .matchedTransitionSource(id: Self.sourceID, in: transition) { source in
                source.clipShape(.rect(cornerRadius: HugoLayout.CornerRadius.compactCard))
            }
        }
        .buttonStyle(.card)
        .contentShape(.hoverEffect, .rect(cornerRadius: HugoLayout.CornerRadius.compactCard))
        .hoverEffect(.highlight)
    }

    /// Shown behind the card on the side the card leaves from.
    private var dismissHint: some View {
        HStack {
            if dragOffset < 0 { Spacer() }
            Image(systemName: "eye.slash.fill")
                .font(.title3)
                .foregroundStyle(.secondary)
                .scaleEffect(0.6 + 0.4 * dragProgress)
                .opacity(dragProgress)
                .padding(.horizontal, HugoLayout.Spacing.card)
            if dragOffset > 0 { Spacer() }
        }
        .accessibilityHidden(true)
    }

    /// The card eases in from below, then the icon bounces once.
    private func playIntro() async {
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.5)) {
            hasEntered = true
        }
        try? await Task.sleep(for: .milliseconds(450))
        hasAppeared = true
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                if isHorizontalDrag == nil {
                    isHorizontalDrag = abs(value.translation.width) > abs(value.translation.height)
                }
                guard isHorizontalDrag == true, !isDiscarded else { return }
                dragOffset = value.translation.width
            }
            .onEnded { value in
                let wasHorizontal = isHorizontalDrag == true
                isHorizontalDrag = nil
                if wasHorizontal { horizontalDragEnded = .now }
                guard wasHorizontal, !isDiscarded else { return }
                let travelled = max(abs(value.translation.width), abs(value.predictedEndTranslation.width) / 2)
                if travelled > Self.dismissDistance {
                    throwAway(toward: value.translation.width < 0 ? -1 : 1)
                } else {
                    withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.5, bounce: 0.3)) {
                        dragOffset = 0
                    }
                }
            }
    }

    /// Flings the card off the side it was dragged toward, then hides it.
    private func throwAway(toward direction: CGFloat) {
        let animation: Animation = reduceMotion ? .easeInOut(duration: 0.2) : .easeIn(duration: 0.28)
        withAnimation(animation, completionCriteria: .removed) {
            isDiscarded = true
            dragOffset = direction * cardWidth * 1.4
        } completion: {
            onDismiss()
        }
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            ReportReminderCard(month: Date().yearMonth(), onDismiss: {})
                .padding()
        }
        .background(Color(.systemGroupedBackground))
    }
}
