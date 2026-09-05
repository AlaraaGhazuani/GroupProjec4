import Foundation

/// نتيجة اختبار تحديد المستوى.
struct PlacementResult: Sendable, Equatable {
    let level: CEFRLevel
    let correctCount: Int
    let totalCount: Int
    let skillAccuracy: [LanguageSkill: Double]
    let levelAccuracy: [CEFRLevel: Double]

    var scorePercent: Int {
        guard totalCount > 0 else { return 0 }
        return Int((Double(correctCount) / Double(totalCount) * 100).rounded())
    }

    /// المهارات التي تحتاج إلى تحسين (أقل من 60%).
    var weakSkills: [LanguageSkill] {
        skillAccuracy
            .filter { $0.value < 0.6 }
            .map(\.key)
            .sorted { $0.rawValue < $1.rawValue }
    }

    /// أقوى مهارة لدى المستخدم.
    var strongestSkill: LanguageSkill? {
        skillAccuracy.max { $0.value < $1.value }?.key
    }
}

/// محرك اختبار تحديد المستوى التكيّفي (Adaptive).
///
/// يبدأ من مستوى A2، ويصعد بعد إجابتين صحيحتين متتاليتين،
/// وينزل بعد إجابتين خاطئتين متتاليتين، مع محاولة توزيع الأسئلة
/// على كل المهارات (مفردات، قواعد، قراءة، استماع، تركيب جمل).
struct PlacementEngine: Sendable {

    let bank: [QuizQuestion]
    let totalQuestions: Int

    private(set) var askedIDs: [String] = []
    private(set) var answers: [QuizAnswer] = []
    private(set) var currentLevelIndex: Int
    private var streakCorrect = 0
    private var streakWrong = 0
    private var skillCounts: [LanguageSkill: Int] = [:]

    init(
        bank: [QuizQuestion],
        totalQuestions: Int = 25,
        startLevel: CEFRLevel = .a2
    ) {
        self.bank = bank
        self.totalQuestions = min(totalQuestions, max(1, bank.count))
        self.currentLevelIndex = startLevel.index
    }

    var askedCount: Int { askedIDs.count }
    var isFinished: Bool { answers.count >= totalQuestions }
    var progress: Double {
        guard totalQuestions > 0 else { return 1 }
        return Double(answers.count) / Double(totalQuestions)
    }
    var currentLevel: CEFRLevel {
        CEFRLevel.allCases[min(max(currentLevelIndex, 0), CEFRLevel.allCases.count - 1)]
    }

    /// يختار السؤال التالي حسب المستوى الحالي مع موازنة المهارات.
    mutating func nextQuestion() -> QuizQuestion? {
        guard !isFinished else { return nil }
        let asked = Set(askedIDs)

        // نبحث في المستوى الحالي ثم في المستويات المجاورة تدريجيًا.
        let order = levelSearchOrder()
        for level in order {
            let candidates = bank.filter { $0.level == level && !asked.contains($0.id) }
            guard !candidates.isEmpty else { continue }
            let chosen = leastUsedSkillQuestion(in: candidates)
            askedIDs.append(chosen.id)
            skillCounts[chosen.skill, default: 0] += 1
            return chosen
        }

        // احتياط: أي سؤال لم يُسأل بعد.
        if let fallback = bank.first(where: { !asked.contains($0.id) }) {
            askedIDs.append(fallback.id)
            skillCounts[fallback.skill, default: 0] += 1
            return fallback
        }
        return nil
    }

    /// يسجّل الإجابة ويعدّل المستوى الحالي.
    mutating func record(_ answer: QuizAnswer) {
        answers.append(answer)
        if answer.isCorrect {
            streakCorrect += 1
            streakWrong = 0
        } else {
            streakWrong += 1
            streakCorrect = 0
        }

        if streakCorrect >= 2 {
            currentLevelIndex = min(CEFRLevel.allCases.count - 1, currentLevelIndex + 1)
            streakCorrect = 0
        } else if streakWrong >= 2 {
            currentLevelIndex = max(0, currentLevelIndex - 1)
            streakWrong = 0
        }
    }

    /// يحسب النتيجة النهائية.
    func result() -> PlacementResult {
        let questionsByID = Dictionary(bank.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        var levelStats: [CEFRLevel: (correct: Int, total: Int)] = [:]
        var skillStats: [LanguageSkill: (correct: Int, total: Int)] = [:]

        for answer in answers {
            guard let question = questionsByID[answer.questionID] else { continue }
            var levelEntry = levelStats[question.level] ?? (0, 0)
            levelEntry.total += 1
            if answer.isCorrect { levelEntry.correct += 1 }
            levelStats[question.level] = levelEntry

            var skillEntry = skillStats[question.skill] ?? (0, 0)
            skillEntry.total += 1
            if answer.isCorrect { skillEntry.correct += 1 }
            skillStats[question.skill] = skillEntry
        }

        let correctCount = answers.filter(\.isCorrect).count
        let overallAccuracy = answers.isEmpty ? 0 : Double(correctCount) / Double(answers.count)

        var resolvedLevel = CEFRLevel.a1
        for level in CEFRLevel.allCases {
            guard let stats = levelStats[level], stats.total >= 2 else { continue }
            let accuracy = Double(stats.correct) / Double(stats.total)
            if accuracy >= 0.6 { resolvedLevel = level }
        }
        if overallAccuracy < 0.35 { resolvedLevel = .a1 }

        let levelAccuracy = levelStats.mapValues { stats in
            stats.total == 0 ? 0 : Double(stats.correct) / Double(stats.total)
        }
        let skillAccuracy = skillStats.mapValues { stats in
            stats.total == 0 ? 0 : Double(stats.correct) / Double(stats.total)
        }

        return PlacementResult(
            level: resolvedLevel,
            correctCount: correctCount,
            totalCount: answers.count,
            skillAccuracy: skillAccuracy,
            levelAccuracy: levelAccuracy
        )
    }

    // MARK: أدوات داخلية

    /// ترتيب البحث: المستوى الحالي ثم الأقرب فالأبعد.
    private func levelSearchOrder() -> [CEFRLevel] {
        let all = CEFRLevel.allCases
        let current = min(max(currentLevelIndex, 0), all.count - 1)
        var order: [CEFRLevel] = [all[current]]
        var offset = 1
        while order.count < all.count {
            if current - offset >= 0 { order.append(all[current - offset]) }
            if current + offset < all.count { order.append(all[current + offset]) }
            offset += 1
        }
        return order
    }

    /// يختار سؤالًا من المهارة الأقل استخدامًا حتى الآن (اختيار ثابت لا عشوائي).
    private func leastUsedSkillQuestion(in candidates: [QuizQuestion]) -> QuizQuestion {
        let sorted = candidates.sorted { lhs, rhs in
            let lhsCount = skillCounts[lhs.skill] ?? 0
            let rhsCount = skillCounts[rhs.skill] ?? 0
            if lhsCount != rhsCount { return lhsCount < rhsCount }
            return lhs.id < rhs.id
        }
        return sorted[0]
    }
}
