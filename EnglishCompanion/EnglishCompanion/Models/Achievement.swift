import Foundation

/// الإنجازات المتاحة في التطبيق. المعرّف الثابت يُخزَّن في قاعدة البيانات.
enum AchievementKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case firstLesson
    case sevenDayStreak
    case hundredWords
    case firstConversation
    case perfectQuiz
    case tenConversations
    case thirtyDayStreak

    var id: String { rawValue }

    var titleAr: String {
        switch self {
        case .firstLesson: return "أول درس"
        case .sevenDayStreak: return "٧ أيام متتالية"
        case .hundredWords: return "١٠٠ كلمة"
        case .firstConversation: return "أول محادثة"
        case .perfectQuiz: return "اختبار كامل"
        case .tenConversations: return "١٠ محادثات"
        case .thirtyDayStreak: return "٣٠ يومًا متتالية"
        }
    }

    var titleEn: String {
        switch self {
        case .firstLesson: return "First Lesson"
        case .sevenDayStreak: return "7 Day Streak"
        case .hundredWords: return "100 Words"
        case .firstConversation: return "First Conversation"
        case .perfectQuiz: return "Perfect Quiz"
        case .tenConversations: return "10 Conversations"
        case .thirtyDayStreak: return "30 Day Streak"
        }
    }

    var detailAr: String {
        switch self {
        case .firstLesson: return "أكملت أول درس لك في التطبيق."
        case .sevenDayStreak: return "تعلّمت سبعة أيام متتالية دون انقطاع."
        case .hundredWords: return "تعلّمت مئة كلمة إنجليزية جديدة."
        case .firstConversation: return "أجريت أول محادثة مع رفيقك الذكي."
        case .perfectQuiz: return "أجبت عن كل أسئلة اختبار إجابة صحيحة."
        case .tenConversations: return "أكملت عشر محادثات كاملة."
        case .thirtyDayStreak: return "ثلاثون يومًا من التعلّم المتواصل."
        }
    }

    var systemImage: String {
        switch self {
        case .firstLesson: return "star.fill"
        case .sevenDayStreak: return "flame.fill"
        case .hundredWords: return "text.book.closed.fill"
        case .firstConversation: return "bubble.left.and.bubble.right.fill"
        case .perfectQuiz: return "checkmark.seal.fill"
        case .tenConversations: return "quote.bubble.fill"
        case .thirtyDayStreak: return "crown.fill"
        }
    }

    /// الهدف الرقمي المطلوب لفتح الإنجاز.
    var target: Int {
        switch self {
        case .firstLesson: return 1
        case .sevenDayStreak: return 7
        case .hundredWords: return 100
        case .firstConversation: return 1
        case .perfectQuiz: return 1
        case .tenConversations: return 10
        case .thirtyDayStreak: return 30
        }
    }
}
