import Foundation

/// المهارات اللغوية التي يغطّيها التطبيق.
enum LanguageSkill: String, Codable, CaseIterable, Identifiable, Sendable {
    case vocabulary
    case grammar
    case listening
    case reading
    case speaking
    case writing

    var id: String { rawValue }

    var arabicName: String {
        switch self {
        case .vocabulary: return "المفردات"
        case .grammar: return "القواعد"
        case .listening: return "الاستماع"
        case .reading: return "القراءة"
        case .speaking: return "التحدث"
        case .writing: return "الكتابة"
        }
    }

    var englishName: String {
        switch self {
        case .vocabulary: return "Vocabulary"
        case .grammar: return "Grammar"
        case .listening: return "Listening"
        case .reading: return "Reading"
        case .speaking: return "Speaking"
        case .writing: return "Writing"
        }
    }

    var systemImage: String {
        switch self {
        case .vocabulary: return "textformat.abc"
        case .grammar: return "text.book.closed"
        case .listening: return "ear"
        case .reading: return "book"
        case .speaking: return "waveform"
        case .writing: return "square.and.pencil"
        }
    }
}
