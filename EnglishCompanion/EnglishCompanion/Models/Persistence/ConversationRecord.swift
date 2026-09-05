import Foundation
import SwiftData

/// محادثة محفوظة مع رفيق الذكاء الاصطناعي.
@Model
final class ConversationRecord {
    @Attribute(.unique) var id: UUID
    var mode: ConversationMode
    var titleAr: String
    var scenarioID: String?
    var level: CEFRLevel
    var createdAt: Date
    var updatedAt: Date
    var isFinished: Bool

    // نتائج التقييم النهائي (0...100) — تبقى nil حتى ينهي المستخدم المحادثة.
    var grammarScore: Int?
    var vocabularyScore: Int?
    var fluencyScore: Int?
    var accuracyScore: Int?
    var focusAreaRaw: String?
    var recommendationsAr: [String]

    @Relationship(deleteRule: .cascade, inverse: \ConversationMessageRecord.conversation)
    var messages: [ConversationMessageRecord]

    init(
        id: UUID = UUID(),
        mode: ConversationMode,
        titleAr: String,
        scenarioID: String? = nil,
        level: CEFRLevel,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        isFinished: Bool = false,
        grammarScore: Int? = nil,
        vocabularyScore: Int? = nil,
        fluencyScore: Int? = nil,
        accuracyScore: Int? = nil,
        focusAreaRaw: String? = nil,
        recommendationsAr: [String] = [],
        messages: [ConversationMessageRecord] = []
    ) {
        self.id = id
        self.mode = mode
        self.titleAr = titleAr
        self.scenarioID = scenarioID
        self.level = level
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.isFinished = isFinished
        self.grammarScore = grammarScore
        self.vocabularyScore = vocabularyScore
        self.fluencyScore = fluencyScore
        self.accuracyScore = accuracyScore
        self.focusAreaRaw = focusAreaRaw
        self.recommendationsAr = recommendationsAr
        self.messages = messages
    }

    var sortedMessages: [ConversationMessageRecord] {
        messages.sorted { $0.createdAt < $1.createdAt }
    }

    var userMessageCount: Int {
        messages.filter { $0.role == .user }.count
    }

    var focusArea: LanguageSkill? {
        guard let focusAreaRaw else { return nil }
        return LanguageSkill(rawValue: focusAreaRaw)
    }
}

/// رسالة واحدة داخل محادثة.
@Model
final class ConversationMessageRecord {
    @Attribute(.unique) var id: UUID
    var role: ChatRole
    var text: String
    var createdAt: Date
    /// نص التصحيحات مُرمَّز JSON (مصفوفة AICorrection) — nil إن لم توجد تصحيحات.
    var correctionsData: Data?
    /// هل جاءت هذه الرسالة من الميكروفون؟
    var isFromSpeech: Bool

    var conversation: ConversationRecord?

    init(
        id: UUID = UUID(),
        role: ChatRole,
        text: String,
        createdAt: Date = Date(),
        correctionsData: Data? = nil,
        isFromSpeech: Bool = false,
        conversation: ConversationRecord? = nil
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.createdAt = createdAt
        self.correctionsData = correctionsData
        self.isFromSpeech = isFromSpeech
        self.conversation = conversation
    }
}
