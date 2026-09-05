import Foundation
import SwiftData

/// ملف المستخدم الرئيسي. يوجد سجل واحد فقط منه في قاعدة البيانات.
@Model
final class UserProfile {
    @Attribute(.unique) var id: UUID
    var displayName: String
    var level: CEFRLevel
    /// نسبة الإتقان داخل المستوى الحالي (0...1).
    var levelProgress: Double
    var totalXP: Int
    var currentStreak: Int
    var longestStreak: Int
    /// آخر يوم سجّل فيه المستخدم نشاطًا (منتصف الليل المحلي).
    var lastActiveDay: Date?
    var createdAt: Date
    var totalLearningSeconds: Int
    var lessonsCompleted: Int
    var wordsLearned: Int
    var conversationsCompleted: Int
    var quizzesCompleted: Int
    var hasCompletedOnboarding: Bool
    var hasCompletedPlacement: Bool

    init(
        id: UUID = UUID(),
        displayName: String = "",
        level: CEFRLevel = .a1,
        levelProgress: Double = 0,
        totalXP: Int = 0,
        currentStreak: Int = 0,
        longestStreak: Int = 0,
        lastActiveDay: Date? = nil,
        createdAt: Date = Date(),
        totalLearningSeconds: Int = 0,
        lessonsCompleted: Int = 0,
        wordsLearned: Int = 0,
        conversationsCompleted: Int = 0,
        quizzesCompleted: Int = 0,
        hasCompletedOnboarding: Bool = false,
        hasCompletedPlacement: Bool = false
    ) {
        self.id = id
        self.displayName = displayName
        self.level = level
        self.levelProgress = levelProgress
        self.totalXP = totalXP
        self.currentStreak = currentStreak
        self.longestStreak = longestStreak
        self.lastActiveDay = lastActiveDay
        self.createdAt = createdAt
        self.totalLearningSeconds = totalLearningSeconds
        self.lessonsCompleted = lessonsCompleted
        self.wordsLearned = wordsLearned
        self.conversationsCompleted = conversationsCompleted
        self.quizzesCompleted = quizzesCompleted
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.hasCompletedPlacement = hasCompletedPlacement
    }

    var totalLearningMinutes: Int { totalLearningSeconds / 60 }

    /// اسم العرض أو اسم افتراضي ودود.
    var greetingName: String {
        displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "صديقي"
            : displayName
    }
}
