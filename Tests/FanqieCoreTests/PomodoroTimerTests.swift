import Foundation
import Testing
@testable import FanqieCore

struct PomodoroTimerTests {
    private let start = Date(timeIntervalSince1970: 1_000)

    @Test func startsFocusForRequestedDuration() {
        var timer = PomodoroTimer()

        timer.start(.focus, duration: 25 * 60, at: start)

        #expect(timer.runningPhase == .focus)
        #expect(timer.remaining(at: start) == 25 * 60)
        #expect(timer.progress(at: start) == 0)
    }

    @Test func onlyCompletesAtDeadline() {
        var timer = PomodoroTimer()
        timer.start(.focus, duration: 60, at: start)

        #expect(timer.tick(at: start.addingTimeInterval(59)) == nil)
        #expect(timer.tick(at: start.addingTimeInterval(60)) == .focus)
        #expect(timer.completedPhase == .focus)
    }

    @Test func extensionContinuesCompletedPhase() {
        var timer = PomodoroTimer()
        timer.start(.rest, duration: 60, at: start)
        timer.tick(at: start.addingTimeInterval(60))

        timer.extend(by: 5 * 60, at: start.addingTimeInterval(90))

        #expect(timer.runningPhase == .rest)
        #expect(timer.remaining(at: start.addingTimeInterval(90)) == 5 * 60)
    }

    @Test func stopReturnsToIdle() {
        var timer = PomodoroTimer()
        timer.start(.focus, duration: 60, at: start)

        timer.stop()

        #expect(timer.isIdle)
        #expect(timer.remaining(at: start) == 0)
    }

    @Test func progressIsClamped() {
        var timer = PomodoroTimer()
        timer.start(.focus, duration: 100, at: start)

        #expect(timer.progress(at: start.addingTimeInterval(-10)) == 0)
        #expect(timer.progress(at: start.addingTimeInterval(40)) == 0.4)
        #expect(timer.progress(at: start.addingTimeInterval(110)) == 1)
    }
}
