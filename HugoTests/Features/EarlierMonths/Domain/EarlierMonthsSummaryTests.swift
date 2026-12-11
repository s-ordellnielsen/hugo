import Testing

@testable import Hugo

struct EarlierMonthsSummaryTests {
    private let september = YearMonth(year: 2026, month: 9)
    private let october = YearMonth(year: 2026, month: 10)

    @Test
    func anEmptySourceHoldsNothing() {
        let summary = EarlierMonthsSummary(source: EarlierMonthsSource())

        #expect(summary.months == 0)
        #expect(summary.hours == 0)
        #expect(summary.isEmpty)
    }

    @Test
    func handEnteredMonthsCountTheirMonthsAndHours() {
        var source = EarlierMonthsSource()
        source.handEntered = [
            september: ["": 50, "credit-1": 5],
            october: ["": 40],
        ]

        let summary = EarlierMonthsSummary(source: source)

        #expect(summary.months == 2)
        #expect(summary.hours == 95)
        #expect(!summary.isEmpty)
    }
}
