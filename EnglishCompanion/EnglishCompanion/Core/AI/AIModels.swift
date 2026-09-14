import Foundation

// MARK: - النماذج المهيكلة لردود الذكاء الاصطناعي
//
// كل رد من المزوّد يُطلب بصيغة JSON ويُفكّ ترميزه إلى هذه الأنواع،
// بدل الاعتماد على تحليل نصوص هشّ.

/// رسالة في سياق المحادثة المُرسل إلى المزوّد.
struct AIChatMessage: Codable, Hashable, Sendable {
    let role: ChatRole
    let content: String

    init(role: ChatRole, content: String) {
        self.role = role
        self.content = content
    }
}

/// تصحيح واحد لخطأ في جملة المستخدم.
struct AICorrection: Codable, Hashable, Sendable, Identifiable {
    let original: String
    let corrected: String
    let explanationAr: String
    let kind: String?

    var id: String { original + "|" + corrected }

    enum CodingKeys: String, CodingKey {
        case original, corrected, explanationAr, kind
    }

    init(original: String, corrected: String, explanationAr: String, kind: String? = nil) {
        self.original = original
        self.corrected = corrected
        self.explanationAr = explanationAr
        self.kind = kind
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        original = try c.decodeIfPresent(String.self, forKey: .original) ?? ""
        corrected = try c.decodeIfPresent(String.self, forKey: .corrected) ?? ""
        explanationAr = try c.decodeIfPresent(String.self, forKey: .explanationAr) ?? ""
        kind = try c.decodeIfPresent(String.self, forKey: .kind)
    }

    var isMeaningful: Bool {
        !original.isEmpty && !corrected.isEmpty &&
        original.compare(corrected, options: [.caseInsensitive]) != .orderedSame
    }
}

/// كلمة جديدة يقترح المعلّم إضافتها إلى قائمة المراجعة.
struct AIVocabularySuggestion: Codable, Hashable, Sendable, Identifiable {
    let word: String
    let meaningAr: String
    let example: String

    var id: String { word.lowercased() }

    enum CodingKeys: String, CodingKey {
        case word, meaningAr, example
    }

    init(word: String, meaningAr: String, example: String) {
        self.word = word
        self.meaningAr = meaningAr
        self.example = example
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        word = try c.decodeIfPresent(String.self, forKey: .word) ?? ""
        meaningAr = try c.decodeIfPresent(String.self, forKey: .meaningAr) ?? ""
        example = try c.decodeIfPresent(String.self, forKey: .example) ?? ""
    }
}

/// الرد الكامل للمعلّم الذكي على رسالة المستخدم.
struct AITutorReply: Codable, Hashable, Sendable {
    let reply: String
    let replyAr: String?
    let corrections: [AICorrection]
    let newVocabulary: [AIVocabularySuggestion]
    let difficulty: CEFRLevel?
    let followUpQuestion: String?

    enum CodingKeys: String, CodingKey {
        case reply, replyAr, corrections, newVocabulary, difficulty, followUpQuestion
    }

    init(
        reply: String,
        replyAr: String? = nil,
        corrections: [AICorrection] = [],
        newVocabulary: [AIVocabularySuggestion] = [],
        difficulty: CEFRLevel? = nil,
        followUpQuestion: String? = nil
    ) {
        self.reply = reply
        self.replyAr = replyAr
        self.corrections = corrections
        self.newVocabulary = newVocabulary
        self.difficulty = difficulty
        self.followUpQuestion = followUpQuestion
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        reply = try c.decodeIfPresent(String.self, forKey: .reply) ?? ""
        replyAr = try c.decodeIfPresent(String.self, forKey: .replyAr)
        corrections = (try c.decodeIfPresent([AICorrection].self, forKey: .corrections) ?? [])
            .filter(\.isMeaningful)
        newVocabulary = (try c.decodeIfPresent([AIVocabularySuggestion].self, forKey: .newVocabulary) ?? [])
            .filter { !$0.word.isEmpty }
        if let decoded = try? c.decodeIfPresent(CEFRLevel.self, forKey: .difficulty) {
            difficulty = decoded
        } else {
            difficulty = nil
        }
        followUpQuestion = try c.decodeIfPresent(String.self, forKey: .followUpQuestion)
    }
}

/// تقييم نهاية المحادثة.
struct AIConversationEvaluation: Codable, Hashable, Sendable {
    let grammar: Int
    let vocabulary: Int
    let fluency: Int
    let accuracy: Int
    let focusArea: LanguageSkill
    let summaryAr: String
    let recommendationsAr: [String]

    enum CodingKeys: String, CodingKey {
        case grammar, vocabulary, fluency, accuracy, focusArea, summaryAr, recommendationsAr
    }

    init(
        grammar: Int,
        vocabulary: Int,
        fluency: Int,
        accuracy: Int,
        focusArea: LanguageSkill,
        summaryAr: String,
        recommendationsAr: [String]
    ) {
        self.grammar = grammar
        self.vocabulary = vocabulary
        self.fluency = fluency
        self.accuracy = accuracy
        self.focusArea = focusArea
        self.summaryAr = summaryAr
        self.recommendationsAr = recommendationsAr
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func clamped(_ key: CodingKeys) -> Int {
            let raw: Int
            if let value = try? c.decodeIfPresent(Int.self, forKey: key), let value {
                raw = value
            } else if let text = try? c.decodeIfPresent(String.self, forKey: key), let text {
                raw = Int(text.filter(\.isNumber)) ?? 0
            } else {
                raw = 0
            }
            return min(100, max(0, raw))
        }
        grammar = clamped(.grammar)
        vocabulary = clamped(.vocabulary)
        fluency = clamped(.fluency)
        accuracy = clamped(.accuracy)
        if let decoded = try? c.decodeIfPresent(LanguageSkill.self, forKey: .focusArea), let decoded {
            focusArea = decoded
        } else {
            focusArea = .grammar
        }
        summaryAr = try c.decodeIfPresent(String.self, forKey: .summaryAr) ?? ""
        recommendationsAr = try c.decodeIfPresent([String].self, forKey: .recommendationsAr) ?? []
    }

    var averageScore: Int {
        (grammar + vocabulary + fluency + accuracy) / 4
    }
}

/// خطأ نطق واحد.
struct AIPronunciationMistake: Codable, Hashable, Sendable, Identifiable {
    let word: String
    let issueAr: String
    let hintAr: String

    var id: String { word + issueAr }

    enum CodingKeys: String, CodingKey { case word, issueAr, hintAr }

    init(word: String, issueAr: String, hintAr: String) {
        self.word = word
        self.issueAr = issueAr
        self.hintAr = hintAr
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        word = try c.decodeIfPresent(String.self, forKey: .word) ?? ""
        issueAr = try c.decodeIfPresent(String.self, forKey: .issueAr) ?? ""
        hintAr = try c.decodeIfPresent(String.self, forKey: .hintAr) ?? ""
    }
}

/// نتيجة تقييم النطق بعد تحويل الصوت إلى نص.
struct AIPronunciationFeedback: Codable, Hashable, Sendable {
    let whatYouSaid: String
    let correctVersion: String
    let mistakes: [AIPronunciationMistake]
    let feedbackAr: String
    let score: Int

    enum CodingKeys: String, CodingKey {
        case whatYouSaid, correctVersion, mistakes, feedbackAr, score
    }

    init(
        whatYouSaid: String,
        correctVersion: String,
        mistakes: [AIPronunciationMistake] = [],
        feedbackAr: String,
        score: Int
    ) {
        self.whatYouSaid = whatYouSaid
        self.correctVersion = correctVersion
        self.mistakes = mistakes
        self.feedbackAr = feedbackAr
        self.score = score
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        whatYouSaid = try c.decodeIfPresent(String.self, forKey: .whatYouSaid) ?? ""
        correctVersion = try c.decodeIfPresent(String.self, forKey: .correctVersion) ?? ""
        mistakes = try c.decodeIfPresent([AIPronunciationMistake].self, forKey: .mistakes) ?? []
        feedbackAr = try c.decodeIfPresent(String.self, forKey: .feedbackAr) ?? ""
        let raw = try c.decodeIfPresent(Int.self, forKey: .score) ?? 0
        score = min(100, max(0, raw))
    }
}

/// السياق التعليمي الذي يُبنى منه System Prompt.
struct TutorContext: Sendable, Hashable {
    var learnerName: String
    var level: CEFRLevel
    var mode: ConversationMode
    var scenarioSituation: String?
    /// الكلمات التي يتعلمها المستخدم حاليًا.
    var focusWords: [String]
    /// أخطاء سابقة متكررة (بالإنجليزية) ليتجنبها المعلّم أو يعالجها.
    var recentMistakes: [String]
    /// المهارات الضعيفة حسب آخر اختبارات.
    var weakSkills: [LanguageSkill]
    var dailyGoalMinutes: Int
    var streakDays: Int

    init(
        learnerName: String = "",
        level: CEFRLevel = .a1,
        mode: ConversationMode = .freeChat,
        scenarioSituation: String? = nil,
        focusWords: [String] = [],
        recentMistakes: [String] = [],
        weakSkills: [LanguageSkill] = [],
        dailyGoalMinutes: Int = 15,
        streakDays: Int = 0
    ) {
        self.learnerName = learnerName
        self.level = level
        self.mode = mode
        self.scenarioSituation = scenarioSituation
        self.focusWords = focusWords
        self.recentMistakes = recentMistakes
        self.weakSkills = weakSkills
        self.dailyGoalMinutes = dailyGoalMinutes
        self.streakDays = streakDays
    }
}
