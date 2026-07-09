import AVFoundation
import Foundation

/// 录音器，负责生成 whisper.cpp 可直接处理的 WAV 文件。
final class AudioRecorder: NSObject, AVAudioRecorderDelegate {
    private var recorder: AVAudioRecorder?
    private var currentURL: URL?

    var isRecording: Bool {
        recorder?.isRecording == true
    }

    /// 开始录音，并在临时目录创建 16kHz 单声道 PCM WAV 文件。
    func start() throws {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            break
        case .notDetermined:
            let semaphore = DispatchSemaphore(value: 0)
            var granted = false
            AVCaptureDevice.requestAccess(for: .audio) { allowed in
                granted = allowed
                semaphore.signal()
            }
            semaphore.wait()
            guard granted else { throw AudioRecorderError.microphoneDenied }
        default:
            throw AudioRecorderError.microphoneDenied
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("whisperclip-")
            .appendingPathExtension(UUID().uuidString + ".wav")

        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 16_000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false
        ]

        recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder?.delegate = self
        recorder?.prepareToRecord()
        recorder?.record()
        currentURL = url
    }

    /// 停止录音并返回音频文件路径，供后续转写使用。
    func stop() -> URL? {
        recorder?.stop()
        recorder = nil
        return currentURL
    }
}

/// 录音权限错误，避免用户没有授权时静默失败。
enum AudioRecorderError: LocalizedError {
    case microphoneDenied

    var errorDescription: String? {
        switch self {
        case .microphoneDenied:
            return "麦克风权限未授权。请到系统设置 > 隐私与安全性 > 麦克风中允许 WhisperClip。"
        }
    }
}
