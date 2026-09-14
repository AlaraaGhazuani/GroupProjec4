import XCTest
@testable import EnglishCompanion

/// اختبارات محرك تحديد المستوى التكيّفي.
final class PlacementEngineTests: XCTestCase {

    /// بنك أسئلة تجريبي: ٤ أسئلة لكل مستوى موزعة على المهارات.
    private func makeBank() -> [QuizQuestion] {
        var bank: [QuizQuestion] = []
        let skills: [LanguageSkill] = [.grammar, .vocabulary, .reading, .listening]
        for level in CEFRLevel.allCases {
            for (index, skill) in skills.enumerated() {
                bank.append(QuizQuestion(
                    id: "\(level.rawValue)-\(index)",
                    type: .multipleChoice, skill: skill, level: level,
                    promptAr: "سؤال", promptEn: "Q",
                    options: ["a", "b"], correctIndex: 0
                ))
            }
        }
        return bank
    }

    private func answer(_ question: QuizQuestion, correct: Bool) -> QuizAnswer {
        QuizAnswer(
            questionID: question.id,
            selectedIndex: correct ? 0 : 1,
            isCorrect: correct,
            skill: question.skill
        )
    }

    func testEngineAsksTheRequestedNumberOfQuestions() {
        var engine = PlacementEngine(bank: makeBank(), totalQuestions: 12)
        var asked = 0
        while let question = engine.nextQuestion() {
            engine.record(answer(question, correct: true))
            asked += 1
            if asked > 50 { break }
        }
        XCTAssertEqual(asked, 12)
        XCTAssertTrue(engine.isFinished)
        XCTAssertEqual(engine.progress, 1, accuracy: 0.0001)
    }

    func testNoQuestionIsRepeated() {
        var engine = PlacementEngine(bank: makeBank(), totalQuestions: 20)
        var ids: [String] = []
        while let question = engine.nextQuestion() {
            ids.append(question.id)
            engine.record(answer(question, correct: Bool.random()))
        }
        XCTAssertEqual(ids.count, Set(ids).count, "تكرر سؤال في الاختبار")
    }

    func testAllCorrectLeadsToAHighLevel() {
        var engine = PlacementEngine(bank: makeBank(), totalQuestions: 20)
        while let question = engine.nextQuestion() {
            engine.record(answer(question, correct: true))
        }
        let result = engine.result()
        XCTAssertGreaterThanOrEqual(result.level, .b2, "الإجابات الصحيحة كلها يجب أن ترفع المستوى")
        XCTAssertEqual(result.correctCount, result.totalCount)
        XCTAssertEqual(result.scorePercent, 100)
    }

    func testAllWrongLeadsToA1() {
        var engine = PlacementEngine(bank: makeBank(), totalQuestions: 20)
        while let question = engine.nextQuestion() {
            engine.record(answer(question, correct: false))
        }
        let result = engine.result()
        XCTAssertEqual(result.level, .a1)
        XCTAssertEqual(result.correctCount, 0)
    }

    func testDifficultyRisesAfterTwoCorrectAnswers() {
        var engine = PlacementEngine(bank: makeBank(), totalQuestions: 20, startLevel: .a2)
        let startIndex = engine.currentLevelIndex
        for _ in 0..<2 {
            if let question = engine.nextQuestion() {
                engine.record(answer(question, correct: true))
            }
        }
        XCTAssertEqual(engine.currentLevelIndex, startIndex + 1)
    }

    func testDifficultyFallsAfterTwoWrongAnswers() {
        var engine = PlacementEngine(bank: makeBank(), totalQuestions: 20, startLevel: .b2)
        let startIndex = engine.currentLevelIndex
        for _ in 0..<2 {
            if let question = engine.nextQuestion() {
                engine.record(answer(question, correct: false))
            }
        }
        XCTAssertEqual(engine.currentLevelIndex, startIndex - 1)
    }

    func testSkillsAreCoveredNotJustOne() {
        var engine = PlacementEngine(bank: makeBank(), totalQuestions: 12)
        var skills: Set<LanguageSkill> = []
        while let question = engine.nextQuestion() {
            skills.insert(question.skill)
            engine.record(answer(question, correct: true))
        }
        XCTAssertGreaterThanOrEqual(skills.count, 3, "الاختبار يجب أن يغطي عدة مهارات")
    }

    func testEmptyBankIsHandledSafely() {
        var engine = PlacementEngine(bank: [], totalQuestions: 25)
        XCTAssertNil(engine.nextQuestion())
        let result = engine.result()
        XCTAssertEqual(result.level, .a1)
        XCTAssertEqual(result.totalCount, 0)
        XCTAssertEqual(result.scorePercent, 0)
    }
}
