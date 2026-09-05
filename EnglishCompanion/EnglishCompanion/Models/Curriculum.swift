import Foundation

/// مثال داخل الدرس.
struct LessonExample: Codable, Hashable, Identifiable, Sendable {
    let en: String
    let ar: String
    var id: String { en }
}

/// درس واحد داخل وحدة.
struct Lesson: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let order: Int
    let skill: LanguageSkill
    let titleEn: String
    let titleAr: String
    /// شرح مختصر بالعربية (فقرة واحدة قصيرة).
    let explanationAr: String
    /// نقاط سريعة يتذكرها المتعلّم.
    let keyPointsAr: [String]
    let examples: [LessonExample]
    /// نص القراءة لدروس القراءة.
    let readingPassage: String?
    /// النص المنطوق لدروس الاستماع (يُنطق عبر AVSpeechSynthesizer).
    let listeningScript: String?
    /// جمل يتدرب المستخدم على نطقها في دروس التحدث.
    let speakingPrompts: [String]
    /// موضوع الكتابة بالعربية لدروس الكتابة.
    let writingPromptAr: String?
    /// أسئلة التدريب في نهاية الدرس.
    let practice: [QuizQuestion]
    let estimatedMinutes: Int
    let xpReward: Int

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        order = try c.decodeIfPresent(Int.self, forKey: .order) ?? 1
        skill = try c.decodeIfPresent(LanguageSkill.self, forKey: .skill) ?? .grammar
        titleEn = try c.decodeIfPresent(String.self, forKey: .titleEn) ?? ""
        titleAr = try c.decodeIfPresent(String.self, forKey: .titleAr) ?? ""
        explanationAr = try c.decodeIfPresent(String.self, forKey: .explanationAr) ?? ""
        keyPointsAr = try c.decodeIfPresent([String].self, forKey: .keyPointsAr) ?? []
        examples = try c.decodeIfPresent([LessonExample].self, forKey: .examples) ?? []
        readingPassage = try c.decodeIfPresent(String.self, forKey: .readingPassage)
        listeningScript = try c.decodeIfPresent(String.self, forKey: .listeningScript)
        speakingPrompts = try c.decodeIfPresent([String].self, forKey: .speakingPrompts) ?? []
        writingPromptAr = try c.decodeIfPresent(String.self, forKey: .writingPromptAr)
        practice = try c.decodeIfPresent([QuizQuestion].self, forKey: .practice) ?? []
        estimatedMinutes = try c.decodeIfPresent(Int.self, forKey: .estimatedMinutes) ?? 5
        xpReward = try c.decodeIfPresent(Int.self, forKey: .xpReward) ?? XPRules.lesson
    }
}

/// وحدة تعليمية تحتوي على دروس ومفردات واختبار.
struct LearningUnit: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let order: Int
    let level: CEFRLevel
    let titleEn: String
    let titleAr: String
    let summaryAr: String
    let systemImage: String
    let lessons: [Lesson]
    let vocabulary: [VocabularyWord]
    /// اختبار نهاية الوحدة.
    let quiz: [QuizQuestion]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        order = try c.decodeIfPresent(Int.self, forKey: .order) ?? 1
        level = try c.decodeIfPresent(CEFRLevel.self, forKey: .level) ?? .a1
        titleEn = try c.decodeIfPresent(String.self, forKey: .titleEn) ?? ""
        titleAr = try c.decodeIfPresent(String.self, forKey: .titleAr) ?? ""
        summaryAr = try c.decodeIfPresent(String.self, forKey: .summaryAr) ?? ""
        systemImage = try c.decodeIfPresent(String.self, forKey: .systemImage) ?? "book"
        lessons = try c.decodeIfPresent([Lesson].self, forKey: .lessons) ?? []
        vocabulary = try c.decodeIfPresent([VocabularyWord].self, forKey: .vocabulary) ?? []
        quiz = try c.decodeIfPresent([QuizQuestion].self, forKey: .quiz) ?? []
    }

    var totalXP: Int {
        lessons.reduce(0) { $0 + $1.xpReward } + XPRules.quiz
    }
}

/// مستوى كامل مع وحداته — يقابل ملف JSON واحدًا في حزمة التطبيق.
struct CurriculumLevel: Codable, Identifiable, Hashable, Sendable {
    let level: CEFRLevel
    let units: [LearningUnit]

    var id: String { level.rawValue }

    var lessonCount: Int { units.reduce(0) { $0 + $1.lessons.count } }
    var wordCount: Int { units.reduce(0) { $0 + $1.vocabulary.count } }
}
