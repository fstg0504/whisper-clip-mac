import Foundation

/// whisper.cpp 命令行适配器，负责把本地音频转换成文字。
final class WhisperTranscriber {
    private let fileManager = FileManager.default

    /// 调用本地 whisper-cli 转写音频，默认识别中文并关闭时间戳。
    func transcribe(audioURL: URL) async throws -> String {
        let binaryURL = try resolveWhisperBinary()
        let modelURL = try resolveModel()
        let outputBase = fileManager.temporaryDirectory
            .appendingPathComponent("whisperclip-result-")
            .appendingPathExtension(UUID().uuidString)

        let process = Process()
        process.executableURL = binaryURL
        process.arguments = [
            "-m", modelURL.path,
            "-f", audioURL.path,
            "-l", "zh",
            "-nt",
            "-otxt",
            "-of", outputBase.path
        ]

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        try process.run()
        process.waitUntilExit()

        let stdout = String(data: outputPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let stderr = String(data: errorPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""

        guard process.terminationStatus == 0 else {
            throw WhisperClipError.transcriptionFailed(stderr.isEmpty ? stdout : stderr)
        }

        let textURL = URL(fileURLWithPath: outputBase.path + ".txt")
        if fileManager.fileExists(atPath: textURL.path) {
            return try String(contentsOf: textURL, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        return stdout.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 根据环境变量或常见安装位置查找 whisper-cli。
    private func resolveWhisperBinary() throws -> URL {
        if let path = ProcessInfo.processInfo.environment["WHISPER_CPP_BIN"], fileManager.isExecutableFile(atPath: expanded(path)) {
            return URL(fileURLWithPath: expanded(path))
        }

        let candidates = [
            "/opt/homebrew/bin/whisper-cli",
            "/usr/local/bin/whisper-cli",
            "./vendor/whisper.cpp/build/bin/whisper-cli",
            "./vendor/whisper.cpp/main",
            bundleSiblingPath("vendor/whisper.cpp/build/bin/whisper-cli"),
            bundleSiblingPath("vendor/whisper.cpp/main")
        ].map(expanded)

        if let path = candidates.first(where: { fileManager.isExecutableFile(atPath: $0) }) {
            return URL(fileURLWithPath: path)
        }

        throw WhisperClipError.missingBinary
    }

    /// 根据环境变量或默认目录查找 Whisper 模型文件。
    private func resolveModel() throws -> URL {
        if let path = ProcessInfo.processInfo.environment["WHISPER_MODEL"], fileManager.fileExists(atPath: expanded(path)) {
            return URL(fileURLWithPath: expanded(path))
        }

        let candidates = [
            "~/whisper-models/ggml-small.bin",
            "~/whisper-models/ggml-base.bin",
            "./models/ggml-small.bin",
            "./models/ggml-base.bin"
        ].map(expanded)

        if let path = candidates.first(where: { fileManager.fileExists(atPath: $0) }) {
            return URL(fileURLWithPath: path)
        }

        throw WhisperClipError.missingModel
    }

    /// 展开波浪号和相对路径，保证 Process 能拿到绝对路径。
    private func expanded(_ path: String) -> String {
        let expandedPath = (path as NSString).expandingTildeInPath
        if expandedPath.hasPrefix("/") {
            return expandedPath
        }
        return URL(fileURLWithPath: fileManager.currentDirectoryPath).appendingPathComponent(expandedPath).path
    }

    /// 生成 App 所在目录的兄弟路径，支持双击 WhisperClip.app 时查找项目内 vendor 文件。
    private func bundleSiblingPath(_ relativePath: String) -> String {
        Bundle.main.bundleURL
            .deletingLastPathComponent()
            .appendingPathComponent(relativePath)
            .path
    }
}

/// 转写流程错误，提供面向用户的失败原因。
enum WhisperClipError: LocalizedError {
    case missingBinary
    case missingModel
    case transcriptionFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingBinary:
            return "找不到 whisper-cli。请运行 scripts/install-whisper.sh，或设置 WHISPER_CPP_BIN。"
        case .missingModel:
            return "找不到模型文件。请下载到 ~/whisper-models/ggml-small.bin，或设置 WHISPER_MODEL。"
        case .transcriptionFailed(let message):
            return "whisper.cpp 执行失败：\(message)"
        }
    }
}
