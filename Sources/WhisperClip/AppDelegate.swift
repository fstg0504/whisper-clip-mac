import AppKit
import UserNotifications

/// 菜单栏主控制器，串联快捷键、录音、转写和剪切板流程。
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private lazy var recorder = AudioRecorder()
    private lazy var transcriber = WhisperTranscriber()
    private var hotKeyManager: HotKeyManager?
    private var isProcessing = false

    /// 应用启动后初始化菜单、通知权限和全局快捷键。
    func applicationDidFinishLaunching(_ notification: Notification) {
        configureStatusItem()
        requestNotificationPermission()
        hotKeyManager = HotKeyManager { [weak self] in
            self?.toggleRecording()
        }
        showNotification(title: "WhisperClip 已启动", body: "按 Option + Space 开始或结束录音。")
    }

    /// 创建菜单栏按钮和基础菜单项。
    private func configureStatusItem() {
        statusItem.button?.title = "🎙"
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "开始/结束录音", action: #selector(toggleRecordingFromMenu), keyEquivalent: "r"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "退出", action: #selector(quit), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    /// 申请系统通知权限，用于提示识别完成或失败。
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// 菜单项入口，复用全局快捷键的录音切换逻辑。
    @objc private func toggleRecordingFromMenu() {
        toggleRecording()
    }

    /// 退出菜单栏应用。
    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    /// 根据当前状态开始录音或结束录音并进入本地转写流程。
    private func toggleRecording() {
        guard !isProcessing else { return }

        if recorder.isRecording {
            finishRecordingAndTranscribe()
        } else {
            startRecording()
        }
    }

    /// 开始录制 16k 单声道 WAV，优先使用系统当前默认输入设备。
    private func startRecording() {
        do {
            try recorder.start()
            statusItem.button?.title = "🔴"
            showNotification(title: "开始录音", body: "再按 Option + Space 结束。")
        } catch {
            statusItem.button?.title = "🎙"
            showNotification(title: "录音失败", body: error.localizedDescription)
        }
    }

    /// 停止录音后调用 whisper.cpp，并把识别结果放入剪切板。
    private func finishRecordingAndTranscribe() {
        guard let audioURL = recorder.stop() else { return }
        isProcessing = true
        statusItem.button?.title = "…"

        Task { [weak self] in
            guard let self else { return }
            do {
                let text = try await transcriber.transcribe(audioURL: audioURL)
                ClipboardWriter.copy(text)
                await MainActor.run {
                    self.statusItem.button?.title = "🎙"
                    self.isProcessing = false
                    self.showNotification(title: "已复制到剪切板", body: text.isEmpty ? "没有识别到文字。" : text)
                }
            } catch {
                await MainActor.run {
                    self.statusItem.button?.title = "🎙"
                    self.isProcessing = false
                    self.showNotification(title: "转写失败", body: error.localizedDescription)
                }
            }
        }
    }

    /// 发送用户可见通知，便于后台运行时确认状态。
    private func showNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
