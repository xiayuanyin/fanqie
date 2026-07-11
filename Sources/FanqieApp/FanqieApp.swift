import AppKit
import SwiftUI

@main
struct FanqieApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var controller = AppController()

    var body: some Scene {
        Window("番茄", id: "main") {
            MainView(controller: controller)
        }
        .defaultPosition(.center)
        .windowResizability(.contentSize)

        MenuBarExtra {
            MenuBarView(controller: controller)
                .onAppear {
                    controller.start()
                }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: controller.trayIconName)
                if !controller.compactRemainingText.isEmpty {
                    Text(controller.compactRemainingText)
                        .monospacedDigit()
                }
            }
            .onAppear {
                controller.start()
            }
        }
        .menuBarExtraStyle(.menu)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
