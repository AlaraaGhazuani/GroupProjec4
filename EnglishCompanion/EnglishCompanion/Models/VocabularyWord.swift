import Foundation

/// كلمة في قاموس المنهج. هذا نوع محتوى ثابت يُحمَّل من ملفات JSON داخل التطبيق،
/// أما تقدّم المستخدم على الكلمة فيُخزَّن في `VocabularyProgress` عبر SwiftData.
struct VocabularyWord: Codable, Identifiable, Hashable, Sendable {
    let id: String
    /// الكلمة بالإنجليزية.
    let en: String
    /// المعنى بالعربية.
    let ar: String
    /// جملة مثال بالإنجليزية.
    let example: String
    /// ترجمة جملة المثال.
    let exampleAr: String
    /// النطق الصوتي، مثال: "/ˈtrævl/"
    let phonetic: String
    /// نوع الكلمة: noun / verb / adjective ...
    let partOfSpeech: String
    /// تصنيف موضوعي: greetings / food / travel ...
    let category: String
    /// درجة الصعوبة من 1 (سهلة) إلى 5 (صعبة).
    let difficulty: Int
    let level: CEFRLevel
    /// معرّف الوحدة التي تنتمي إليها الكلمة.
    let unitID: String

    var partOfSpeechAr: String {
        switch partOfSpeech.lowercased() {
        case "noun": return "اسم"
        case "verb": return "فعل"
        case "adjective": return "صفة"
        case "adverb": return "ظرف"
        case "preposition": return "حرف جر"
        case "pronoun": return "ضمير"
        case "phrase": return "عبارة"
        case "number": return "عدد"
        default: return partOfSpeech
        }
    }

    var difficultyAr: String {
        switch difficulty {
        case ...1: return "سهلة"
        case 2: return "سهلة نسبيًا"
        case 3: return "متوسطة"
        case 4: return "صعبة"
        default: return "صعبة جدًا"
        }
    }
}
