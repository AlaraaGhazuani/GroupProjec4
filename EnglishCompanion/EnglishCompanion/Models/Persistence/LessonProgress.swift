import Foundation
import SwiftData

/// تقدّم المستخدم على درس واحد.
@Model
final class LessonProgress {
    @Attribute(.unique) var lessonID: String
    var unitID: String
    var level: CEFRLevel
    var isCompleted: Bool
    /// أفضل نتيجة في تدريب الدرس (0...1).
    var bestScore: Double
    var attempts: Int
    var completedAt: Date?
    var lastOpenedAt: Date

    init(
        lessonID: String,
        unitID: String,
        level: CEFRLevel,
        isCompleted: Bool = false,
        bestScore: Double = 0,
        attempts: Int = 0,
        completedAt: Date? = nil,
        lastOpenedAt: Date = Date()
    ) {
        self.lessonID = lessonID
        self.unitID = unitID
        self.level = level
        self.isCompleted = isCompleted
        self.bestScore = bestScore
        self.attempts = attempts
        self.completedAt = completedAt
        self.lastOpenedAt = lastOpenedAt
    }
}
