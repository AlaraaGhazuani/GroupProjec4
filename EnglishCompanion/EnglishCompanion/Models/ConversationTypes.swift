import Foundation

/// أوضاع المحادثة مع رفيق الذكاء الاصطناعي.
enum ConversationMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case freeChat
    case dailyConversation
    case rolePlay
    case speakingPractice

    var id: String { rawValue }

    var titleAr: String {
        switch self {
        case .freeChat: return "محادثة حرة"
        case .dailyConversation: return "محادثة اليوم"
        case .rolePlay: return "تمثيل أدوار"
        case .speakingPractice: return "تدريب النطق"
        }
    }

    var subtitleAr: String {
        switch self {
        case .freeChat: return "تحدث عن أي موضوع تريده."
        case .dailyConversation: return "محادثة قصيرة يومية في خمس دقائق."
        case .rolePlay: return "اختر موقفًا حقيقيًا وتدرب عليه."
        case .speakingPractice: return "انطق الجمل واحصل على تقييم فوري."
        }
    }

    var systemImage: String {
        switch self {
        case .freeChat: return "bubble.left.and.bubble.right"
        case .dailyConversation: return "sun.max"
        case .rolePlay: return "theatermasks"
        case .speakingPractice: return "waveform.circle"
        }
    }
}

/// سيناريوهات تمثيل الأدوار.
struct RolePlayScenario: Identifiable, Hashable, Sendable {
    let id: String
    let titleAr: String
    let titleEn: String
    let systemImage: String
    /// وصف الموقف الذي يُمرَّر إلى المعلّم الذكي.
    let situationEn: String
    let openingLineEn: String

    static let all: [RolePlayScenario] = [
        RolePlayScenario(
            id: "restaurant",
            titleAr: "في المطعم",
            titleEn: "Restaurant",
            systemImage: "fork.knife",
            situationEn: "You are a friendly waiter in a restaurant. The learner is a customer ordering food.",
            openingLineEn: "Good evening! Welcome. Would you like a table for one?"
        ),
        RolePlayScenario(
            id: "airport",
            titleAr: "في المطار",
            titleEn: "Airport",
            systemImage: "airplane",
            situationEn: "You are an airline check-in agent. The learner is a passenger checking in for a flight.",
            openingLineEn: "Hello! May I see your passport and ticket, please?"
        ),
        RolePlayScenario(
            id: "hotel",
            titleAr: "في الفندق",
            titleEn: "Hotel",
            systemImage: "bed.double",
            situationEn: "You are a hotel receptionist. The learner is a guest checking in.",
            openingLineEn: "Welcome to our hotel. Do you have a reservation?"
        ),
        RolePlayScenario(
            id: "university",
            titleAr: "في الجامعة",
            titleEn: "University",
            systemImage: "graduationcap",
            situationEn: "You are a university student meeting a new classmate on campus.",
            openingLineEn: "Hi! Are you in the English class too?"
        ),
        RolePlayScenario(
            id: "job-interview",
            titleAr: "مقابلة عمل",
            titleEn: "Job Interview",
            systemImage: "briefcase",
            situationEn: "You are a hiring manager interviewing the learner for a job.",
            openingLineEn: "Thanks for coming in. Could you tell me a little about yourself?"
        ),
        RolePlayScenario(
            id: "shopping",
            titleAr: "التسوق",
            titleEn: "Shopping",
            systemImage: "bag",
            situationEn: "You are a shop assistant in a clothing store. The learner is a customer.",
            openingLineEn: "Hello! Can I help you find anything today?"
        ),
        RolePlayScenario(
            id: "meeting-someone",
            titleAr: "التعارف",
            titleEn: "Meeting Someone",
            systemImage: "person.2",
            situationEn: "You are meeting the learner for the first time at a friend's party.",
            openingLineEn: "Hi, I don't think we've met. I'm Alex. What's your name?"
        ),
        RolePlayScenario(
            id: "travel",
            titleAr: "السفر",
            titleEn: "Travel",
            systemImage: "map",
            situationEn: "You are a local person helping a tourist find their way in the city.",
            openingLineEn: "You look a bit lost. Do you need any help?"
        )
    ]

    static func scenario(id: String?) -> RolePlayScenario? {
        guard let id else { return nil }
        return all.first { $0.id == id }
    }
}

enum ChatRole: String, Codable, Sendable {
    case user
    case assistant
    case system
}

/// تفضيل مظهر التطبيق.
enum ThemePreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var titleAr: String {
        switch self {
        case .system: return "حسب النظام"
        case .light: return "فاتح"
        case .dark: return "داكن"
        }
    }
}
