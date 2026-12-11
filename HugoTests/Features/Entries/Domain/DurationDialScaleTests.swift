import Foundation
import Testing

@testable import Hugo

struct DurationDialScaleTests {
    private let day: TimeInterval = 24 * 3600
    private var scale: DurationDialScale { DurationDialScale(maxDuration: day, coarseSpacing: 10, fineSpacing: 32) }

    @Test func pointsPerMinuteForEachScale() {
        #expect(scale.maxMinutes == 1440)
        #expect(scale.coarsePointsPerMinute == 2)
        #expect(scale.pointsPerMinute(isZoomed: false) == 2)
        #expect(scale.pointsPerMinute(isZoomed: true) == 32)
        #expect(scale.stepMinutes(isZoomed: false) == 5)
        #expect(scale.stepMinutes(isZoomed: true) == 1)
        #expect(scale.coarseLength == 2880)
    }

    @Test func pointsPerMinuteInterpolatesGeometricallyAndClamps() {
        #expect(scale.pointsPerMinute(zoom: 0) == 2)
        #expect(scale.pointsPerMinute(zoom: 1) == 32)
        #expect(scale.pointsPerMinute(zoom: 0.5) == 8)
        // A bounce may overshoot by up to half a step either way.
        #expect(scale.pointsPerMinute(zoom: 1.5) == 128)
        #expect(scale.pointsPerMinute(zoom: 3) == 128)
        #expect(scale.pointsPerMinute(zoom: -0.5) == 0.5)
        #expect(scale.pointsPerMinute(zoom: -1) == 0.5)
    }

    @Test func anchorKeepsItsMinutesAtItsOffset() {
        let anchor = DurationDialScale.Anchor(offset: 70, minutes: 35)
        #expect(anchor.needleMinutes(at: 70, pointsPerMinute: 2) == 35)
        #expect(anchor.needleMinutes(at: 70, pointsPerMinute: 32) == 35)
        #expect(anchor.needleMinutes(at: 102, pointsPerMinute: 32) == 36)
        #expect(anchor.needleMinutes(at: 50, pointsPerMinute: 2) == 25)
    }

    @Test func selectedMinuteRoundsToTheStepAndClamps() {
        let anchor = DurationDialScale.Anchor(offset: 0, minutes: 97)
        // A typed 97 minutes rounds to the nearest 5 once the coarse dial moves.
        #expect(anchor.selectedMinute(at: -1, pointsPerMinute: 2, stepMinutes: 5, maxMinutes: 1440) == 95)
        #expect(anchor.selectedMinute(at: 2, pointsPerMinute: 2, stepMinutes: 5, maxMinutes: 1440) == 100)
        #expect(anchor.selectedMinute(at: 16, pointsPerMinute: 32, stepMinutes: 1, maxMinutes: 1440) == 98)
        #expect(anchor.selectedMinute(at: -1000, pointsPerMinute: 2, stepMinutes: 5, maxMinutes: 1440) == 0)
        #expect(anchor.selectedMinute(at: 9000, pointsPerMinute: 2, stepMinutes: 5, maxMinutes: 1440) == 1440)
    }

    @Test func snappedOffsetLandsOnTheSelectedMinute() {
        let anchor = DurationDialScale.Anchor(offset: 70, minutes: 35)
        // 79 is 35.28 minutes zoomed in, so a zoomed scroll settles back on 35.
        #expect(anchor.snappedOffset(79, pointsPerMinute: 32, stepMinutes: 1, maxMinutes: 1440) == 70)
        // 87 is 35.53 minutes, so it settles on 36.
        #expect(anchor.snappedOffset(87, pointsPerMinute: 32, stepMinutes: 1, maxMinutes: 1440) == 102)
        // Zoomed out, 76 is 38 minutes and settles on 40.
        #expect(anchor.snappedOffset(76, pointsPerMinute: 2, stepMinutes: 5, maxMinutes: 1440) == 80)
        // Past the start it settles on 0.
        #expect(anchor.snappedOffset(-500, pointsPerMinute: 2, stepMinutes: 5, maxMinutes: 1440) == 0)
    }

    @Test func hoursAndQuartersPullHarderTheLongerTheGlide() {
        // Without a glide only the nearest tick counts.
        #expect(DurationDialScale.pulledMinute(landing: 62, glideMinutes: 0) == 60)
        #expect(DurationDialScale.pulledMinute(landing: 63, glideMinutes: 0) == nil)
        // A 45-minute glide: hours reach 9.375 minutes, quarters 5.
        #expect(DurationDialScale.pulledMinute(landing: 69, glideMinutes: 45) == 60)
        #expect(DurationDialScale.pulledMinute(landing: 71, glideMinutes: 45) == 75)
        #expect(DurationDialScale.pulledMinute(landing: 81, glideMinutes: 45) == nil)
        // A 90-minute glide: hours reach 16.25 minutes, quarters cover the rest.
        #expect(DurationDialScale.pulledMinute(landing: 76, glideMinutes: 90) == 60)
        #expect(DurationDialScale.pulledMinute(landing: 82, glideMinutes: 90) == 75)
        // A very quick flick always stops on a whole hour.
        #expect(DurationDialScale.pulledMinute(landing: 89, glideMinutes: 180) == 60)
        #expect(DurationDialScale.pulledMinute(landing: 91, glideMinutes: 500) == 120)
    }

    @Test func aFlickSettlesOnThePullingMinute() {
        let anchor = DurationDialScale.Anchor(offset: 0, minutes: 0)
        // A flick from 0 that would stop at 127 minutes settles on 2 hours.
        #expect(anchor.snappedOffset(127, from: 0, pointsPerMinute: 1, stepMinutes: 5, maxMinutes: 1440) == 120)
        // The same landing without a glide settles on the nearest tick.
        #expect(anchor.snappedOffset(127, from: 127, pointsPerMinute: 1, stepMinutes: 5, maxMinutes: 1440) == 125)
        // Zoomed in, nothing pulls.
        #expect(anchor.snappedOffset(127, from: 0, pointsPerMinute: 1, stepMinutes: 1, maxMinutes: 1440) == 127)
        // A pull past the maximum stops at the maximum.
        #expect(anchor.snappedOffset(1434, from: 0, pointsPerMinute: 1, stepMinutes: 5, maxMinutes: 1430) == 1430)
    }

    @Test func reanchoringKeepsTheNeedleWhenTheScaleChanges() {
        // A zoomed drag moved 160 pt from minute 35, which is 5 minutes.
        let zoomed = DurationDialScale.Anchor(offset: 70, minutes: 35)
        let minutes = zoomed.needleMinutes(at: 230, pointsPerMinute: 32)
        #expect(minutes == 40)
        // Zooming out anchors there, so the coarse needle shows the same minute.
        let coarse = DurationDialScale.Anchor(offset: 230, minutes: minutes)
        #expect(coarse.needleMinutes(at: 230, pointsPerMinute: 2) == 40)
        #expect(coarse.selectedMinute(at: 230, pointsPerMinute: 2, stepMinutes: 5, maxMinutes: 1440) == 40)
    }

    @Test func centeredOffsetAndConversions() {
        #expect(scale.centeredOffset(forMinutes: 0) == 0)
        #expect(scale.centeredOffset(forMinutes: 90) == 180)
        #expect(scale.minutes(for: 90 * 60) == 90)
        #expect(scale.minutes(for: -60) == 0)
        #expect(scale.minutes(for: day * 2) == 1440)
        #expect(scale.duration(forMinutes: 37) == 37 * 60)
        #expect(scale.duration(forMinutes: -4) == 0)
        #expect(scale.duration(forMinutes: 5000) == day)
    }

    @Test func rubberBandResistsPastTheEnds() {
        // Inside the day nothing changes.
        #expect(scale.rubberBandedMinutes(90, pointsPerMinute: 2, limit: 200) == 90)
        // 50 minutes before 0 is 100 pt, drawn as 43.1 pt, so 21.6 minutes.
        let before = scale.rubberBandedMinutes(-50, pointsPerMinute: 2, limit: 200)
        #expect(abs(before - -21.57) < 0.01)
        // Past the end it mirrors, and it never passes the limit.
        let after = scale.rubberBandedMinutes(1440 + 50, pointsPerMinute: 2, limit: 200)
        #expect(abs(after - (1440 + 21.57)) < 0.01)
        #expect(scale.rubberBandedMinutes(-100_000, pointsPerMinute: 2, limit: 200) > -100)
    }

    @Test func tickKindsByMinute() {
        #expect(scale.tickKind(forMinute: 0) == .hour)
        #expect(scale.tickKind(forMinute: 120) == .hour)
        #expect(scale.tickKind(forMinute: 15) == .quarter)
        #expect(scale.tickKind(forMinute: 45) == .quarter)
        #expect(scale.tickKind(forMinute: 50) == .minor)
        #expect(scale.tickKind(forMinute: 51) == .fine)
    }
}
