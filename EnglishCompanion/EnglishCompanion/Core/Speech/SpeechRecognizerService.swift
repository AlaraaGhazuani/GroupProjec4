import AVFoundation
import Foundation
import Speech

/// التسجيل من الميكروفون وتحويل الكلام الإنجليزي إلى نص
/// باستخدام Speech Framework و AVAudioEngine.
@MainActor
@Observable
final class SpeechRecognizerService {

    enum State: Equatable {
        case idle
        case recording
        case processing
        case failed(AppError)
    }

    private(set) var state: State = .idle
    /// النص المُتعرَّف عليه حتى الآن (يتحدث أثناء الكلام).
    private(set) var transcript: String = ""
    /// مستوى الصوت من 0 إلى 1 لرسم الموجة.
    private(set) var audioLevel: Double = 0
    private(set) var isFinal: Bool = false

    private let audioEngine = AVAudioEngine()
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    var isRecording: Bool { state == .recording }

    var isAvailable: Bool {
        recognizer?.isAvailable == true
    }

    // MARK: الأذونات

    /// يطلب إذن الميكروفون وإذن التعرّف على الكلام معًا.
    /// تُستدعى فقط بعد شرح الفائدة للمستخدم داخل الواجهة.
    func requestPermissions() async -> Result<Void, AppError> {
        let speechStatus = await withCheckedContinuation {
            (continuation: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard speechStatus == .authorized else {
            return .failure(.speechPermissionDenied)
        }

        let micGranted = await withCheckedContinuation {
            (continuation: CheckedContinuation<Bool, Never>) in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        guard micGranted else {
            return .failure(.microphonePermissionDenied)
        }
        return .success(())
    }

    var hasAllPermissions: Bool {
        SFSpeechRecognizer.authorizationStatus() == .authorized &&
        AVAudioApplication.shared.recordPermission == .granted
    }

    // MARK: التسجيل

    func startRecording() async {
        guard state != .recording else { return }

        transcript = ""
        isFinal = false
        audioLevel = 0

        if !hasAllPermissions {
            let result = await requestPermissions()
            if case .failure(let error) = result {
                state = .failed(error)
                return
            }
        }

        guard let recognizer, recognizer.isAvailable else {
            state = .failed(.speechUnavailable)
            return
        }

        do {
            try AudioSessionManager.activateForRecording()
        } catch {
            state = .failed(AppError.wrap(error))
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        // نُبقي المعالجة على الجهاز متى أمكن للحفاظ على الخصوصية.
        request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
        recognitionRequest = request

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0 else {
            state = .failed(.audioEngineFailure("تعذّر الوصول إلى الميكروفون."))
            return
        }

        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
            request.append(buffer)
            let level = Self.meterLevel(of: buffer)
            Task { @MainActor [weak self] in
                self?.audioLevel = level
            }
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            inputNode.removeTap(onBus: 0)
            state = .failed(.audioEngineFailure(error.localizedDescription))
            return
        }

        state = .recording

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let result {
                    self.transcript = result.bestTranscription.formattedString
                    self.isFinal = result.isFinal
                    if result.isFinal {
                        self.finishRecording()
                    }
                }
                if error != nil, self.state == .recording {
                    // انتهاء الجلسة بخطأ: نُبقي أي نص التُقط قبل الخطأ.
                    self.finishRecording()
                }
            }
        }
    }

    /// يوقف التسجيل ويعيد النص النهائي.
    @discardableResult
    func stopRecording() -> String {
        finishRecording()
        return transcript
    }

    func cancel() {
        finishRecording()
        transcript = ""
        state = .idle
    }

    func clearError() {
        if case .failed = state { state = .idle }
    }

    private func finishRecording() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
        audioLevel = 0
        AudioSessionManager.deactivate()
        if state == .recording {
            state = transcript.isEmpty ? .idle : .processing
        }
    }

    /// ينهي حالة المعالجة بعد استهلاك النص.
    func markIdle() {
        state = .idle
    }

    /// يحسب مستوى الصوت (RMS) من المخزن الصوتي — يعمل على خيط الصوت.
    private nonisolated static func meterLevel(of buffer: AVAudioPCMBuffer) -> Double {
        guard let channelData = buffer.floatChannelData?[0] else { return 0 }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return 0 }

        var sum: Float = 0
        // نأخذ عينة كل 4 إطارات لتقليل الحمل على خيط الصوت.
        var index = 0
        var counted = 0
        while index < frameLength {
            let value = channelData[index]
            sum += value * value
            counted += 1
            index += 4
        }
        guard counted > 0 else { return 0 }
        let rms = sqrt(sum / Float(counted))
        // تحويل خطي مبسّط إلى نطاق 0...1 مناسب للعرض.
        let scaled = min(1.0, max(0.0, Double(rms) * 12))
        return scaled
    }
}
