import Foundation

/// مزوّد تجريبي يعمل بالكامل دون إنترنت ودون أي مفتاح API.
///
/// ⚠️ هذا ليس ذكاءً اصطناعيًا. إنه محرّك قواعد وقوالب محدود، والتطبيق
/// يعرض للمستخدم بوضوح أنه في «الوضع التجريبي». الهدف منه:
///   • تشغيل التطبيق فورًا بعد التثبيت دون إعدادات.
///   • تطوير واجهات المحادثة واختبارها دون استهلاك مفاتيح.
/// عند إضافة مفتاح API من الإعدادات يُستبدل هذا المزوّد بالمزوّد الحقيقي تلقائيًا.
struct DemoAIProvider: AIProvider {
    let kind: AIProviderKind = .demo
    var isConfigured: Bool { true }

    func complete(_ request: AICompletionRequest) async throws -> String {
        // تأخير بسيط ليحاكي زمن الاستجابة ويُظهر مؤشر الكتابة في الواجهة.
        try? await Task.sleep(nanoseconds: 450_000_000)

        switch request.task {
        case .tutorReply:
            return try encode(tutorReply(for: request))
        case .conversationEvaluation:
            return try encode(evaluation(for: request))
        case .pronunciationFeedback:
            return try encode(pronunciation(for: request))
        }
    }

    // MARK: رد المعلّم

    private func tutorReply(for request: AICompletionRequest) -> AITutorReply {
        let context = request.context ?? TutorContext()
        let lastUserMessage = request.messages.last(where: { $0.role == .user })?.content ?? ""
        let corrections = OfflineGrammarChecker.check(lastUserMessage)
        let turn = request.messages.filter { $0.role == .user }.count

        let opener: String
        if corrections.isEmpty {
            opener = Self.praise(level: context.level, turn: turn)
        } else {
            opener = Self.gentleFix(level: context.level)
        }

        let question = Self.question(for: context, turn: turn, lastMessage: lastUserMessage)
        let reply = "\(opener) \(question)"

        return AITutorReply(
            reply: reply,
            replyAr: nil,
            corrections: corrections,
            newVocabulary: Self.suggestedWords(for: lastUserMessage, level: context.level),
            difficulty: context.level,
            followUpQuestion: question
        )
    }

    private static func praise(level: CEFRLevel, turn: Int) -> String {
        let options: [String]
        switch level {
        case .a1, .a2:
            options = ["Nice!", "Very good!", "Great job!", "Well done!"]
        case .b1, .b2:
            options = ["That's a good point.", "Nicely put.", "I see what you mean."]
        case .c1, .c2:
            options = ["That's well expressed.", "A thoughtful answer.", "Interesting perspective."]
        }
        return options[abs(turn) % options.count]
    }

    private static func gentleFix(level: CEFRLevel) -> String {
        switch level {
        case .a1, .a2: return "Almost! Look at the correction below, then try again."
        default: return "Good try — check the correction below and keep going."
        }
    }

    private static func question(for context: TutorContext, turn: Int, lastMessage: String) -> String {
        if let situation = context.scenarioSituation, !situation.isEmpty, turn <= 1 {
            return "Let's continue our situation. What would you like to say next?"
        }
        let simple = [
            "What is your name?",
            "Where do you live?",
            "What do you do every day?",
            "What is your favourite food?",
            "Do you have any brothers or sisters?"
        ]
        let intermediate = [
            "What did you do last weekend?",
            "Can you describe your city in three sentences?",
            "What are you planning to do next month?",
            "Which skill do you want to improve most, and why?"
        ]
        let advanced = [
            "How has technology changed the way you learn?",
            "What is one belief you have changed your mind about recently?",
            "If you could redesign your daily routine, what would you change?"
        ]
        let pool: [String]
        switch context.level {
        case .a1, .a2: pool = simple
        case .b1, .b2: pool = intermediate
        case .c1, .c2: pool = advanced
        }
        let index = Int((Hashing.fnv1a(lastMessage) &+ UInt64(max(0, turn))) % UInt64(pool.count))
        return pool[index]
    }

    private static func suggestedWords(for message: String, level: CEFRLevel) -> [AIVocabularySuggestion] {
        let words = TextTools.words(message)
        var suggestions: [AIVocabularySuggestion] = []
        if words.contains("food") || words.contains("eat") {
            suggestions.append(AIVocabularySuggestion(
                word: "delicious",
                meaningAr: "لذيذ",
                example: "This soup is delicious."
            ))
        }
        if words.contains("work") || words.contains("job") {
            suggestions.append(AIVocabularySuggestion(
                word: "colleague",
                meaningAr: "زميل عمل",
                example: "My colleague helped me today."
            ))
        }
        if words.contains("travel") || words.contains("trip") {
            suggestions.append(AIVocabularySuggestion(
                word: "journey",
                meaningAr: "رحلة",
                example: "The journey took six hours."
            ))
        }
        return Array(suggestions.prefix(level.index >= 2 ? 2 : 1))
    }

    // MARK: تقييم المحادثة

    private func evaluation(for request: AICompletionRequest) -> AIConversationEvaluation {
        let userMessages = request.messages.filter { $0.role == .user }.map(\.content)
        guard !userMessages.isEmpty else {
            return AIConversationEvaluation(
                grammar: 0, vocabulary: 0, fluency: 0, accuracy: 0,
                focusArea: .speaking,
                summaryAr: "لم تُسجَّل رسائل كافية لتقييم هذه المحادثة.",
                recommendationsAr: ["ابدأ محادثة جديدة وأرسل خمس رسائل على الأقل."]
            )
        }

        let allWords = userMessages.flatMap { TextTools.words($0) }
        let uniqueWords = Set(allWords)
        let mistakeCount = userMessages.reduce(0) { $0 + OfflineGrammarChecker.check($1).count }
        let averageLength = Double(allWords.count) / Double(userMessages.count)

        let grammar = clamp(100 - mistakeCount * 12)
        let vocabulary = clamp(Int((Double(uniqueWords.count) / max(1, Double(allWords.count))) * 100) + 25)
        let fluency = clamp(Int(min(averageLength / 12.0, 1.0) * 100))
        let accuracy = clamp((grammar + vocabulary) / 2)

        let scores: [(LanguageSkill, Int)] = [
            (.grammar, grammar), (.vocabulary, vocabulary), (.speaking, fluency)
        ]
        let focus = scores.min(by: { $0.1 < $1.1 })?.0 ?? .grammar

        return AIConversationEvaluation(
            grammar: grammar,
            vocabulary: vocabulary,
            fluency: fluency,
            accuracy: accuracy,
            focusArea: focus,
            summaryAr: "تقييم محسوب محليًا في الوضع التجريبي بناءً على \(userMessages.count) رسالة من رسائلك.",
            recommendationsAr: Self.recommendations(for: focus)
        )
    }

    private static func recommendations(for skill: LanguageSkill) -> [String] {
        switch skill {
        case .grammar:
            return [
                "راجع درس المضارع البسيط وزمن الماضي في وحدة القواعد.",
                "قبل الإرسال، اقرأ جملتك مرة أخرى وتأكد من زمن الفعل."
            ]
        case .vocabulary:
            return [
                "أضف خمس كلمات جديدة إلى المراجعة اليوم.",
                "حاول استخدام كلمة جديدة واحدة في كل رسالة."
            ]
        case .speaking:
            return [
                "اكتب جملًا أطول قليلًا، وحاول ربط جملتين بـ and أو because.",
                "استخدم زر الميكروفون لنطق إجاباتك بدل كتابتها."
            ]
        default:
            return ["واصل التدريب اليومي لخمس عشرة دقيقة."]
        }
    }

    // MARK: تقييم النطق

    private func pronunciation(for request: AICompletionRequest) -> AIPronunciationFeedback {
        let spoken = request.messages.last(where: { $0.role == .user })?.content ?? ""
        let target = request.referenceText ?? spoken

        let similarity = TextTools.similarity(target, spoken)
        let missing = TextTools.missingWords(target: target, spoken: spoken)
        let score = Int((similarity * 100).rounded())

        let mistakes = missing.prefix(4).map { word in
            AIPronunciationMistake(
                word: word,
                issueAr: "لم تُسمع هذه الكلمة بوضوح.",
                hintAr: "انطقها ببطء وحدها أولًا، ثم أعِد الجملة كاملة."
            )
        }

        let feedback: String
        switch score {
        case 90...100: feedback = "ممتاز! نطقك قريب جدًا من الجملة الصحيحة."
        case 70..<90: feedback = "جيد جدًا. ركّز على الكلمات المذكورة أدناه وأعد المحاولة."
        case 45..<70: feedback = "لا بأس. انطق الجملة ببطء أكبر وبصوت أوضح."
        default: feedback = "لم نتمكن من التقاط معظم الكلمات. اقترب من الميكروفون وأعد المحاولة في مكان هادئ."
        }

        return AIPronunciationFeedback(
            whatYouSaid: spoken,
            correctVersion: TextTools.sentenceCased(target),
            mistakes: Array(mistakes),
            feedbackAr: feedback,
            score: score
        )
    }

    // MARK: أدوات

    private func clamp(_ value: Int) -> Int { min(100, max(0, value)) }

    private func encode<T: Encodable>(_ value: T) throws -> String {
        let data = try JSONEncoder().encode(value)
        guard let text = String(data: data, encoding: .utf8) else {
            throw AppError.invalidResponse
        }
        return text
    }
}
