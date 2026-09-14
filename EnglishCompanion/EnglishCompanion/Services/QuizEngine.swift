import Foundation

/// إجابة المستخدم الخام قبل التصحيح.
enum QuizResponse: Equatable, Sendable {
    case option(Int)
    case text(String)
    case ordered([String])
    case skipped
}

/// محرك تصحيح الأسئلة وحساب النتائج.
enum QuizEngine {

    /// يتحقق من صحة إجابة سؤال واحد.
    static func isCorrect(question: QuizQuestion, response: QuizResponse) -> Bool {
        switch response {
        case .skipped:
            return false

        case .option(let index):
            guard let correctIndex = question.correctIndex else { return false }
            return index == correctIndex

        case .text(let value):
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return false }
            if !question.acceptedAnswers.isEmpty {
                return TextTools.matches(answer: trimmed, accepted: question.acceptedAnswers)
            }
            if let correctIndex = question.correctIndex,
               question.options.indices.contains(correctIndex) {
                return TextTools.matches(answer: trimmed, accepted: [question.options[correctIndex]])
            }
            if let sentence = question.correctSentence {
                return TextTools.matches(answer: trimmed, accepted: [sentence], allowTypos: false)
            }
            return false

        case .ordered(let words):
            let built = words.joined(separator: " ")
            guard let sentence = question.correctSentence else { return false }
            return TextTools.normalized(built) == TextTools.normalized(sentence)
        }
    }

    /// يصحح السؤال ويعيد سجل الإجابة.
    static func evaluate(
        question: QuizQuestion,
        response: QuizResponse,
        at date: Date = Date()
    ) -> QuizAnswer {
        let correct = isCorrect(question: question, response: response)
        var selectedIndex: Int?
        var text: String?
        switch response {
        case .option(let index): selectedIndex = index
        case .text(let value): text = value
        case .ordered(let words): text = words.joined(separator: " ")
        case .skipped: break
        }
        return QuizAnswer(
            questionID: question.id,
            selectedIndex: selectedIndex,
            textAnswer: text,
            isCorrect: correct,
            skill: question.skill,
            relatedWordID: question.relatedWordID,
            answeredAt: date
        )
    }

    /// يبني نتيجة اختبار كاملة.
    static func outcome(
        quizID: String,
        titleAr: String,
        questions: [QuizQuestion],
        answers: [QuizAnswer],
        finishedAt: Date = Date()
    ) -> QuizOutcome {
        let correct = answers.filter(\.isCorrect).count
        return QuizOutcome(
            quizID: quizID,
            titleAr: titleAr,
            answers: answers,
            questionCount: questions.count,
            earnedXP: XPRules.quizXP(correct: correct, total: questions.count),
            finishedAt: finishedAt
        )
    }

    /// نص عربي يصف مستوى الأداء.
    static func performanceText(score: Double) -> String {
        switch score {
        case 0.9...: return "ممتاز! أداء رائع."
        case 0.75..<0.9: return "جيد جدًا، أنت على الطريق الصحيح."
        case 0.5..<0.75: return "جيد. راجع الأخطاء وستتحسن سريعًا."
        default: return "لا بأس، التكرار هو المفتاح. لنراجع معًا."
        }
    }

    /// يخلط خيارات السؤال بشكل ثابت لنفس السؤال، فلا يتغير الترتيب
    /// عند إعادة رسم الواجهة ولا بين تشغيل وآخر.
    static func stableShuffledIndices(count: Int, seed: String) -> [Int] {
        guard count > 1 else { return Array(0..<count) }
        var indices = Array(0..<count)
        var value = Hashing.fnv1a(seed) | 1
        for i in stride(from: indices.count - 1, to: 0, by: -1) {
            value = value &* 6364136223846793005 &+ 1442695040888963407
            let j = Int(value % UInt64(i + 1))
            indices.swapAt(i, j)
        }
        return indices
    }
}
