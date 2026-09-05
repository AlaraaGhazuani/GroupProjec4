import Foundation
import SwiftData

/// تقدّم المستخدم على كلمة واحدة، ويحمل حالة التكرار المتباعد (Spaced Repetition).
@Model
final class VocabularyProgress {
    @Attribute(.unique) var wordID: String
    var level: CEFRLevel
    var unitID: String
    /// هل أضاف المستخدم الكلمة إلى قائمة المراجعة يدويًا؟
    var isSaved: Bool
    /// صندوق ليتنر: 0 = جديدة/صعبة، 5 = متقنة.
    var box: Int
    /// معامل السهولة على طريقة SM-2 (1.3 ... 2.8).
    var easeFactor: Double
    /// الفاصل الحالي بالأيام قبل المراجعة القادمة.
    var intervalDays: Int
    var repetitions: Int
    var lapses: Int
    var correctCount: Int
    var wrongCount: Int
    var lastReviewedAt: Date?
    var dueDate: Date
    var firstSeenAt: Date

    init(
        wordID: String,
        level: CEFRLevel = .a1,
        unitID: String = "",
        isSaved: Bool = false,
        box: Int = 0,
        easeFactor: Double = 2.5,
        intervalDays: Int = 0,
        repetitions: Int = 0,
        lapses: Int = 0,
        correctCount: Int = 0,
        wrongCount: Int = 0,
        lastReviewedAt: Date? = nil,
        dueDate: Date = Date(),
        firstSeenAt: Date = Date()
    ) {
        self.wordID = wordID
        self.level = level
        self.unitID = unitID
        self.isSaved = isSaved
        self.box = box
        self.easeFactor = easeFactor
        self.intervalDays = intervalDays
        self.repetitions = repetitions
        self.lapses = lapses
        self.correctCount = correctCount
        self.wrongCount = wrongCount
        self.lastReviewedAt = lastReviewedAt
        self.dueDate = dueDate
        self.firstSeenAt = firstSeenAt
    }

    /// تُعتبر الكلمة متقنة بعد الوصول إلى الصندوق الأخير.
    var isMastered: Bool { box >= 5 }

    var isDue: Bool { dueDate <= Date() }

    var accuracy: Double {
        let total = correctCount + wrongCount
        guard total > 0 else { return 0 }
        return Double(correctCount) / Double(total)
    }
}
