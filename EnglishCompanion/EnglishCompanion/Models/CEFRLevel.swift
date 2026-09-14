import Foundation

/// مستويات الإطار الأوروبي المرجعي المشترك للغات.
enum CEFRLevel: String, Codable, CaseIterable, Identifiable, Comparable, Sendable {
    case a1 = "A1"
    case a2 = "A2"
    case b1 = "B1"
    case b2 = "B2"
    case c1 = "C1"
    case c2 = "C2"

    var id: String { rawValue }

    /// ترتيب المستوى من 0 (A1) إلى 5 (C2).
    var index: Int {
        CEFRLevel.allCases.firstIndex(of: self) ?? 0
    }

    var code: String { rawValue }

    /// الاسم الإنجليزي المختصر المعروض بجانب الرمز.
    var englishName: String {
        switch self {
        case .a1: return "Beginner"
        case .a2: return "Elementary"
        case .b1: return "Intermediate"
        case .b2: return "Upper Intermediate"
        case .c1: return "Advanced"
        case .c2: return "Proficient"
        }
    }

    var arabicName: String {
        switch self {
        case .a1: return "مبتدئ"
        case .a2: return "مبتدئ متقدم"
        case .b1: return "متوسط"
        case .b2: return "فوق المتوسط"
        case .c1: return "متقدم"
        case .c2: return "إتقان"
        }
    }

    /// مثال: "A1 — Beginner"
    var displayTitle: String { "\(rawValue) — \(englishName)" }

    var summaryAr: String {
        switch self {
        case .a1:
            return "تفهم وتستخدم عبارات يومية بسيطة جدًا: التعريف بنفسك، الأرقام، العائلة، والطلبات البسيطة."
        case .a2:
            return "تتعامل مع مواقف يومية مألوفة: التسوق، السفر القصير، وصف عملك ومحيطك بجمل قصيرة."
        case .b1:
            return "تتعامل مع معظم المواقف أثناء السفر، وتصف تجاربك وأحلامك وتشرح آراءك بشكل مبسّط."
        case .b2:
            return "تتحدث بطلاقة وعفوية نسبيًا مع الناطقين باللغة، وتناقش موضوعات تقنية في مجالك."
        case .c1:
            return "تعبّر عن نفسك بطلاقة ودون بحث واضح عن الكلمات، وتستخدم اللغة بمرونة في العمل والدراسة."
        case .c2:
            return "تفهم كل ما تسمعه أو تقرأه تقريبًا، وتعبّر بدقة عن فروق المعنى الدقيقة في المواقف المعقّدة."
        }
    }

    /// وصف قصير للأسلوب الذي يجب أن يستخدمه المعلّم الذكي مع هذا المستوى.
    var tutorStyleGuidance: String {
        switch self {
        case .a1:
            return "Use only present simple, very common words (top 500), sentences of 3-6 words. Repeat key words. Ask one short question at a time."
        case .a2:
            return "Use present, past simple and near future. Sentences up to 10 words. Common everyday vocabulary (top 1500)."
        case .b1:
            return "Use a natural mix of tenses, connectors (because, although), and everyday idioms. Sentences up to 15 words."
        case .b2:
            return "Speak naturally with varied structures, conditionals, passive voice, and topic-specific vocabulary."
        case .c1:
            return "Use rich, nuanced language, collocations and idiomatic expressions. Challenge the learner's precision."
        case .c2:
            return "Use fully native-level language, subtle register shifts, and advanced idiomatic usage."
        }
    }

    var next: CEFRLevel? {
        let all = CEFRLevel.allCases
        guard let i = all.firstIndex(of: self), i + 1 < all.count else { return nil }
        return all[i + 1]
    }

    var previous: CEFRLevel? {
        let all = CEFRLevel.allCases
        guard let i = all.firstIndex(of: self), i > 0 else { return nil }
        return all[i - 1]
    }

    static func < (lhs: CEFRLevel, rhs: CEFRLevel) -> Bool {
        lhs.index < rhs.index
    }
}
