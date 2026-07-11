import AppKit
import FanqieCore
import SwiftUI

struct MainView: View {
    @ObservedObject var controller: AppController

    private var accent: Color {
        controller.accentColorName == "rest"
            ? Color(red: 0.08, green: 0.55, blue: 0.49)
            : Color(red: 0.88, green: 0.23, blue: 0.20)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            ScrollView {
                VStack(spacing: 18) {
                    timerFace
                    timerActions
                    durationSettings
                    automationStatus
                    footer
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 20)
            }
        }
        .frame(width: 440, height: 650)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            controller.start()
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(red: 0.88, green: 0.23, blue: 0.20))
                    .frame(width: 36, height: 36)
                Image(systemName: "timer")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text("番茄")
                    .font(.system(size: 17, weight: .semibold))
                Text(controller.phaseTitle)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 6) {
                Circle()
                    .fill(controller.pomodoro.runningPhase == nil ? Color.secondary : accent)
                    .frame(width: 7, height: 7)
                Text(controller.statusText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    private var timerFace: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: 10)

            Circle()
                .trim(from: 0, to: max(0.008, controller.progress))
                .stroke(
                    accent,
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.2), value: controller.progress)

            VStack(spacing: 7) {
                Image(systemName: controller.pomodoro.runningPhase == .rest ? "cup.and.saucer.fill" : "scope")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(accent)
                Text(controller.remainingText)
                    .font(.system(size: 52, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Text(controller.phaseTitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 220, height: 220)
        .padding(.top, 2)
    }

    @ViewBuilder
    private var timerActions: some View {
        if controller.pomodoro.isIdle {
            Button {
                controller.startFocus()
            } label: {
                Label("开始番茄", systemImage: "play.fill")
                    .frame(minWidth: 150)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(accent)
        } else if controller.pomodoro.runningPhase != nil {
            Button(role: .destructive) {
                controller.stopCurrent()
            } label: {
                Label("结束计时", systemImage: "stop.fill")
                    .frame(minWidth: 150)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        } else {
            HStack(spacing: 10) {
                Button {
                    controller.showCompletionReminder()
                } label: {
                    Label("显示提醒", systemImage: "macwindow.on.rectangle")
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)

                Button(role: .destructive) {
                    controller.stopCurrent()
                } label: {
                    Image(systemName: "stop.fill")
                }
                .buttonStyle(.bordered)
                .help("结束当前计时")
            }
            .controlSize(.large)
        }
    }

    private var durationSettings: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("时长")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                DurationControl(
                    title: "番茄",
                    icon: "scope",
                    value: Binding(
                        get: { controller.settings.focusMinutes },
                        set: controller.setFocusMinutes
                    ),
                    range: TimerSettings.focusRange,
                    tint: Color(red: 0.88, green: 0.23, blue: 0.20)
                )

                DurationControl(
                    title: "休息",
                    icon: "cup.and.saucer.fill",
                    value: Binding(
                        get: { controller.settings.restMinutes },
                        set: controller.setRestMinutes
                    ),
                    range: TimerSettings.restRange,
                    tint: Color(red: 0.08, green: 0.55, blue: 0.49)
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var automationStatus: some View {
        HStack(spacing: 12) {
            Image(systemName: "keyboard")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(controller.inputAccessGranted ? Color.green : Color.orange)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text("键盘感应")
                    .font(.system(size: 13, weight: .semibold))
                Text(controller.automationStatusText)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if !controller.inputAccessGranted {
                HStack(spacing: 6) {
                    Button("授权") {
                        controller.requestInputMonitoring()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.orange)

                    Button {
                        controller.openInputMonitoringSettings()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .buttonStyle(.bordered)
                    .help("打开输入监控设置")
                }
            } else if !controller.keyboardMonitorActive {
                Button {
                    controller.openInputMonitoringSettings()
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.bordered)
                .help("打开输入监控设置")
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.green)
                    .accessibilityLabel("已就绪")
            }
        }
        .padding(14)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var footer: some View {
        VStack(spacing: 8) {
            if let error = controller.logErrorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.red)
                    .lineLimit(2)
            }

            Button {
                controller.revealLog()
            } label: {
                Label("查看事件日志", systemImage: "doc.text.magnifyingglass")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .disabled(controller.logFileURL == nil)
        }
    }
}

private struct DurationControl: View {
    let title: String
    let icon: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: 13, weight: .medium))
            }

            HStack(alignment: .firstTextBaseline) {
                Text("\(value)")
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text("分钟")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                Stepper("", value: $value, in: range)
                    .labelsHidden()
                    .fixedSize()
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
