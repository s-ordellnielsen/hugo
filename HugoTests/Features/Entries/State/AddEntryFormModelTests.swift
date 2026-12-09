import Foundation
import Testing

@testable import Hugo

@MainActor
struct AddEntryFormModelTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    @Test(arguments: [9_000.0, 86_400.0])
    func durationIsStoredWithoutClockConversion(seconds: TimeInterval) throws {
        var copenhagen = Calendar(identifier: .gregorian)
        copenhagen.timeZone = try #require(TimeZone(identifier: "Europe/Copenhagen"))
        // 2027-03-28 is the EU spring-forward Sunday; 02:00-02:59 does not exist.
        let springForward = try #require(
            copenhagen.date(from: DateComponents(year: 2027, month: 3, day: 28, hour: 12)))
        let model = AddEntryFormModel(calendar: copenhagen, now: springForward)
        model.selectedTracker = Tracker(name: "Field Service")

        model.durationInSeconds = seconds

        #expect(model.durationInSeconds == seconds)
        #expect(model.isSubmitDisabled == false)
    }

    @Test
    func combinesDateWithOptionalTime() throws {
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 1))
        model.date = date(2026, 1, 5)
        model.time = date(2026, 1, 1, hour: 14, minute: 25)
        let combined = try #require(model.combinedDate)
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: combined)
        #expect(components.year == 2026)
        #expect(components.month == 1)
        #expect(components.day == 5)
        #expect(components.hour == 14)
        #expect(components.minute == 25)
    }

    @Test
    func optionalTimeDefaultsToMidday() throws {
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 1))
        model.date = date(2026, 1, 5)
        let combined = try #require(model.combinedDate)
        let components = calendar.dateComponents([.hour, .minute, .second], from: combined)
        #expect(components.hour == 12)
        #expect(components.minute == 0)
        #expect(components.second == 0)
    }

    @Test
    func inferredTimeForTodaySubtractsDurationAndSnaps() {
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 5, hour: 15, minute: 40))
        model.durationInSeconds = 90 * 60
        let components = calendar.dateComponents([.hour, .minute], from: model.inferredTime)
        // 14:10 snaps to 14:15.
        #expect(components.hour == 14)
        #expect(components.minute == 15)
    }

    @Test
    func bibleStudiesNeverBecomeNegative() {
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 1))
        model.decrementBibleStudies()
        model.incrementBibleStudies()
        model.decrementBibleStudies()
        model.decrementBibleStudies()
        #expect(model.bibleStudies == 0)
    }

    @Test
    func choosingACategoryWithoutBibleStudiesClearsTheCount() {
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 1))
        model.selectedTracker = Tracker(name: "Field Service")
        model.incrementBibleStudies()
        model.incrementBibleStudies()

        model.selectedTracker = Tracker(name: "LDC", type: .separate)

        #expect(model.bibleStudies == 0)
        #expect(model.showsBibleStudies == false)
    }

    @Test
    func switchingBetweenMainCategoriesKeepsTheCount() {
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 1))
        model.selectedTracker = Tracker(name: "Field Service")
        model.incrementBibleStudies()

        model.selectedTracker = Tracker(name: "Public Witnessing", type: .main)

        #expect(model.bibleStudies == 1)
        #expect(model.showsBibleStudies)
    }

    @Test
    func mainCategoryAllowsBibleStudiesEvenIfTheOldToggleWasOff() {
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 1))
        model.selectedTracker = Tracker(name: "Field Service", type: .main, allowBibleStudies: false)
        #expect(model.categoryAllowsBibleStudies)
        #expect(model.showsBibleStudies)
    }

    @Test
    func draftSavesNoBibleStudiesForACategoryWithoutThem() throws {
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 1))
        model.selectedTracker = Tracker(name: "LDC", type: .separate)
        model.durationInSeconds = 3_600
        model.incrementBibleStudies()

        let draft = try #require(model.draft())

        #expect(draft.bibleStudies == 0)
    }

    @Test
    func emptyCategoryPreventsDraftCreation() {
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 1))
        model.durationInSeconds = 3_600
        #expect(model.draft() == nil)
        #expect(model.validationMessage != nil)
    }

    @Test
    func draftWithoutTrackerProducesLocalizedValidationMessage() {
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 1))
        model.durationInSeconds = 3_600
        #expect(model.draft() == nil)
        #expect(model.validationMessage != "entry.add.validation.invalid")
        #expect(model.validationMessage?.isEmpty == false)
    }

    @Test
    func selectionPrefersDefaultAndPreservesExistingSelection() {
        let first = Tracker(name: "First")
        let selected = Tracker(name: "Selected")
        let defaultTracker = Tracker(name: "Default")
        let defaultID = defaultTracker.id.uuidString
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 1, 1))

        model.reconcileSelection(with: [first, defaultTracker], defaultCategoryID: defaultID)
        #expect(model.selectedTracker?.id == defaultTracker.id)
        model.selectedTracker = selected
        model.reconcileSelection(with: [first, selected, defaultTracker], defaultCategoryID: defaultID)
        #expect(model.selectedTracker?.id == selected.id)
        model.reconcileSelection(with: [first, defaultTracker], defaultCategoryID: defaultID)
        #expect(model.selectedTracker?.id == defaultTracker.id)
    }

    @Test
    func unsetDefaultSelectsTheOldestFieldServiceCategory() {
        let separate = Tracker(name: "LDC", type: .separate)
        separate.createdAt = date(2025, 1, 1)
        let newer = Tracker(name: "Newer")
        newer.createdAt = date(2026, 2, 1)
        let older = Tracker(name: "Older")
        older.createdAt = date(2026, 1, 1)
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 11, 4, hour: 15))

        model.reconcileSelection(with: [separate, newer, older], defaultCategoryID: nil)

        #expect(model.selectedTracker?.id == older.id)
    }

    @Test
    func clearedDefaultSelectsTheFirstCategory() {
        let separate = Tracker(name: "LDC", type: .separate)
        let main = Tracker(name: "Field Service")
        let model = AddEntryFormModel(calendar: calendar, now: date(2026, 11, 4, hour: 15))

        model.reconcileSelection(with: [separate, main], defaultCategoryID: "")

        #expect(model.selectedTracker?.id == separate.id)
    }

    @Test
    func seedsDurationCategoryAndStartTimeFromAPlan() throws {
        let fieldService = Tracker(name: "Field Service")
        let ldc = Tracker(name: "LDC", type: .separate)
        let model = AddEntryFormModel(
            calendar: calendar, now: date(2026, 11, 4, hour: 15), seededDate: date(2026, 11, 4, hour: 12),
            seededDuration: 7_200, preferredTrackerID: ldc.id, seededStartMinute: 600)

        model.reconcileSelection(with: [fieldService, ldc], defaultCategoryID: fieldService.id.uuidString)

        #expect(model.durationInSeconds == 7_200)
        #expect(model.selectedTracker?.id == ldc.id)
        let combined = try #require(model.combinedDate)
        #expect(combined == date(2026, 11, 4, hour: 10))
    }

    @Test
    func unknownPreferredCategoryFallsBackToDefault() {
        let fieldService = Tracker(name: "Field Service")
        let ldc = Tracker(name: "LDC", type: .separate)
        let model = AddEntryFormModel(
            calendar: calendar, now: date(2026, 11, 4, hour: 15), preferredTrackerID: UUID())

        model.reconcileSelection(with: [ldc, fieldService], defaultCategoryID: fieldService.id.uuidString)

        #expect(model.selectedTracker?.id == fieldService.id)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
}
