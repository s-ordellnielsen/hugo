import Foundation
import Testing

@testable import Hugo

struct TypedDurationTests {
    private let day: TimeInterval = 24 * 3600

    private func typed(_ text: String) -> TimeInterval {
        TypedDuration(maxDuration: day, digits: text).duration
    }

    @Test func digitsFillFromTheRight() {
        #expect(typed("") == 0)
        #expect(typed("2") == 2 * 60)
        #expect(typed("45") == 45 * 60)
        #expect(typed("130") == 90 * 60)
        #expect(typed("1230") == 12 * 3600 + 30 * 60)
    }

    @Test func minutesOverFiftyNineCarry() {
        #expect(typed("90") == 90 * 60)
        #expect(typed("199") == 2 * 3600 + 39 * 60)
    }

    @Test func nonDigitsAreIgnored() {
        #expect(typed("1:30") == 90 * 60)
        #expect(typed("a1b3c0") == 90 * 60)
    }

    @Test func leadingZerosAndExtraDigitsAreDropped() {
        #expect(TypedDuration(maxDuration: day, digits: "0045").digits == "45")
        #expect(TypedDuration(maxDuration: day, digits: "12345").digits == "1234")
    }

    @Test func resultIsClampedToTheMaximum() {
        #expect(typed("9999") == day)
        #expect(typed("2430") == day)
    }

    @Test func backspaceShiftsDigitsRight() {
        var typed = TypedDuration(maxDuration: day, digits: "1300")
        #expect(typed.duration == 13 * 3600)
        typed.replaceDigits(with: "130")
        #expect(typed.duration == 90 * 60)
        typed.replaceDigits(with: "13")
        #expect(typed.duration == 13 * 60)
        typed.replaceDigits(with: "")
        #expect(typed.duration == 0)
    }

    @Test func typedValuesAreNotSnapped() {
        #expect(typed("140") == 100 * 60)
    }
}
