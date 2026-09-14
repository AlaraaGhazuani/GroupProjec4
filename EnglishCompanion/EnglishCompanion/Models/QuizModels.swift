import Foundation

enum QuizQuestionType: String, Codable, CaseIterable, Sendable {
    case multipleChoice
    case fillInBlank
    case trueFalse
    case arrangeWords
    case listening

    var arabicName: String {
        switch self {
        case .multipleChoice: return "اختيار من متعدد"
        case .fillInBlank: return "أكمل الفراغ"
        case .trueFalse: return "صح أم خطأ"
        case .arrangeWords: return "رتّب الكلمات"
        case .listening: return "استماع"
        }
    }
}

/// سؤال واحد قابل للاستخدام في الدروس، الاختبارات القصيرة، واختبار تحديد المستوى.
struct QuizQuestion: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let type: QuizQuestionType
    let skill: LanguageSkill
    let level: CEFRLevel

    /// التعليمات بالعربية، مثال: "اختر الإجابة الصحيحة".
    let promptAr: String
    /// نص السؤال بالإنجليزية، مثال: "She ___ a doctor."
    let promptEn: String
    /// النص الذي يُنطق في أسئلة الاستماع (لا يُعرض للمستخدم قبل الإجابة).
    let audioText: String?

    let options: [String]
    /// فهرس الإجابة الصحيحة ضمن `options` (اختيار من متعدد / صح-خطأ / استماع).
    let correctIndex: Int?
    /// إجابات نصية مقبولة (أكمل الفراغ) — تُقارن بعد التطبيع.
    let acceptedAnswers: [String]
    /// الجملة الصحيحة كاملة في أسئلة ترتيب الكلمات.
    let correctSentence: String?

    let explanationAr: String?
    /// معرّف الكلمة المرتبطة بالسؤال (لتغذية نظام المراجعة الذكية).
    let relatedWordID: String?

    init(
        id: String,
        type: QuizQuestionType,
        skill: LanguageSkill,
        level: CEFRLevel,
        promptAr: String,
        promptEn: String,
        audioText: String? = nil,
        options: [String] = [],
        correctIndex: Int? = nil,
        acceptedAnswers: [String] = [],
        correctSentence: String? = nil,
        explanationAr: String? = nil,
        relatedWordID: String? = nil
    ) {
        self.id = id
        self.type = type
        self.skill = skill
        self.level = level
        self.promptAr = promptAr
        self.promptEn = promptEn
        self.audioText = audioText
        self.options = options
        self.correctIndex = correctIndex
        self.acceptedAnswers = acceptedAnswers
        self.correctSentence = correctSentence
        self.explanationAr = explanationAr
        self.relatedWordID = relatedWordID
    }

    // فك ترميز متسامح: المفاتيح غير الموجودة تأخذ قيمًا افتراضية آمنة.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        type = try c.decode(QuizQuestionType.self, forKey: .type)
        skill = try c.decodeIfPresent(LanguageSkill.self, forKey: .skill) ?? .grammar
        level = try c.decodeIfPresent(CEFRLevel.self, forKey: .level) ?? .a1
        promptAr = try c.decodeIfPresent(String.self, forKey: .promptAr) ?? ""
        promptEn = try c.decodeIfPresent(String.self, forKey: .promptEn) ?? ""
        audioText = try c.decodeIfPresent(String.self, forKey: .audioText)
        options = try c.decodeIfPresent([String].self, forKey: .options) ?? []
        correctIndex = try c.decodeIfPresent(Int.self, forKey: .correctIndex)
        acceptedAnswers = try c.decodeIfPresent([String].self, forKey: .acceptedAnswers) ?? []
        correctSentence = try c.decodeIfPresent(String.self, forKey: .correctSentence)
        explanationAr = try c.decodeIfPresent(String.self, forKey: .explanationAr)
        relatedWordID = try c.decodeIfPresent(String.self, forKey: .relatedWordID)
    }

    /// الكلمات المخلوطة المعروضة في سؤال الترتيب.
    var scrambledWords: [String] {
        if !options.isEmpty { return options }
        return (correctSentence ?? promptEn)
            .split(separator: " ")
            .map(String.init)
    }
}

/// إجابة المستخدم على سؤال واحد.
struct QuizAnswer: Hashable, Sendable {
    let questionID: String
    let selectedIndex: Int?
    let textAnswer: String?
    let isCorrect: Bool
    let skill: LanguageSkill
    let relatedWordID: String?
    let answeredAt: Date

    init(
        questionID: String,
        selectedIndex: Int? = nil,
        textAnswer: String? = nil,
        isCorrect: Bool,
        skill: LanguageSkill,
        relatedWordID: String? = nil,
        answeredAt: Date = Date()
    ) {
        self.questionID = questionID
        self.selectedIndex = selectedIndex
        self.textAnswer = textAnswer
        self.isCorrect = isCorrect
        self.skill = skill
        self.relatedWordID = relatedWordID
        self.answeredAt = answeredAt
    }
}

/// نتيجة اختبار مكتمل.
struct QuizOutcome: Hashable, Sendable {
    let quizID: String
    let titleAr: String
    let answers: [QuizAnswer]
    let questionCount: Int
    let earnedXP: Int
    let finishedAt: Date

    var correctCount: Int { answers.filter(\.isCorrect).count }
    var wrongCount: Int { answers.count - correctCount }

    /// النسبة من 0 إلى 1.
    var score: Double {
        guard questionCount > 0 else { return 0 }
        return Double(correctCount) / Double(questionCount)
    }

    var scorePercent: Int { Int((score * 100).rounded()) }

    /// المهارات التي قلّت نسبة الصواب فيها عن 60%.
    var weakSkills: [LanguageSkill] {
        var totals: [LanguageSkill: (correct: Int, total: Int)] = [:]
        for answer in answers {
            var entry = totals[answer.skill] ?? (0, 0)
            entry.total += 1
            if answer.isCorrect { entry.correct += 1 }
            totals[answer.skill] = entry
        }
        return totals
            .filter { $0.value.total > 0 && Double($0.value.correct) / Double($0.value.total) < 0.6 }
            .map(\.key)
            .sorted { $0.rawValue < $1.rawValue }
    }
}
