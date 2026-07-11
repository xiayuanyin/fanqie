import Foundation

public enum TimerPhase: String, Codable, Equatable, Sendable {
    case focus
    case rest

    public var displayName: String {
        switch self {
        case .focus: "番茄时间"
        case .rest: "休息时间"
        }
    }
}

public enum TimerState: Equatable, Sendable {
    case idle
    case running(phase: TimerPhase, startedAt: Date, endsAt: Date)
    case awaitingAction(completedPhase: TimerPhase, completedAt: Date)
}

public struct PomodoroTimer: Equatable, Sendable {
    public private(set) var state: TimerState

    public init(state: TimerState = .idle) {
        self.state = state
    }

    public mutating func start(
        _ phase: TimerPhase,
        duration: TimeInterval,
        at date: Date = Date()
    ) {
        precondition(duration > 0)
        state = .running(
            phase: phase,
            startedAt: date,
            endsAt: date.addingTimeInterval(duration)
        )
    }

    @discardableResult
    public mutating func tick(at date: Date = Date()) -> TimerPhase? {
        guard case let .running(phase, _, endsAt) = state, date >= endsAt else {
            return nil
        }

        state = .awaitingAction(completedPhase: phase, completedAt: date)
        return phase
    }

    public mutating func extend(by duration: TimeInterval, at date: Date = Date()) {
        precondition(duration > 0)

        guard case let .awaitingAction(phase, _) = state else {
            return
        }

        start(phase, duration: duration, at: date)
    }

    public mutating func stop() {
        state = .idle
    }

    public func remaining(at date: Date = Date()) -> TimeInterval {
        guard case let .running(_, _, endsAt) = state else {
            return 0
        }
        return max(0, endsAt.timeIntervalSince(date))
    }

    public func progress(at date: Date = Date()) -> Double {
        guard case let .running(_, startedAt, endsAt) = state else {
            return 0
        }

        let duration = endsAt.timeIntervalSince(startedAt)
        guard duration > 0 else { return 1 }
        return min(1, max(0, date.timeIntervalSince(startedAt) / duration))
    }

    public var runningPhase: TimerPhase? {
        guard case let .running(phase, _, _) = state else { return nil }
        return phase
    }

    public var completedPhase: TimerPhase? {
        guard case let .awaitingAction(phase, _) = state else { return nil }
        return phase
    }

    public var isIdle: Bool {
        state == .idle
    }
}
