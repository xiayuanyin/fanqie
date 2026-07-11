import AppKit
import FanqieCore
import SwiftUI

struct MenuBarView: View {
    @ObservedObject var controller: AppController
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text(controller.pomodoro.runningPhase == nil ? controller.phaseTitle : "\(controller.phaseTitle)  \(controller.compactRemainingText)")
            .font(.headline)

        Divider()

        if controller.pomodoro.isIdle {
            Button {
                controller.startFocus(source: "menu_bar")
            } label: {
                Label("开始番茄", systemImage: "play.fill")
            }
        } else if controller.pomodoro.runningPhase != nil {
            Button(role: .destructive) {
                controller.stopCurrent(source: "menu_bar")
            } label: {
                Label("结束当前计时", systemImage: "stop.fill")
            }
        } else if let completed = controller.pomodoro.completedPhase {
            Button {
                controller.extendCurrent(source: "menu_bar")
            } label: {
                Label("加 5 分钟", systemImage: "plus")
            }

            if completed == .focus {
                Button {
                    controller.startRest(source: "menu_bar")
                } label: {
                    Label("开始休息", systemImage: "cup.and.saucer.fill")
                }
            }

            Button {
                controller.startNextFocus(source: "menu_bar")
            } label: {
                Label("开始下一轮", systemImage: "forward.fill")
            }

            Button(role: .destructive) {
                controller.stopCurrent(source: "menu_bar")
            } label: {
                Label("结束", systemImage: "stop.fill")
            }
        }

        Divider()

        Button {
            showMainWindow()
        } label: {
            Label("打开番茄", systemImage: "macwindow")
        }

        Button {
            controller.revealLog()
        } label: {
            Label("查看日志", systemImage: "doc.text")
        }
        .disabled(controller.logFileURL == nil)

        Divider()

        Button {
            controller.quit()
        } label: {
            Label("退出番茄", systemImage: "power")
        }
    }

    private func showMainWindow() {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.async {
            if let window = NSApp.windows.first(where: { $0.title == "番茄" }) {
                window.makeKeyAndOrderFront(nil)
            }
        }
    }
}
