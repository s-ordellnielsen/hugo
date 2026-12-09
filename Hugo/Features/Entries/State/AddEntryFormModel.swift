import Foundation
import Observation

struct EntryDraft {
    let date: Date
    let duration: TimeInterval
    let tracker: Tracker
    let bibleStudies: Int
}

@MainActor
@Observable
final class AddEntryFormModel {
    var date: Date
    var time: Date?
    var durationInSeconds: TimeInterval = 0
    var bibleStudies = 0
    var selectedTracker: Tracker? {
        didSet {
            if !categoryAllowsBibleStudies { bibleStudies = 0 }
        }
    }
    var isTimePickerPresented = false
    var validationMessage: String?

    private let calendar: Calendar
    private let now: Date
    private let preferredTrackerID: UUID?

    // If no time is provided, snap to nearest minute matching
    // this interval
    private let minuteInterval: Int = 15

    init(
        calendar: Calendar = .current,
        now: Date = .now,
        seededDate: Date? = nil,
        seededDuration: TimeInterval? = nil,
        preferredTrackerID: UUID? = nil,
        seededStartMinute: Int? = nil
    ) {
        self.calendar = calendar
        self.now = now
        self.date = calendar.startOfDay(for: seededDate ?? now)
        self.durationInSeconds = max(0, seededDuration ?? 0)
        self.preferredTrackerID = preferredTrackerID
        if let seededStartMinute {
            self.time = calendar.date(
                bySettingHour: seededStartMinute / 60, minute: seededStartMinute % 60, second: 0, of: self.date)
        }
    }

    var isSubmitDisabled: Bool {
        durationInSeconds == 0 || selectedTracker == nil
    }

    /// True unless the chosen category is a separate category. Bible studies
    /// belong to main (field service) time.
    var categoryAllowsBibleStudies: Bool {
        (selectedTracker?.type ?? .main) == .main
    }

    var showsBibleStudies: Bool {
        BibleStudiesRule.showsControl(categoryAllows: categoryAllowsBibleStudies, count: bibleStudies)
    }

    var combinedDate: Date? {
        guard var components = calendar.dateComponents([.year, .month, .day], from: date) as DateComponents? else {
            return nil
        }
        if let time {
            components.hour = calendar.component(.hour, from: time)
            components.minute = calendar.component(.minute, from: time)
            components.second = 0
        } else {
            let inferred = inferredTime
            components.hour = calendar.component(.hour, from: inferred)
            components.minute = calendar.component(.minute, from: inferred)
            components.second = 0
        }
        return calendar.date(from: components)
    }

    func reconcileSelection(with trackers: [Tracker], defaultCategoryID: String?) {
        if let selectedTracker, trackers.contains(where: { $0.id == selectedTracker.id }) {
            return
        }
        selectedTracker =
            trackers.first(where: { $0.id == preferredTrackerID })
            ?? DefaultCategory.resolve(storedID: defaultCategoryID, in: trackers) ?? trackers.first
    }

    func incrementBibleStudies() {
        bibleStudies += 1
    }

    func decrementBibleStudies() {
        bibleStudies = max(0, bibleStudies - 1)
    }

    func draft() -> EntryDraft? {
        guard let combinedDate, let selectedTracker, durationInSeconds > 0 else {
            validationMessage = String(localized: "entry.add.validation.invalid")
            return nil
        }
        validationMessage = nil
        return EntryDraft(
            date: combinedDate, duration: durationInSeconds, tracker: selectedTracker,
            bibleStudies: BibleStudiesRule.savedCount(bibleStudies, categoryAllows: categoryAllowsBibleStudies))
    }

    /// The time saved when the user picks none. For today it is now minus the
    /// duration, snapped to the nearest 15 minutes. For any other day it is 12:00.
    var inferredTime: Date {
        guard calendar.isDate(date, inSameDayAs: now) else {
            let start = calendar.startOfDay(for: date)
            return calendar.date(byAdding: .hour, value: 12, to: start) ?? start
        }
        let approximate = now.addingTimeInterval(-durationInSeconds)
        return snapped(approximate)
    }

    private func snapped(_ date: Date) -> Date {
        guard minuteInterval > 1 else { return date }

        let totalMinutes = calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
        let snappedMinutes = min(
            23 * 60 + 59,
            (Int((Double(totalMinutes) / Double(minuteInterval)).rounded()) * minuteInterval)
        )

        var components = calendar.dateComponents([.year, .month, .day], from: date)
        components.hour = snappedMinutes / 60
        components.minute = snappedMinutes % 60
        components.second = 0
        return calendar.date(from: components) ?? date
    }
}
