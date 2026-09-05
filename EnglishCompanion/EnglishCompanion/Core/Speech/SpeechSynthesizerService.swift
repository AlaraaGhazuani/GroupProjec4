import AVFoundation
import Foundation

/// نطق النصوص الإنجليزية (الكلمات، الأمثلة، أسئلة الاستماع).
@MainActor
@Observable
final class SpeechSynthesizerService: NSObject {

    private let synthesizer = AVSpeechSynthesizer()
    private(set) var isSpeaking = false
    /// معرّف آخر نص يُنطق — تستخدمه الواجهة لإظهار حالة الزر.
    private(set) var currentUtteranceID: String?

    /// سرعة النطق (0.4 = بطيء للتدريب، 0.5 = طبيعي تقريبًا).
    var rate: Float = 0.46

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// ينطق نصًا إنجليزيًا. `id` يُستخدم لتمييز الزر الذي يعمل حاليًا.
    func speak(_ text: String, id: String? = nil, slow: Bool = false) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        try? AudioSessionManager.activateForPlayback()

        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = Self.preferredVoice()
        utterance.rate = slow ? max(AVSpeechUtteranceMinimumSpeechRate, rate - 0.12) : rate
        utterance.pitchMultiplier = 1.0
        utterance.postUtteranceDelay = 0.05

        currentUtteranceID = id ?? trimmed
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
        currentUtteranceID = nil
    }

    /// يختار أفضل صوت إنجليزي متاح على الجهاز.
    private static func preferredVoice() -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") }
        if let enhanced = voices.first(where: { $0.language == "en-US" && $0.quality == .enhanced }) {
            return enhanced
        }
        if let us = voices.first(where: { $0.language == "en-US" }) {
            return us
        }
        return AVSpeechSynthesisVoice(language: "en-US") ?? voices.first
    }
}

extension SpeechSynthesizerService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in
            self.isSpeaking = false
            self.currentUtteranceID = nil
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in
            self.isSpeaking = false
            self.currentUtteranceID = nil
        }
    }
}
