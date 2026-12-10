//
//  OverviewListView.swift
//  Hugo
//
//  Created by Sebastian Nielsen on 07/09/2026.
//

import SwiftData
import SwiftUI

struct OverviewListView: View {
    var entries: [Entry]

    @AppStorage(UserDefaultsKeys.overviewListStyle) private var listStyle: OverviewListStyle = .byDate

    /// The style whose list is on screen. It trails `listStyle` by a moment so the segmented
    /// control finishes its own layout before SwiftUI swaps the list. `nil` until the first change.
    @State private var shownStyle: OverviewListStyle? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State var selectedEntry: Entry? = nil
    @State var showAddEntrySheet: Bool = false

    var body: some View {
        let groups = OverviewEntryGroups(entries)
        let style = shownStyle ?? listStyle

        VStack(spacing: HugoLayout.Spacing.regular) {
            if entries.isEmpty {
                ContentUnavailableView {
                    Label {
                        Text("overview.entries.empty")
                            .fontDesign(.serif)
                    } icon: {
                        Image(systemName: "text.page.badge.magnifyingglass")
                    }
                } description: {
                    Text("overview.entries.empty.description")
                } actions: {
                    Button("overview.entries.empty.actions.add") {
                        showAddEntrySheet.toggle()
                    }
                }
                .padding(.top, HugoLayout.Spacing.small)
            } else {
                HStack {
                    Text("entries.list.this_month.header")
                        .font(.headline)
                        .padding(.leading, HugoLayout.Spacing.card)
                    Spacer()
                    OverviewListStyleControl(selection: $listStyle)
                }
                if style == .byEntry {
                    OverviewEntryList(entries: groups.regular, selectedEntry: $selectedEntry)
                        .transition(.opacity)
                } else if style == .byDate {
                    OverviewDateList(entries: groups.regular, selectedEntry: $selectedEntry)
                        .transition(.opacity)
                }
                if let carriedIn = CarriedInTime(entries: groups.carried) {
                    OverviewCarriedEntriesView(carriedIn: carriedIn, entries: groups.carried)
                }
            }
        }
        .padding(.top)
        .motion(Motion.presence, value: entries.count)
        .task(id: listStyle) {
            try? await Task.sleep(for: .milliseconds(50))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : Motion.presence) {
                shownStyle = listStyle
            }
        }
        .sheet(item: $selectedEntry) { entry in
            EntryDetailView(entry: entry)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showAddEntrySheet) {
            AddEntryView()
        }
    }
}

struct OverviewEntryGroups {
    let regular: [Entry]
    let carried: [Entry]

    init(_ entries: [Entry]) {
        var regularEntries: [Entry] = []
        var carriedEntries: [Entry] = []

        for entry in entries {
            if entry.isCarriedIn {
                carriedEntries.append(entry)
            } else {
                regularEntries.append(entry)
            }
        }

        self.regular = regularEntries
        self.carried = carriedEntries
    }
}

struct OverviewEntryList: View {
    var entries: [Entry]

    @Binding var selectedEntry: Entry?

    var body: some View {
        LazyVStack(spacing: HugoLayout.Spacing.regular) {
            ForEach(entries) { entry in
                EntryRow(entry: entry, selectedEntry: $selectedEntry)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }
}

struct OverviewDateList: View {
    var entries: [Entry]

    @Binding var selectedEntry: Entry?

    var body: some View {
        LazyVStack(spacing: HugoLayout.Spacing.regular) {
            ForEach(dates) { date in
                DateListItem(section: date, selectedEntry: $selectedEntry)
                    .equatable()
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    private var dates: [DateSection] {
        let groupedByDate = Dictionary(grouping: entries) { entry in
            Calendar.current.startOfDay(for: entry.date)
        }

        let sections: [DateSection] = groupedByDate.map { date, entries in
            DateSection(date: date, entries: entries.reversed())
        }
        .sorted { $0.date > $1.date }

        return sections
    }

    private struct DateSection: Identifiable, Equatable {
        var date: Date
        var entries: [Entry]

        var id: Date { date }

        static func == (lhs: DateSection, rhs: DateSection) -> Bool {
            lhs.date == rhs.date
                && lhs.entries.map(\.id) == rhs.entries.map(\.id)
                && lhs.entries.map(\.duration) == rhs.entries.map(\.duration)
                && lhs.entries.map(\.date) == rhs.entries.map(\.date)
        }
    }

    private struct DateListItem: View, Equatable {
        var section: DateSection
        @Binding var selectedEntry: Entry?

        static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.section == rhs.section
        }

        var body: some View {
            VStack {
                HStack(alignment: .bottom) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(section.date, format: .dateTime.day())
                            .font(.title)
                            .fontWeight(.semibold)
                            .fontDesign(.serif)
                        Text(section.date, format: .dateTime.month())
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("overview.day.total")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(duration.formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)))
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                Divider()
                VStack(spacing: 0) {
                    ForEach(section.entries) { entry in
                        DateEntryRow(entry: entry, selectedEntry: $selectedEntry)
                    }
                }
                .padding(.top, HugoLayout.Spacing.small)
            }
            .padding(HugoLayout.Spacing.card)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: HugoLayout.CornerRadius.card))
        }

        private var duration: Duration {
            section.entries.reduce(into: .zero) { $0 += Duration.seconds($1.duration) }
        }
    }

    /// One entry in a day card: start time, category, Bible studies and duration.
    /// Rows touch and the half-gap padding is part of the tap area, so rows sit as
    /// close as before SLN-294 while the whole list stays tappable (SLN-302).
    private struct DateEntryRow: View {
        var entry: Entry
        @Binding var selectedEntry: Entry?

        var body: some View {
            let category = entry.resolvedCategory()
            Button {
                selectedEntry = entry
            } label: {
                HStack {
                    Text(entry.date, format: .dateTime.hour().minute())
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    Text(category.name)
                        .padding(.leading, HugoLayout.Spacing.regular)
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(CategoryColorStyle(category.color))
                                .frame(width: HugoLayout.Size.categoryPillWidth)
                                .accessibilityHidden(true)
                        }
                    Spacer()
                    if entry.bibleStudies != 0 {
                        HStack(spacing: HugoLayout.Spacing.tight) {
                            Image(systemName: "book")
                            Text(String("\(entry.bibleStudies)"))
                        }
                        .foregroundStyle(.secondary)
                    }
                    Text(Duration.seconds(entry.duration).formatted(.time(pattern: .hourMinute)))
                        .monospacedDigit()
                }
                .padding(.vertical, HugoLayout.Spacing.small / 2)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                Text(verbatim: "\(entry.date.formatted(date: .omitted, time: .shortened)), \(category.name)")
            )
            .accessibilityValue(
                Text(verbatim: EntryAccessibilityValue.text(duration: entry.duration, bibleStudies: entry.bibleStudies))
            )
            .entryContextMenu(entry) { selectedEntry = entry }
            .contentShape(.hoverEffect, .rect(cornerRadius: HugoLayout.Spacing.regular))
            .hoverEffect(.highlight)
        }
    }
}

/// The month's carried-in time as one line. Tapping it opens a breakdown by category.
struct OverviewCarriedEntriesView: View {
    let carriedIn: CarriedInTime
    let entries: [Entry]

    @State private var showingBreakdown = false

    var body: some View {
        let label = Text(carriedIn.label())
        Button {
            showingBreakdown = true
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: HugoLayout.Spacing.compact) {
                Image(systemName: "arrow.down.right")
                    .accessibilityHidden(true)
                label
                    .multilineTextAlignment(.center)
                Image(systemName: "info.circle")
                    .accessibilityHidden(true)
            }
            .font(.caption)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color(.systemGray5))
            .foregroundStyle(.secondary)
            .clipShape(.rect(cornerRadius: HugoLayout.CornerRadius.card))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .contentShape(.hoverEffect, .rect(cornerRadius: HugoLayout.CornerRadius.card))
        .hoverEffect(.highlight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityHint(Text("overview.carried.hint"))
        .accessibilityAddTraits(.isButton)
        .sheet(isPresented: $showingBreakdown) {
            CarriedInBreakdownSheet(carriedIn: carriedIn, entries: entries)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }
}

#Preview {
    NavigationStack {
        OverviewView()
    }
    .modelContainer(.preview)
}
