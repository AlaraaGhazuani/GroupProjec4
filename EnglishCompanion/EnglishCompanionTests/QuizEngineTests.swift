import XCTest
@testable import EnglishCompanion

/// اختبارات تصحيح الأسئلة وحساب النتائج.
final class QuizEngineTests: XCTestCase {

    private func multipleChoice() -> QuizQuestion {
        QuizQuestion(
            id: "q-mc", type: .multipleChoice, skill: .grammar, level: .a1,
            promptAr: "اختر الإجابة", promptEn: "She ___ a doctor.",
            options: ["am", "is", "are"], correctIndex: 1
        )
    }

    private func fillInBlank() -> QuizQuestion {
        QuizQuestion(
            id: "q-fib", type: .fillInBlank, skill: .grammar, level: .a1,
            promptAr: "أكمل", promptEn: "I ___ a student.",
            acceptedAnswers: ["am", "'m"]
        )
    }

    private func arrangeWords() -> QuizQuestion {
        QuizQuestion(
            id: "q-arr", type: .arrangeWords, skill: .grammar, level: .a1,
            promptAr: "رتّب", promptEn: "",
            options: ["student", "a", "I", "am"],
            correctSentence: "I am a student."
        )
    }

    func testMultipleChoiceGrading() {
        let question = multipleChoice()
        XCTAssertTrue(QuizEngine.isCorrect(question: question, response: .option(1)))
        XCTAssertFalse(QuizEngine.isCorrect(question: question, response: .option(0)))
        XCTAssertFalse(QuizEngine.isCorrect(question: question, response: .skipped))
    }

    func testFillInBlankAcceptsAnyAcceptedAnswerAndIgnoresCase() {
        let question = fillInBlank()
        XCTAssertTrue(QuizEngine.isCorrect(question: question, response: .text("am")))
        XCTAssertTrue(QuizEngine.isCorrect(question: question, response: .text("  AM  ")))
        XCTAssertTrue(QuizEngine.isCorrect(question: question, response: .text("'m")))
        XCTAssertFalse(QuizEngine.isCorrect(question: question, response: .text("is")))
        XCTAssertFalse(QuizEngine.isCorrect(question: question, response: .text("")))
    }

    func testFillInBlankToleratesOneTypoInLongWords() {
        let question = QuizQuestion(
            id: "q", type: .fillInBlank, skill: .vocabulary, level: .a2,
            promptAr: "أكمل", promptEn: "___",
            acceptedAnswers: ["beautiful"]
        )
        XCTAssertTrue(QuizEngine.isCorrect(question: question, response: .text("beautifu")))
        XCTAssertFalse(QuizEngine.isCorrect(question: question, response: .text("bea")))
    }

    func testArrangeWordsIgnoresPunctuationAndCase() {
        let question = arrangeWords()
        XCTAssertTrue(QuizEngine.isCorrect(question: question, response: .ordered(["I", "am", "a", "student"])))
        XCTAssertTrue(QuizEngine.isCorrect(question: question, response: .ordered(["i", "AM", "a", "student"])))
        XCTAssertFalse(QuizEngine.isCorrect(question: question, response: .ordered(["a", "student", "I", "am"])))
    }

    func testOutcomeScoresAndWeakSkills() {
        let grammar = multipleChoice()
        let vocabulary = QuizQuestion(
            id: "q-v", type: .multipleChoice, skill: .vocabulary, level: .a1,
            promptAr: "معنى", promptEn: "book", options: ["كتاب", "باب"], correctIndex: 0
        )
        let answers = [
            QuizEngine.evaluate(question: grammar, response: .option(1)),      // صحيح
            QuizEngine.evaluate(question: vocabulary, response: .option(1))    // خطأ
        ]
        let outcome = QuizEngine.outcome(
            quizID: "t", titleAr: "اختبار",
            questions: [grammar, vocabulary], answers: answers
        )
        XCTAssertEqual(outcome.correctCount, 1)
        XCTAssertEqual(outcome.wrongCount, 1)
        XCTAssertEqual(outcome.scorePercent, 50)
        XCTAssertEqual(outcome.weakSkills, [.vocabulary])
        XCTAssertGreaterThan(outcome.earnedXP, 0)
    }

    func testEmptyQuizDoesNotDivideByZero() {
        let outcome = QuizEngine.outcome(quizID: "e", titleAr: "فارغ", questions: [], answers: [])
        XCTAssertEqual(outcome.score, 0)
        XCTAssertEqual(outcome.scorePercent, 0)
    }

    func testStableShuffleIsDeterministicAndComplete() {
        let first = QuizEngine.stableShuffledIndices(count: 4, seed: "abc")
        let second = QuizEngine.stableShuffledIndices(count: 4, seed: "abc")
        let other = QuizEngine.stableShuffledIndices(count: 4, seed: "xyz")
        XCTAssertEqual(first, second, "نفس البذرة يجب أن تعطي نفس الترتيب")
        XCTAssertEqual(Set(first), Set(0..<4), "كل الفهارس موجودة مرة واحدة")
        XCTAssertEqual(QuizEngine.stableShuffledIndices(count: 1, seed: "a"), [0])
        XCTAssertEqual(QuizEngine.stableShuffledIndices(count: 0, seed: "a"), [])
        XCTAssertNotEqual(first, other)
    }

    func testAnswerCarriesWordIDForReviewSystem() {
        let question = QuizQuestion(
            id: "q", type: .multipleChoice, skill: .vocabulary, level: .a1,
            promptAr: "معنى", promptEn: "travel", options: ["السفر", "الأكل"],
            correctIndex: 0, relatedWordID: "a1-u8-w1"
        )
        let answer = QuizEngine.evaluate(question: question, response: .option(1))
        XCTAssertFalse(answer.isCorrect)
        XCTAssertEqual(answer.relatedWordID, "a1-u8-w1")
    }
}
