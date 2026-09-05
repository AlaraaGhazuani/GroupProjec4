import Foundation

/// حالة شاشة تدريب النطق.
@MainActor
@Observable
final class SpeakingViewModel {

    enum Phase: Equatable {
        case idle
        case recording
        case processing
        case result
    }

    private let store: ProgressStore
    private let ai: AIService

    let prompts: [String]
    var selectedPromptIndex: Int = 0

    private(set) var phase: Phase = .idle
    private(set) var transcript: String = ""
    private(set) var feedback: AIPronunciationFeedback?
    private(set) var error: AppError?
    private(set) var attempts = 0
    private var startedAt = Date()

    init(prompts: [String], store: ProgressStore, ai: AIService) {
        self.prompts = prompts
        self.store = store
        self.ai = ai
    }

    var isDemoMode: Bool { ai.isDemoMode }

    var hasPrompts: Bool { !prompts.isEmpty }

    var targetSentence: String? {
        guard prompts.indices.contains(selectedPromptIndex) else { return nil }
        return prompts[selectedPromptIndex]
    }

    func selectPrompt(_ index: Int) {
        guard prompts.indices.contains(index) else { return }
        selectedPromptIndex = index
        reset()
    }

    func reset() {
        phase = .idle
        transcript = ""
        feedback = nil
        error = nil
    }

    func markRecording() {
        startedAt = Date()
        phase = .recording
        error = nil
        feedback = nil
        transcript = ""
    }

    /// يحلّل ما نطقه المستخدم بعد تحويله إلى نص.
    func analyze(spoken: String) async {
        let trimmed = spoken.trimmingCharacters(in: .whitespacesAndNewlines)
        transcript = trimmed
        guard !trimmed.isEmpty else {
            phase = .idle
            error = .speechUnavailable
            return
        }

        phase = .processing
        attempts += 1

        do {
            let result = try await ai.pronunciationFeedback(
                spoken: trimmed,
                target: targetSentence,
                level: store.profile.level
            )
            feedback = result
            phase = .result
            let seconds = max(5, Int(Date().timeIntervalSince(startedAt)))
            store.recordActivity(.speaking, xp: XPRules.speaking, seconds: seconds)
        } catch {
            self.error = AppError.wrap(error)
            phase = .idle
        }
    }

    func clearError() { error = nil }
}
