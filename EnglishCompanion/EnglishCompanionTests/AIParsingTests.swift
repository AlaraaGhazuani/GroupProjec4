import XCTest
@testable import EnglishCompanion

/// اختبارات فك ترميز ردود الذكاء الاصطناعي المهيكلة.
final class AIParsingTests: XCTestCase {

    func testExtractsJSONFromPlainResponse() throws {
        let raw = """
        {"reply":"Nice!","corrections":[],"newVocabulary":[],"difficulty":"A1"}
        """
        let reply = try JSONExtractor.decode(AITutorReply.self, from: raw)
        XCTAssertEqual(reply.reply, "Nice!")
        XCTAssertEqual(reply.difficulty, .a1)
        XCTAssertTrue(reply.corrections.isEmpty)
    }

    func testExtractsJSONWrappedInCodeFencesAndProse() throws {
        let raw = """
        Sure, here is the result:
        ```json
        {
          "reply": "Great job!",
          "replyAr": "أحسنت",
          "corrections": [
            {"original":"I am go to school","corrected":"I go to school",
             "explanationAr":"لا نستخدم am مع الفعل","kind":"grammar"}
          ],
          "newVocabulary": [{"word":"travel","meaningAr":"السفر","example":"I love to travel."}],
          "difficulty": "A2",
          "followUpQuestion": "Where do you study?"
        }
        ```
        Hope that helps!
        """
        let reply = try JSONExtractor.decode(AITutorReply.self, from: raw)
        XCTAssertEqual(reply.reply, "Great job!")
        XCTAssertEqual(reply.replyAr, "أحسنت")
        XCTAssertEqual(reply.corrections.count, 1)
        XCTAssertEqual(reply.corrections.first?.corrected, "I go to school")
        XCTAssertEqual(reply.newVocabulary.first?.word, "travel")
        XCTAssertEqual(reply.difficulty, .a2)
    }

    func testMissingKeysFallBackToSafeDefaults() throws {
        let reply = try JSONExtractor.decode(AITutorReply.self, from: #"{"reply":"Hi"}"#)
        XCTAssertEqual(reply.reply, "Hi")
        XCTAssertNil(reply.replyAr)
        XCTAssertTrue(reply.corrections.isEmpty)
        XCTAssertTrue(reply.newVocabulary.isEmpty)
        XCTAssertNil(reply.difficulty)
    }

    func testUnknownDifficultyDoesNotFailDecoding() throws {
        let reply = try JSONExtractor.decode(AITutorReply.self, from: #"{"reply":"Hi","difficulty":"Z9"}"#)
        XCTAssertEqual(reply.reply, "Hi")
        XCTAssertNil(reply.difficulty, "مستوى غير معروف يجب أن يُتجاهل لا أن يُفشل الرد كله")
    }

    func testEmptyCorrectionsAreFilteredOut() throws {
        let raw = """
        {"reply":"ok","corrections":[
          {"original":"same","corrected":"same","explanationAr":"x"},
          {"original":"","corrected":"y","explanationAr":"x"},
          {"original":"I go","corrected":"I went","explanationAr":"ماضٍ"}
        ]}
        """
        let reply = try JSONExtractor.decode(AITutorReply.self, from: raw)
        XCTAssertEqual(reply.corrections.count, 1, "التصحيحات الفارغة أو المتطابقة تُحذف")
        XCTAssertEqual(reply.corrections.first?.corrected, "I went")
    }

    func testInvalidResponseThrowsAppError() {
        XCTAssertThrowsError(try JSONExtractor.decode(AITutorReply.self, from: "no json here")) { error in
            XCTAssertEqual(error as? AppError, .invalidResponse)
        }
    }

    func testEvaluationScoresAreClamped() throws {
        let raw = """
        {"grammar":150,"vocabulary":-20,"fluency":80,"accuracy":75,
         "focusArea":"grammar","summaryAr":"ملخص","recommendationsAr":["راجع"]}
        """
        let evaluation = try JSONExtractor.decode(AIConversationEvaluation.self, from: raw)
        XCTAssertEqual(evaluation.grammar, 100)
        XCTAssertEqual(evaluation.vocabulary, 0)
        XCTAssertEqual(evaluation.fluency, 80)
        XCTAssertEqual(evaluation.focusArea, .grammar)
        XCTAssertEqual(evaluation.recommendationsAr, ["راجع"])
    }

    func testEvaluationHandlesScoresSentAsStrings() throws {
        let raw = """
        {"grammar":"82","vocabulary":"75","fluency":"78","accuracy":"80",
         "focusArea":"vocabulary","summaryAr":"","recommendationsAr":[]}
        """
        let evaluation = try JSONExtractor.decode(AIConversationEvaluation.self, from: raw)
        XCTAssertEqual(evaluation.grammar, 82)
        XCTAssertEqual(evaluation.accuracy, 80)
        XCTAssertEqual(evaluation.averageScore, (82 + 75 + 78 + 80) / 4)
    }

    func testEvaluationUnknownFocusAreaDefaultsToGrammar() throws {
        let raw = #"{"grammar":50,"vocabulary":50,"fluency":50,"accuracy":50,"focusArea":"dancing"}"#
        let evaluation = try JSONExtractor.decode(AIConversationEvaluation.self, from: raw)
        XCTAssertEqual(evaluation.focusArea, .grammar)
    }

    func testPronunciationFeedbackDecoding() throws {
        let raw = """
        {"whatYouSaid":"I go to school yesterday","correctVersion":"I went to school yesterday.",
         "mistakes":[{"word":"went","issueAr":"لم تُنطق","hintAr":"انطقها ببطء"}],
         "feedbackAr":"جيد","score":72}
        """
        let feedback = try JSONExtractor.decode(AIPronunciationFeedback.self, from: raw)
        XCTAssertEqual(feedback.score, 72)
        XCTAssertEqual(feedback.mistakes.count, 1)
        XCTAssertEqual(feedback.correctVersion, "I went to school yesterday.")
    }

    func testProviderFactoryFallsBackToDemoWhenNotConfigured() {
        let empty = AIConfiguration(kind: .openAI, baseURL: "", model: "", apiKey: "")
        XCTAssertFalse(empty.isConfigured)
        XCTAssertEqual(AIProviderFactory.make(empty).kind, .demo)

        let configured = AIConfiguration(
            kind: .openAI, baseURL: "https://api.openai.com",
            model: "gpt-4o-mini", apiKey: "test-key"
        )
        XCTAssertTrue(configured.isConfigured)
        XCTAssertEqual(AIProviderFactory.make(configured).kind, .openAI)
        XCTAssertEqual(configured.normalizedBaseURL, "https://api.openai.com")
    }

    func testBaseURLIsNormalised() {
        let configuration = AIConfiguration(
            kind: .openAI, baseURL: "https://example.com/api///",
            model: "m", apiKey: "k"
        )
        XCTAssertEqual(configuration.normalizedBaseURL, "https://example.com/api")
    }

    func testDemoProviderReturnsDecodableTutorReply() async throws {
        let provider = DemoAIProvider()
        let request = AICompletionRequest(
            task: .tutorReply,
            system: "system",
            messages: [AIChatMessage(role: .user, content: "I am go to school yesterday.")],
            context: TutorContext(level: .a1, mode: .freeChat)
        )
        let raw = try await provider.complete(request)
        let reply = try JSONExtractor.decode(AITutorReply.self, from: raw)
        XCTAssertFalse(reply.reply.isEmpty)
        XCTAssertFalse(reply.corrections.isEmpty, "الوضع التجريبي يجب أن يكتشف الخطأ الشائع")
    }

    func testDemoProviderPronunciationScoreReflectsSimilarity() async throws {
        let provider = DemoAIProvider()
        let request = AICompletionRequest(
            task: .pronunciationFeedback,
            system: "system",
            messages: [AIChatMessage(role: .user, content: "I am a student")],
            referenceText: "I am a student"
        )
        let raw = try await provider.complete(request)
        let feedback = try JSONExtractor.decode(AIPronunciationFeedback.self, from: raw)
        XCTAssertEqual(feedback.score, 100)
        XCTAssertTrue(feedback.mistakes.isEmpty)
    }
}
