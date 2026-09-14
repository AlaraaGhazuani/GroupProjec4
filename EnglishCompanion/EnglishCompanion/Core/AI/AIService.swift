import Foundation

/// الطبقة التي تتحدث مع المعلّم الذكي.
/// تبني الـ Prompt، ترسل الطلب عبر `AIProvider`، ثم تفكّ ترميز الرد المهيكل.
final class AIService: Sendable {
    let configuration: AIConfiguration
    private let provider: any AIProvider

    init(configuration: AIConfiguration) {
        self.configuration = configuration
        self.provider = AIProviderFactory.make(configuration)
    }

    init(provider: any AIProvider, configuration: AIConfiguration = .demo) {
        self.provider = provider
        self.configuration = configuration
    }

    /// هل يعمل التطبيق الآن في الوضع التجريبي (بدون مزوّد حقيقي)؟
    var isDemoMode: Bool { provider.kind == .demo }

    var providerKind: AIProviderKind { provider.kind }

    // MARK: المحادثة

    func tutorReply(
        context: TutorContext,
        history: [AIChatMessage],
        userMessage: String
    ) async throws -> AITutorReply {
        var messages = Self.trimmed(history)
        messages.append(AIChatMessage(role: .user, content: userMessage))

        let request = AICompletionRequest(
            task: .tutorReply,
            system: AIPromptFactory.tutorSystemPrompt(context: context),
            messages: messages,
            expectsJSON: true,
            maxTokens: 700,
            temperature: 0.7,
            context: context
        )
        let raw = try await provider.complete(request)
        let reply = try JSONExtractor.decode(AITutorReply.self, from: raw)
        guard !reply.reply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AppError.invalidResponse
        }
        return reply
    }

    // MARK: تقييم المحادثة

    func evaluateConversation(
        context: TutorContext,
        history: [AIChatMessage]
    ) async throws -> AIConversationEvaluation {
        let request = AICompletionRequest(
            task: .conversationEvaluation,
            system: AIPromptFactory.evaluationSystemPrompt(context: context),
            messages: Self.trimmed(history, limit: 40),
            expectsJSON: true,
            maxTokens: 700,
            temperature: 0.2,
            context: context
        )
        let raw = try await provider.complete(request)
        return try JSONExtractor.decode(AIConversationEvaluation.self, from: raw)
    }

    // MARK: النطق

    func pronunciationFeedback(
        spoken: String,
        target: String?,
        level: CEFRLevel
    ) async throws -> AIPronunciationFeedback {
        let request = AICompletionRequest(
            task: .pronunciationFeedback,
            system: AIPromptFactory.pronunciationSystemPrompt(level: level, target: target),
            messages: [AIChatMessage(role: .user, content: spoken)],
            expectsJSON: true,
            maxTokens: 600,
            temperature: 0.2,
            context: TutorContext(level: level, mode: .speakingPractice),
            referenceText: target
        )
        let raw = try await provider.complete(request)
        return try JSONExtractor.decode(AIPronunciationFeedback.self, from: raw)
    }

    // MARK: أدوات

    /// يحدّ من طول السياق المرسل لتقليل التكلفة وزمن الاستجابة.
    private static func trimmed(_ messages: [AIChatMessage], limit: Int = 16) -> [AIChatMessage] {
        let conversational = messages.filter { $0.role != .system }
        guard conversational.count > limit else { return conversational }
        return Array(conversational.suffix(limit))
    }
}
