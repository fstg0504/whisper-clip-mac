import AppKit

/// 菜单栏应用入口，负责创建 macOS 应用生命周期。
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
