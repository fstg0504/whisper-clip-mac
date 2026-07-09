import AppKit

/// 剪切板写入工具，负责把识别结果交给系统粘贴板。
enum ClipboardWriter {
    /// 清空旧内容并写入最新转写文本。
    static func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
