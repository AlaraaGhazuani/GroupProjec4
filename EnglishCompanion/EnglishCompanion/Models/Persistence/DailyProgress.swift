import Foundation
import SwiftData

/// سجل تقدّم يوم واحد. المفتاح `dayKey` بصيغة yyyy-MM-dd بالتقويم المحلي.
@Model
final class DailyProgress {
    @Attribute(.unique) var dayKey: String
    var date: Date
    var xpEarned: Int
    var secondsLearned: Int
    var lessonsCompleted: Int
    var wordsReviewed: Int
    var conversationsCount: Int
    var quizzesCompleted: Int
    /// هل مُنحت مكافأة تحقيق هدف اليوم؟ (حتى لا تُمنح مرتين)
    var goalRewardGranted: Bool

    init(
        dayKey: String,
        date: Date,
        xpEarned: Int = 0,
        secondsLearned: Int = 0,
        lessonsCompleted: Int = 0,
        wordsReviewed: Int = 0,
        conversationsCount: Int = 0,
        quizzesCompleted: Int = 0,
        goalRewardGranted: Bool = false
    ) {
        self.dayKey = dayKey
        self.date = date
        self.xpEarned = xpEarned
        self.secondsLearned = secondsLearned
        self.lessonsCompleted = lessonsCompleted
        self.wordsReviewed = wordsReviewed
        self.conversationsCount = conversationsCount
        self.quizzesCompleted = quizzesCompleted
        self.goalRewardGranted = goalRewardGranted
    }

    var minutesLearned: Int { secondsLearned / 60 }
}
