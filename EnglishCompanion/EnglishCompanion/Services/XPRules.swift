import Foundation

/// قواعد نقاط الخبرة والمستويات.
enum XPRules {
    static let lesson = 20
    static let quiz = 10
    static let speaking = 25
    static let dailyGoal = 30
    static let conversation = 15
    static let reviewedWord = 2
    static let placementTest = 50

    /// نقاط الاختبار = النقاط الأساسية + مكافأة حسب النسبة.
    static func quizXP(correct: Int, total: Int) -> Int {
        guard total > 0 else { return 0 }
        let ratio = Double(correct) / Double(total)
        let bonus = Int((ratio * Double(quiz)).rounded())
        return quiz + bonus + (correct == total ? 5 : 0)
    }

    /// نقاط جلسة مراجعة الكلمات.
    static func reviewXP(correct: Int) -> Int {
        max(0, correct) * reviewedWord
    }

    /// نقاط محادثة مكتملة حسب عدد رسائل المستخدم.
    static func conversationXP(userMessages: Int) -> Int {
        guard userMessages > 0 else { return 0 }
        return conversation + min(userMessages, 10)
    }
}

/// حساب المستوى وتقدّمه اعتمادًا على نقاط الخبرة.
enum LevelCalculator {

    /// النقاط التراكمية المطلوبة لبداية كل مستوى.
    static func xpThreshold(for level: CEFRLevel) -> Int {
        switch level {
        case .a1: return 0
        case .a2: return 600
        case .b1: return 1800
        case .b2: return 3600
        case .c1: return 6000
        case .c2: return 9000
        }
    }

    /// النقاط المطلوبة لإنهاء المستوى (بداية المستوى التالي).
    static func xpCeiling(for level: CEFRLevel) -> Int {
        guard let next = level.next else {
            return xpThreshold(for: .c2) + 3000
        }
        return xpThreshold(for: next)
    }

    /// المستوى الذي تشير إليه النقاط وحدها.
    static func level(forXP xp: Int) -> CEFRLevel {
        var result = CEFRLevel.a1
        for level in CEFRLevel.allCases where xp >= xpThreshold(for: level) {
            result = level
        }
        return result
    }

    /// نسبة التقدّم داخل المستوى الحالي (0...1).
    static func progress(xp: Int, level: CEFRLevel) -> Double {
        let floorValue = xpThreshold(for: level)
        let ceilingValue = xpCeiling(for: level)
        guard ceilingValue > floorValue else { return 1 }
        let value = Double(xp - floorValue) / Double(ceilingValue - floorValue)
        return min(1, max(0, value))
    }

    /// النقاط المتبقية للوصول إلى المستوى التالي.
    static func xpToNextLevel(xp: Int, level: CEFRLevel) -> Int {
        max(0, xpCeiling(for: level) - xp)
    }

    /// هل استحق المستخدم الترقية إلى المستوى التالي؟
    static func shouldPromote(xp: Int, level: CEFRLevel) -> Bool {
        guard level.next != nil else { return false }
        return xp >= xpCeiling(for: level)
    }

    /// النقاط التي يبدأ بها المستخدم بعد اختبار تحديد المستوى،
    /// حتى يظهر شريط التقدّم صحيحًا من أول يوم.
    static func startingXP(for level: CEFRLevel) -> Int {
        xpThreshold(for: level)
    }
}
