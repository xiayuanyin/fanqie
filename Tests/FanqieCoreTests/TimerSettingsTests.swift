import Testing
@testable import FanqieCore

struct TimerSettingsTests {
    @Test func usesExpectedDefaults() {
        let settings = TimerSettings()

        #expect(settings.focusMinutes == 25)
        #expect(settings.restMinutes == 5)
    }

    @Test func clampsPersistedValues() {
        let settings = TimerSettings(focusMinutes: 300, restMinutes: 0)

        #expect(settings.focusMinutes == 120)
        #expect(settings.restMinutes == 1)
    }

    @Test func clampsValuesAfterMutation() {
        var settings = TimerSettings()

        settings.focusMinutes = 0
        settings.restMinutes = 100

        #expect(settings.focusMinutes == 5)
        #expect(settings.restMinutes == 60)
    }

    @Test func returnsDurationForEachPhase() {
        let settings = TimerSettings(focusMinutes: 30, restMinutes: 8)

        #expect(settings.duration(for: .focus) == 1_800)
        #expect(settings.duration(for: .rest) == 480)
    }
}
