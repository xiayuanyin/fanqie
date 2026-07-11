import AppKit
import Combine
import CoreGraphics
import FanqieCore
import Foundation

@MainActor
final class AppController: ObservableObject {
    @Published private(set) var pomodoro = PomodoroTimer()
    @Published private(set) var settings: TimerSettings
    @Published private(set) var now = Date()
    @Published private(set) var inputAccessGranted = false
    @Published private(set) var keyboardMonitorActive = false
    @Published private(set) var availability: SystemAvailability
    @Published private(set) var logErrorMessage: String?

    let logFileURL: URL?

    private let defaults: UserDefaults
    private let logger: EventLogger?
    private let keyboardMonitor = KeyboardActivityMonitor()
    private let systemMonitor = SystemAvailabilityMonitor()
    private let soundPlayer = CueSoundPlayer()
    private let reminderPanel = ReminderPanelController()

    private var ticker: Timer?
    private var notificationObservers: [NSObjectProtocol] = []
    private var hasStarted = false
    private var permissionWasChecked = false
    private var completionPresented = false
    private var keyboardStartBlockedUntil = Date.distantPast

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let focus = defaults.object(forKey: "focusMinutes") as? Int ?? 25
        let rest = defaults.object(forKey: "restMinutes") as? Int ?? 5
        settings = TimerSettings(focusMinutes: focus, restMinutes: rest)
        availability = systemMonitor.availability

        do {
            let logger = try EventLogger()
            self.logger = logger
            logFileURL = logger.fileURL
            logErrorMessage = nil
        } catch {
            logger = nil
            logFileURL = nil
            logErrorMessage = error.localizedDescription
        }
    }

    func start() {
        guard !hasStarted else { return }
        hasStarted = true

        log("app_launched", fields: [
            "focus_minutes": String(settings.focusMinutes),
            "rest_minutes": String(settings.restMinutes),
        ])

        keyboardMonitor.onKeyDown = { [weak self] in
            self?.handleKeyboardActivity()
        }
        systemMonitor.onChange = { [weak self] availability, event in
            self?.handleSystemChange(availability, event: event)
        }
        systemMonitor.start()
        refreshInputMonitoring()

        let ticker = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        ticker.tolerance = 0.1
        RunLoop.main.add(ticker, forMode: .common)
        self.ticker = ticker

        let center = NotificationCenter.default
        notificationObservers.append(
            center.addObserver(
                forName: NSApplication.didBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refreshInputMonitoring()
                }
            }
        )
        notificationObservers.append(
            center.addObserver(
                forName: NSApplication.willTerminateNotification,
                object: nil,
                queue: .main
            ) { [logger] _ in
                try? logger?.log("app_terminated")
            }
        )
    }

    func requestInputMonitoring() {
        log("input_permission_requested")
        let granted = keyboardMonitor.requestPermission()
        refreshInputMonitoring()
        if !granted && !inputAccessGranted {
            openInputMonitoringSettings()
        }
    }

    func openInputMonitoringSettings() {
        log("input_settings_opened")
        guard let url = URL(
            string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
        ) else { return }
        NSWorkspace.shared.open(url)
    }

    func startFocus(source: String = "manual") {
        guard pomodoro.runningPhase == nil else { return }
        reminderPanel.dismiss()
        completionPresented = false
        let date = Date()
        pomodoro.start(.focus, duration: settings.duration(for: .focus), at: date)
        now = date
        soundPlayer.playStart()
        log("timer_started", fields: [
            "duration_minutes": String(settings.focusMinutes),
            "phase": TimerPhase.focus.rawValue,
            "source": source,
        ])
    }

    func startRest(source: String = "completion_popup") {
        guard pomodoro.completedPhase == .focus else { return }
        if source == "completion_popup" {
            log("popup_action", fields: ["action": "start_rest", "phase": "focus"])
        }
        reminderPanel.dismiss()
        completionPresented = false
        let date = Date()
        pomodoro.start(.rest, duration: settings.duration(for: .rest), at: date)
        now = date
        soundPlayer.playStart()
        log("timer_started", fields: [
            "duration_minutes": String(settings.restMinutes),
            "phase": TimerPhase.rest.rawValue,
            "source": source,
        ])
    }

    func startNextFocus(source: String = "completion_popup") {
        guard pomodoro.runningPhase == nil else { return }
        if source == "completion_popup", let completedPhase = pomodoro.completedPhase {
            log("popup_action", fields: [
                "action": "start_next_focus",
                "phase": completedPhase.rawValue,
            ])
        }
        startFocus(source: source)
    }

    func extendCurrent(source: String = "completion_popup") {
        guard let phase = pomodoro.completedPhase else { return }
        if source == "completion_popup" {
            log("popup_action", fields: ["action": "extend", "phase": phase.rawValue])
        }
        reminderPanel.dismiss()
        completionPresented = false
        let date = Date()
        pomodoro.extend(by: 5 * 60, at: date)
        now = date
        soundPlayer.playStart()
        log("timer_extended", fields: [
            "duration_minutes": "5",
            "phase": phase.rawValue,
            "source": source,
        ])
    }

    func stopCurrent(source: String = "manual") {
        guard !pomodoro.isIdle else { return }
        let phase = pomodoro.runningPhase ?? pomodoro.completedPhase
        let wasRunning = pomodoro.runningPhase != nil
        reminderPanel.dismiss()
        completionPresented = false
        pomodoro.stop()
        now = Date()
        if wasRunning {
            soundPlayer.playEnd()
        }
        log("timer_stopped", fields: [
            "phase": phase?.rawValue ?? "unknown",
            "source": source,
        ])
    }

    func showCompletionReminder() {
        guard pomodoro.completedPhase != nil else { return }
        if reminderPanel.bringToFront() {
            log("popup_brought_to_front")
        } else {
            completionPresented = false
            presentCompletionIfPossible()
        }
    }

    func setFocusMinutes(_ minutes: Int) {
        var updated = settings
        updated.focusMinutes = minutes
        guard updated != settings else { return }
        settings = updated
        defaults.set(updated.focusMinutes, forKey: "focusMinutes")
        log("settings_changed", fields: [
            "focus_minutes": String(updated.focusMinutes),
            "rest_minutes": String(updated.restMinutes),
        ])
    }

    func setRestMinutes(_ minutes: Int) {
        var updated = settings
        updated.restMinutes = minutes
        guard updated != settings else { return }
        settings = updated
        defaults.set(updated.restMinutes, forKey: "restMinutes")
        log("settings_changed", fields: [
            "focus_minutes": String(updated.focusMinutes),
            "rest_minutes": String(updated.restMinutes),
        ])
    }

    func revealLog() {
        guard let logFileURL else { return }
        log("log_revealed")
        NSWorkspace.shared.activateFileViewerSelecting([logFileURL])
    }

    func quit() {
        log("quit_requested")
        NSApp.terminate(nil)
    }

    var phaseTitle: String {
        if let phase = pomodoro.runningPhase {
            return phase.displayName
        }
        if let phase = pomodoro.completedPhase {
            return phase == .focus ? "番茄完成" : "休息结束"
        }
        return "准备专注"
    }

    var statusText: String {
        if pomodoro.runningPhase != nil {
            return "进行中"
        }
        if pomodoro.completedPhase != nil {
            return "等待选择"
        }
        return "等待开始"
    }

    var remainingText: String {
        let seconds: Int
        if pomodoro.isIdle {
            seconds = settings.focusMinutes * 60
        } else {
            seconds = Int(ceil(pomodoro.remaining(at: now)))
        }
        return Self.format(seconds: seconds)
    }

    var compactRemainingText: String {
        guard pomodoro.runningPhase != nil else { return "" }
        return Self.format(seconds: Int(ceil(pomodoro.remaining(at: now))))
    }

    var progress: Double {
        if pomodoro.completedPhase != nil { return 1 }
        return pomodoro.progress(at: now)
    }

    var accentColorName: String {
        pomodoro.runningPhase == .rest || pomodoro.completedPhase == .rest ? "rest" : "focus"
    }

    var trayIconName: String {
        switch pomodoro.runningPhase {
        case .focus: "timer"
        case .rest: "cup.and.saucer.fill"
        case nil where pomodoro.completedPhase != nil: "exclamationmark.circle.fill"
        case nil: "timer"
        }
    }

    var automationStatusText: String {
        if !inputAccessGranted { return "请在输入监控中开启“番茄”" }
        if !keyboardMonitorActive { return "键盘监听需要重新启动" }
        if !availability.allowsKeyboardStart { return "锁屏或睡眠中" }
        return "键盘自动启动已就绪"
    }

    private func tick() {
        if !inputAccessGranted {
            refreshInputMonitoring()
        }
        guard pomodoro.runningPhase != nil else { return }
        let date = Date()
        now = date
        guard let completed = pomodoro.tick(at: date) else { return }

        completionPresented = false
        log("timer_expired", fields: ["phase": completed.rawValue])
        presentCompletionIfPossible()
    }

    private func handleKeyboardActivity() {
        guard pomodoro.isIdle else { return }

        let refreshedAvailability = systemMonitor.refreshScreenLockState()
        if refreshedAvailability != availability {
            availability = refreshedAvailability
            log("screen_lock_state_refreshed", fields: [
                "locked": String(refreshedAvailability.screenLocked),
            ])
        }

        guard
            availability.allowsKeyboardStart,
            Date() >= keyboardStartBlockedUntil
        else { return }
        startFocus(source: "keyboard")
    }

    private func handleSystemChange(
        _ availability: SystemAvailability,
        event: SystemAvailabilityEvent
    ) {
        self.availability = availability
        log(event.rawValue, fields: [
            "allows_keyboard_start": String(availability.allowsKeyboardStart),
        ])

        if [
            SystemAvailabilityEvent.systemDidWake,
            .displaysDidWake,
            .sessionDidBecomeActive,
            .screenDidUnlock,
        ].contains(event) {
            keyboardStartBlockedUntil = Date().addingTimeInterval(1)
            refreshInputMonitoring()
        }
        presentCompletionIfPossible()
    }

    private func refreshInputMonitoring() {
        let previousGranted = inputAccessGranted
        let previousActive = keyboardMonitorActive
        let granted = keyboardMonitor.hasPermission
        let active: Bool
        if granted {
            active = keyboardMonitor.start()
        } else {
            keyboardMonitor.stop()
            active = false
        }
        inputAccessGranted = granted
        keyboardMonitorActive = active

        if !permissionWasChecked || granted != previousGranted || active != previousActive {
            log("input_permission_status", fields: [
                "granted": String(granted),
                "monitor_active": String(active),
            ])
        }
        permissionWasChecked = true
    }

    private func presentCompletionIfPossible() {
        guard
            !completionPresented,
            let completedPhase = pomodoro.completedPhase,
            availability.allowsKeyboardStart
        else { return }

        completionPresented = true
        soundPlayer.playEnd()
        log("popup_presented", fields: ["phase": completedPhase.rawValue])
        reminderPanel.present(
            completedPhase: completedPhase,
            onExtend: { [weak self] in self?.extendCurrent() },
            onStartRest: { [weak self] in self?.startRest() },
            onStartNextFocus: { [weak self] in self?.startNextFocus() }
        )
    }

    private func log(_ event: String, fields: [String: String] = [:]) {
        guard let logger else { return }
        do {
            try logger.log(event, fields: fields)
        } catch {
            logErrorMessage = error.localizedDescription
        }
    }

    private static func format(seconds: Int) -> String {
        let clamped = max(0, seconds)
        return String(format: "%02d:%02d", clamped / 60, clamped % 60)
    }
}
