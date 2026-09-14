import Foundation

/// حالة شاشة المحادثة مع المعلّم الذكي.
@MainActor
@Observable
final class ChatViewModel {

    let mode: ConversationMode
    let scenario: RolePlayScenario?

    private let store: ProgressStore
    private let ai: AIService

    private(set) var conversation: ConversationRecord?
    private(set) var isSending = false
    private(set) var isEvaluating = false
    private(set) var error: AppError?
    private(set) var evaluation: AIConversationEvaluation?
    private(set) var startedAt = Date()

    var inputText: String = ""
    /// آخر رسالة أرسلها المستخدم — تُستخدم في إعادة المحاولة.
    private var lastUserMessage: String?
    private var lastWasFromSpeech = false

    init(mode: ConversationMode, scenario: RolePlayScenario?, store: ProgressStore, ai: AIService) {
        self.mode = mode
        self.scenario = scenario
        self.store = store
        self.ai = ai
    }

    var isDemoMode: Bool { ai.isDemoMode }

    var messages: [ConversationMessageRecord] {
        conversation?.sortedMessages ?? []
    }

    var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    var userMessageCount: Int { conversation?.userMessageCount ?? 0 }

    var elapsedSeconds: Int { Int(Date().timeIntervalSince(startedAt)) }

    // MARK: البدء

    func start() {
        guard conversation == nil else { return }
        startedAt = Date()
        let title = scenario?.titleAr ?? mode.titleAr
        let record = store.createConversation(
            mode: mode,
            scenarioID: scenario?.id,
            titleAr: title
        )
        conversation = record

        let opener = openingLine
        store.appendMessage(to: record, role: .assistant, text: opener)
    }

    private var openingLine: String {
        if let scenario { return scenario.openingLineEn }
        switch mode {
        case .freeChat:
            return greeting + " What would you like to talk about today?"
        case .dailyConversation:
            return greeting + " How was your day?"
        case .rolePlay:
            return "Let's practise a real situation. Choose what you want to say first."
        case .speakingPractice:
            return greeting + " Say a sentence out loud, and I will help you improve it."
        }
    }

    private var greeting: String {
        let name = store.profile.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        switch store.profile.level {
        case .a1, .a2:
            return name.isEmpty ? "Hello!" : "Hello, \(name)!"
        default:
            return name.isEmpty ? "Hi there!" : "Hi \(name)!"
        }
    }

    // MARK: الإرسال

    func send(_ text: String, isFromSpeech: Bool = false) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let conversation else { return }

        inputText = ""
        lastUserMessage = trimmed
        lastWasFromSpeech = isFromSpeech
        error = nil

        store.appendMessage(to: conversation, role: .user, text: trimmed, isFromSpeech: isFromSpeech)
        await requestReply(for: trimmed)
    }

    /// يعيد طلب رد المعلّم على آخر رسالة دون تكرار إرسالها.
    func retryLastReply() async {
        guard let lastUserMessage else { return }
        error = nil
        await requestReply(for: lastUserMessage)
    }

    private func requestReply(for userMessage: String) async {
        guard let conversation else { return }
        isSending = true
        defer { isSending = false }

        let context = store.tutorContext(mode: mode, scenario: scenario)
        let history = historyForAI(excludingLast: userMessage)

        do {
            let reply = try await ai.tutorReply(
                context: context,
                history: history,
                userMessage: userMessage
            )
            store.appendMessage(
                to: conversation,
                role: .assistant,
                text: reply.reply,
                corrections: reply.corrections
            )
            // الكلمات التي أخطأ فيها المستخدم تدخل المراجعة إن كانت من المنهج.
            for correction in reply.corrections {
                for token in TextTools.words(correction.original) {
                    if let word = matchingCurriculumWord(token) {
                        store.markWordMistake(wordID: word.id)
                        break
                    }
                }
            }
        } catch {
            self.error = AppError.wrap(error)
        }
    }

    private func matchingCurriculumWord(_ token: String) -> VocabularyWord? {
        CurriculumService.shared.words(for: store.profile.level)
            .first { $0.en.lowercased() == token.lowercased() }
    }

    /// يحوّل الرسائل المخزَّنة إلى سياق للمزوّد، مع استبعاد آخر رسالة مستخدم
    /// (لأنها تُمرَّر بشكل منفصل).
    private func historyForAI(excludingLast lastMessage: String) -> [AIChatMessage] {
        var history = messages.map { AIChatMessage(role: $0.role, content: $0.text) }
        if let last = history.last, last.role == .user, last.content == lastMessage {
            history.removeLast()
        }
        return history
    }

    // MARK: الإنهاء والتقييم

    func finish() async {
        guard let conversation, !conversation.isFinished else { return }
        isEvaluating = true
        defer { isEvaluating = false }

        var result: AIConversationEvaluation?
        if conversation.userMessageCount > 0 {
            let context = store.tutorContext(mode: mode, scenario: scenario)
            let history = messages.map { AIChatMessage(role: $0.role, content: $0.text) }
            do {
                result = try await ai.evaluateConversation(context: context, history: history)
            } catch {
                self.error = AppError.wrap(error)
            }
        }
        evaluation = result
        store.finishConversation(conversation, evaluation: result, seconds: elapsedSeconds)
    }

    func clearError() { error = nil }
}
