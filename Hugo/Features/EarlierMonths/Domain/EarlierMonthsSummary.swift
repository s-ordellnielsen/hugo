/// How much a theocratic year already holds in hand-entered reports, for the card that opens the editor.
nonisolated struct EarlierMonthsSummary: Equatable, Sendable {
    let months: Int
    let hours: Int

    init(source: EarlierMonthsSource) {
        months = source.handEntered.values.filter { $0.values.contains { $0 > 0 } }.count
        hours = source.handEntered.values.reduce(0) { $0 + $1.values.reduce(0, +) }
    }

    var isEmpty: Bool { months == 0 }
}
