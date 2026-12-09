import Foundation
import Testing

@testable import Hugo

struct DurationDialScaleTests {
    private let day: TimeInterval = 24 * 3600

    @Test func invalidIntervalFallsBackToOne() {
        #expect(DurationDialScale(interval: 7, maxDuration: day, spacing: 10).interval == 1)
        #expect(DurationDialScale(interval: 15, maxDuration: day, spacing: 10).interval == 15)
    }

    @Test func stepCountFollowsInterval() {
        #expect(DurationDialScale(interval: 1, maxDuration: day, spacing: 10).stepCount == 1440)
        #expect(DurationDialScale(interval: 5, maxDuration: day, spacing: 10).stepCount == 288)
        #expect(DurationDialScale(interval: 15, maxDuration: day, spacing: 10).stepCount == 96)
    }

    @Test func offsetIsLinearInDuration() {
        let scale = DurationDialScale(interval: 5, maxDuration: day, spacing: 10)
        #expect(scale.offset(for: 0) == 0)
        #expect(scale.offset(for: 3600) == 120)
        #expect(scale.offset(for: 90 * 60) == 180)
        #expect(scale.offset(for: day * 2) == 2880)
    }

    @Test func stepRoundsAndClamps() {
        let scale = DurationDialScale(interval: 15, maxDuration: day, spacing: 10)
        #expect(scale.step(forOffset: 14) == 1)
        #expect(scale.step(forOffset: 16) == 2)
        #expect(scale.step(forOffset: -50) == 0)
        #expect(scale.step(forOffset: 99_999) == 96)
    }

    @Test func durationAndSnappedOffset() {
        let scale = DurationDialScale(interval: 15, maxDuration: day, spacing: 10)
        #expect(scale.duration(forStep: 6) == 90 * 60)
        #expect(scale.duration(forStep: 500) == day)
        #expect(scale.snappedOffset(33) == 30)
        #expect(scale.snappedOffset(36) == 40)
    }

    @Test func tickKindsAtMinuteInterval() {
        let scale = DurationDialScale(interval: 1, maxDuration: day, spacing: 10)
        #expect(scale.tickKind(forStep: 0) == .hour)
        #expect(scale.tickKind(forStep: 60) == .hour)
        #expect(scale.tickKind(forStep: 15) == .quarter)
        #expect(scale.tickKind(forStep: 45) == .quarter)
        #expect(scale.tickKind(forStep: 7) == .minor)
    }

    @Test func everyNonHourTickIsQuarterAtFifteenMinutes() {
        let scale = DurationDialScale(interval: 15, maxDuration: day, spacing: 10)
        #expect(scale.tickKind(forStep: 4) == .hour)
        #expect(scale.tickKind(forStep: 1) == .quarter)
        #expect(scale.tickKind(forStep: 2) == .quarter)
        #expect(scale.tickKind(forStep: 3) == .quarter)
    }

    @Test func fiveMinuteTicks() {
        let scale = DurationDialScale(interval: 5, maxDuration: day, spacing: 10)
        #expect(scale.tickKind(forStep: 3) == .quarter)
        #expect(scale.tickKind(forStep: 12) == .hour)
        #expect(scale.tickKind(forStep: 5) == .minor)
    }
}
