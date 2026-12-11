import Foundation
import SwiftData
import Testing

@testable import Hugo

@MainActor
struct SubmittedReportSubmissionTests {
    private let sent = Date(timeIntervalSince1970: 1_000)

    @Test
    func backfilledPlaceholderIsNotSubmitted() {
        // The initializer default, and what the V8 to V9 upgrade stored.
        let report = SubmittedReport(year: 2026, month: 6, entriesClosedAt: sent)

        #expect(report.submittedAt == .distantPast)
        #expect(!report.isSubmitted)
        #expect(report.submittedDate == nil)
        #expect(report.firstSubmittedDate == nil)
    }

    @Test
    func reportWithNilDatesIsNotSubmitted() {
        let report = SubmittedReport(year: 2026, month: 6)
        report.submittedAt = nil
        report.firstSubmittedAt = nil

        #expect(!report.isSubmitted)
        #expect(report.submittedDate == nil)
        #expect(report.firstSubmittedDate == nil)
    }

    @Test
    func genuinelySubmittedReportExposesItsDates() {
        let first = Date(timeIntervalSince1970: 500)
        let report = SubmittedReport(year: 2026, month: 6, firstSubmittedAt: first, submittedAt: sent)

        #expect(report.isSubmitted)
        #expect(report.submittedDate == sent)
        #expect(report.firstSubmittedDate == first)
    }

    @Test
    func missingCutoffCoversNoEntries() {
        let withDefault = SubmittedReport(year: 2026, month: 6)
        let withNil = SubmittedReport(year: 2026, month: 6)
        withNil.entriesClosedAt = nil
        let withDate = SubmittedReport(year: 2026, month: 6, entriesClosedAt: sent)

        #expect(withDefault.entriesCutoff == .distantPast)
        #expect(withNil.entriesCutoff == .distantPast)
        #expect(withDate.entriesCutoff == sent)
    }

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()
    private let submissionMonth = YearMonth(year: 2026, month: 6)
    private let submissionNow = Date(timeIntervalSince1970: 1_800_000_000)

    /// Submits June through the real service with one 1-hour entry.
    private func submitJune(replacing existing: SubmittedReport?, in context: ModelContext) throws -> SubmittedReport {
        let entry = Entry(
            date: calendar.date(from: DateComponents(year: 2026, month: 6, day: 5, hour: 12))!,
            duration: 3_600,
            tracker: nil
        )
        let lines = ReportingLineCalculator.lines(from: [entry], calendar: calendar)
        let results = ReportingLineCalculator.compute(lines, rules: ["": .up])
        let summary = MonthlyReportBuilder.summaries(from: [entry], calendar: calendar).first
        return try ReportSubmissionService(context: context, calendar: calendar)
            .submit(results, summary: summary, for: submissionMonth, replacing: existing, at: submissionNow)
    }

    @Test
    func submittingWritesSentOrigin() throws {
        let container = try InMemoryModelContainer.make()
        let context = container.mainContext

        let report = try submitJune(replacing: nil, in: context)

        #expect(report.originRaw == "sent")
        #expect(report.origin == .sent)
    }

    @Test
    func submittingOverAHandEnteredReportMakesItSent() throws {
        let container = try InMemoryModelContainer.make()
        let context = container.mainContext
        let existing = SubmittedReport(
            year: 2026, month: 6, firstSubmittedAt: sent, submittedAt: sent, entriesClosedAt: sent
        )
        existing.originRaw = ReportOrigin.handEntered.rawValue
        context.insert(existing)

        let report = try submitJune(replacing: existing, in: context)

        #expect(report === existing)
        #expect(report.origin == .sent)
        #expect(!report.isHandEntered)
    }

    @Test
    func originReadsSentForMissingAndUnknownRawValues() {
        let missing = SubmittedReport(year: 2026, month: 6, submittedAt: sent)
        let unknown = SubmittedReport(year: 2026, month: 6, submittedAt: sent)
        unknown.originRaw = "somethingNew"
        let handEntered = SubmittedReport(year: 2026, month: 6, submittedAt: sent)
        handEntered.originRaw = "handEntered"

        #expect(missing.origin == .sent)
        #expect(unknown.origin == .sent)
        #expect(handEntered.origin == .handEntered)
        #expect(handEntered.isHandEntered)
        #expect(!missing.isHandEntered)
    }

    @Test
    func placeholderIsNeverHandEntered() {
        let placeholder = SubmittedReport(year: 2026, month: 6)
        placeholder.originRaw = "handEntered"

        #expect(placeholder.origin == .handEntered)
        #expect(!placeholder.isHandEntered)
    }
}
