import AppKit
import CoreGraphics
import Foundation

struct SystemAvailability: Equatable {
    var systemAwake = true
    var displaysAwake = true
    var sessionActive = true
    var screenLocked = false

    var allowsKeyboardStart: Bool {
        systemAwake && displaysAwake && sessionActive && !screenLocked
    }
}

enum SystemAvailabilityEvent: String {
    case systemWillSleep = "system_will_sleep"
    case systemDidWake = "system_did_wake"
    case displaysDidSleep = "displays_did_sleep"
    case displaysDidWake = "displays_did_wake"
    case sessionDidResign = "session_did_resign"
    case sessionDidBecomeActive = "session_did_become_active"
    case screenDidLock = "screen_did_lock"
    case screenDidUnlock = "screen_did_unlock"
}

final class SystemAvailabilityMonitor {
    var onChange: ((SystemAvailability, SystemAvailabilityEvent) -> Void)?
    private(set) var availability: SystemAvailability

    private var workspaceObservers: [NSObjectProtocol] = []
    private var distributedObservers: [NSObjectProtocol] = []

    init() {
        let initiallyLocked = Self.currentScreenLocked() ?? false
        availability = SystemAvailability(screenLocked: initiallyLocked)
    }

    func refreshScreenLockState() -> SystemAvailability {
        if let locked = Self.currentScreenLocked() {
            availability.screenLocked = locked
        }
        return availability
    }

    func start() {
        guard workspaceObservers.isEmpty, distributedObservers.isEmpty else { return }

        let workspaceCenter = NSWorkspace.shared.notificationCenter
        observe(workspaceCenter, name: NSWorkspace.willSleepNotification) { state in
            state.systemAwake = false
        } event: { .systemWillSleep }
        observe(workspaceCenter, name: NSWorkspace.didWakeNotification) { state in
            state.systemAwake = true
        } event: { .systemDidWake }
        observe(workspaceCenter, name: NSWorkspace.screensDidSleepNotification) { state in
            state.displaysAwake = false
        } event: { .displaysDidSleep }
        observe(workspaceCenter, name: NSWorkspace.screensDidWakeNotification) { state in
            state.displaysAwake = true
        } event: { .displaysDidWake }
        observe(workspaceCenter, name: NSWorkspace.sessionDidResignActiveNotification) { state in
            state.sessionActive = false
        } event: { .sessionDidResign }
        observe(workspaceCenter, name: NSWorkspace.sessionDidBecomeActiveNotification) { state in
            state.sessionActive = true
        } event: { .sessionDidBecomeActive }

        // AppKit has no public lock notification. These distributed names have
        // remained stable across macOS releases; session notifications above are
        // the conservative fallback for fast user switching.
        let distributedCenter = DistributedNotificationCenter.default()
        observeDistributed(
            distributedCenter,
            name: Notification.Name("com.apple.screenIsLocked"),
            locked: true,
            event: .screenDidLock
        )
        observeDistributed(
            distributedCenter,
            name: Notification.Name("com.apple.screenIsUnlocked"),
            locked: false,
            event: .screenDidUnlock
        )
    }

    func stop() {
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        workspaceObservers.forEach(workspaceCenter.removeObserver)
        workspaceObservers.removeAll()

        let distributedCenter = DistributedNotificationCenter.default()
        distributedObservers.forEach(distributedCenter.removeObserver)
        distributedObservers.removeAll()
    }

    private func observe(
        _ center: NotificationCenter,
        name: Notification.Name,
        update: @escaping (inout SystemAvailability) -> Void,
        event: @escaping () -> SystemAvailabilityEvent
    ) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            update(&self.availability)
            self.onChange?(self.availability, event())
        }
        workspaceObservers.append(token)
    }

    private func observeDistributed(
        _ center: DistributedNotificationCenter,
        name: Notification.Name,
        locked: Bool,
        event: SystemAvailabilityEvent
    ) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.availability.screenLocked = locked
            self.onChange?(self.availability, event)
        }
        distributedObservers.append(token)
    }

    private static func currentScreenLocked() -> Bool? {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        return session?["CGSSessionScreenIsLocked"] as? Bool
    }

    deinit {
        stop()
    }
}
