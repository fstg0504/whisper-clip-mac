import Carbon
import Foundation

/// 全局快捷键管理器，默认注册 Option + Space。
final class HotKeyManager {
    private var hotKeyRef: EventHotKeyRef?
    private let callback: () -> Void

    /// 注册 Option + Space，并安装 Carbon 事件处理器。
    init(callback: @escaping () -> Void) {
        self.callback = callback
        register()
    }

    /// 应用退出或对象释放时注销全局快捷键。
    deinit {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
    }

    /// 调用 Carbon API 注册系统级热键。
    private func register() {
        let hotKeyID = EventHotKeyID(signature: OSType(0x57434C50), id: 1)
        RegisterEventHotKey(UInt32(kVK_Space), UInt32(optionKey), hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
            guard let userData else { return noErr }
            let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
            manager.callback()
            return noErr
        }, 1, &eventType, selfPointer, nil)
    }
}
