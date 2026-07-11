import Foundation

public struct TimerSettings: Equatable, Sendable {
    public static let focusRange = 5...120
    public static let restRange = 1...60

    public var focusMinutes: Int {
        didSet { focusMinutes = focusMinutes.clamped(to: Self.focusRange) }
    }

    public var restMinutes: Int {
        didSet { restMinutes = restMinutes.clamped(to: Self.restRange) }
    }

    public init(focusMinutes: Int = 25, restMinutes: Int = 5) {
        self.focusMinutes = focusMinutes.clamped(to: Self.focusRange)
        self.restMinutes = restMinutes.clamped(to: Self.restRange)
    }

    public func duration(for phase: TimerPhase) -> TimeInterval {
        let minutes = phase == .focus ? focusMinutes : restMinutes
        return TimeInterval(minutes * 60)
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
