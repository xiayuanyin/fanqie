import AppKit
import FanqieCore
import SwiftUI

final class ReminderPanelController {
    private var panel: NSPanel?

    func present(
        completedPhase: TimerPhase,
        onExtend: @escaping () -> Void,
        onStartRest: @escaping () -> Void,
        onStartNextFocus: @escaping () -> Void
    ) {
        dismiss()

        let content = CompletionReminderView(
            completedPhase: completedPhase,
            onExtend: { [weak self] in
                self?.dismiss()
                onExtend()
            },
            onStartRest: { [weak self] in
                self?.dismiss()
                onStartRest()
            },
            onStartNextFocus: { [weak self] in
                self?.dismiss()
                onStartNextFocus()
            }
        )

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 270),
            styleMask: [.titled, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.title = completedPhase == .focus ? "番茄时间完成" : "休息结束"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.animationBehavior = .alertPanel
        panel.contentViewController = NSHostingController(rootView: content)
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.center()

        self.panel = panel
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        panel.orderFrontRegardless()
    }

    func dismiss() {
        panel?.orderOut(nil)
        panel?.contentViewController = nil
        panel = nil
    }

    @discardableResult
    func bringToFront() -> Bool {
        guard let panel else { return false }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        panel.orderFrontRegardless()
        return true
    }
}

private struct CompletionReminderView: View {
    let completedPhase: TimerPhase
    let onExtend: () -> Void
    let onStartRest: () -> Void
    let onStartNextFocus: () -> Void

    private var accent: Color {
        completedPhase == .focus ? Color(red: 0.88, green: 0.23, blue: 0.20) : Color(red: 0.08, green: 0.55, blue: 0.49)
    }

    var body: some View {
        VStack(spacing: 22) {
            ZStack {
                Circle()
                    .fill(accent.opacity(0.14))
                    .frame(width: 64, height: 64)
                Image(systemName: completedPhase == .focus ? "checkmark" : "cup.and.saucer.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(accent)
            }

            VStack(spacing: 6) {
                Text(completedPhase == .focus ? "这一轮完成了" : "休息结束")
                    .font(.system(size: 24, weight: .semibold))
                Text(completedPhase == .focus ? "选择接下来的节奏" : "准备好开始下一轮")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                Button(action: onExtend) {
                    Label("加 5 分钟", systemImage: "plus")
                }
                .buttonStyle(.bordered)

                if completedPhase == .focus {
                    Button(action: onStartRest) {
                        Label("开始休息", systemImage: "cup.and.saucer.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.08, green: 0.55, blue: 0.49))
                }

                Button(action: onStartNextFocus) {
                    Label("下一轮", systemImage: "forward.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.88, green: 0.23, blue: 0.20))
                .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
        }
        .padding(28)
        .frame(width: 400, height: 270)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}
