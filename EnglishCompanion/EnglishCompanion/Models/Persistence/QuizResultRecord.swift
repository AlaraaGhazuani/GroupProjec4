import Foundation
import SwiftData

/// نتيجة اختبار محفوظة.
@Model
final class QuizResultRecord {
    @Attribute(.unique) var id: UUID
    var quizID: String
    var titleAr: String
    var score: Double
    var correctCount: Int
    var questionCount: Int
    /// المهارات الضعيفة مخزَّنة كقيم نصية (rawValue).
    var weakSkillsRaw: [String]
    var earnedXP: Int
    var createdAt: Date

    init(
        id: UUID = UUID(),
        quizID: String,
        titleAr: String,
        score: Double,
        correctCount: Int,
        questionCount: Int,
        weakSkillsRaw: [String] = [],
        earnedXP: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.quizID = quizID
        self.titleAr = titleAr
        self.score = score
        self.correctCount = correctCount
        self.questionCount = questionCount
        self.weakSkillsRaw = weakSkillsRaw
        self.earnedXP = earnedXP
        self.createdAt = createdAt
    }

    var weakSkills: [LanguageSkill] {
        weakSkillsRaw.compactMap(LanguageSkill.init(rawValue:))
    }
}
