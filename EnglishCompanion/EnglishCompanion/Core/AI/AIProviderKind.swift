import Foundation

/// مزوّدو الذكاء الاصطناعي المدعومون.
/// إضافة مزوّد جديد = إضافة حالة هنا + نوع جديد يطبّق `AIProvider`.
enum AIProviderKind: String, Codable, CaseIterable, Identifiable, Sendable {
    /// OpenAI أو أي خادم متوافق مع مسار /v1/chat/completions
    case openAI = "openai"
    case anthropic = "anthropic"
    case gemini = "gemini"
    /// وضع تجريبي بدون إنترنت وبدون مفاتيح — للتجربة والتطوير فقط.
    case demo = "demo"

    var id: String { rawValue }

    var titleAr: String {
        switch self {
        case .openAI: return "OpenAI (أو خادم متوافق)"
        case .anthropic: return "Anthropic"
        case .gemini: return "Google Gemini"
        case .demo: return "الوضع التجريبي (بدون إنترنت)"
        }
    }

    var suggestedBaseURL: String {
        switch self {
        case .openAI: return "https://api.openai.com"
        case .anthropic: return "https://api.anthropic.com"
        case .gemini: return "https://generativelanguage.googleapis.com"
        case .demo: return ""
        }
    }

    var suggestedModel: String {
        switch self {
        case .openAI: return "gpt-4o-mini"
        case .anthropic: return "claude-sonnet-4-5"
        case .gemini: return "gemini-2.0-flash"
        case .demo: return ""
        }
    }

    var requiresAPIKey: Bool { self != .demo }
}
