import XCTest
@testable import EnglishCompanion

/// اختبارات المحتوى التعليمي المرفق داخل التطبيق:
/// تتأكد أن ملفات JSON تُفكّ ترميزها فعلًا إلى نماذج Swift وأن بياناتها سليمة.
final class ContentIntegrityTests: XCTestCase {

    private var curriculum: CurriculumService!

    override func setUp() {
        super.setUp()
        // في اختبارات الوحدة المستضافة داخل التطبيق تكون الموارد في Bundle.main،
        // ونعود إلى حزمة الاختبار احتياطًا.
        let candidate = CurriculumService(bundle: .main)
        curriculum = candidate.isEmpty
            ? CurriculumService(bundle: Bundle(for: ContentIntegrityTests.self))
            : candidate
    }

    func testContentLoadsWithoutIssues() {
        XCTAssertFalse(curriculum.isEmpty, "لم يُحمَّل أي محتوى تعليمي")
        XCTAssertTrue(curriculum.loadingIssues.isEmpty,
                      "مشاكل تحميل: \(curriculum.loadingIssues)")
    }

    func testA1HasEightUnitsInOrder() {
        let units = curriculum.units(for: .a1)
        XCTAssertEqual(units.count, 8, "المستوى A1 يجب أن يحتوي على ٨ وحدات")
        XCTAssertEqual(units.map(\.order), Array(1...8))
        for unit in units {
            XCTAssertEqual(unit.level, .a1)
            XCTAssertFalse(unit.titleAr.isEmpty)
            XCTAssertFalse(unit.titleEn.isEmpty)
            XCTAssertFalse(unit.summaryAr.isEmpty)
            XCTAssertFalse(unit.lessons.isEmpty, "\(unit.id) بلا دروس")
            XCTAssertGreaterThanOrEqual(unit.vocabulary.count, 8, "\(unit.id) كلماته قليلة")
            XCTAssertFalse(unit.quiz.isEmpty, "\(unit.id) بلا اختبار")
        }
    }

    func testEveryLevelHasContent() {
        for level in CEFRLevel.allCases {
            let units = curriculum.units(for: level)
            XCTAssertFalse(units.isEmpty, "المستوى \(level.rawValue) فارغ")
            XCTAssertFalse(curriculum.words(for: level).isEmpty,
                           "المستوى \(level.rawValue) بلا مفردات")
        }
    }

    func testLessonsAreWellFormed() {
        for level in CEFRLevel.allCases {
            for unit in curriculum.units(for: level) {
                for lesson in unit.lessons {
                    XCTAssertFalse(lesson.titleAr.isEmpty, "\(lesson.id) بلا عنوان عربي")
                    XCTAssertFalse(lesson.explanationAr.isEmpty, "\(lesson.id) بلا شرح")
                    XCTAssertGreaterThan(lesson.estimatedMinutes, 0)
                    XCTAssertGreaterThan(lesson.xpReward, 0)
                    XCTAssertFalse(lesson.examples.isEmpty, "\(lesson.id) بلا أمثلة")
                    for example in lesson.examples {
                        XCTAssertFalse(example.en.isEmpty)
                        XCTAssertFalse(example.ar.isEmpty)
                    }
                }
            }
        }
    }

    func testAllIdentifiersAreUnique() {
        var unitIDs = Set<String>()
        var lessonIDs = Set<String>()
        var wordIDs = Set<String>()
        var questionIDs = Set<String>()

        for level in CEFRLevel.allCases {
            for unit in curriculum.units(for: level) {
                XCTAssertTrue(unitIDs.insert(unit.id).inserted, "معرّف وحدة مكرر: \(unit.id)")
                for word in unit.vocabulary {
                    XCTAssertTrue(wordIDs.insert(word.id).inserted, "معرّف كلمة مكرر: \(word.id)")
                    XCTAssertEqual(word.unitID, unit.id)
                }
                for lesson in unit.lessons {
                    XCTAssertTrue(lessonIDs.insert(lesson.id).inserted, "معرّف درس مكرر: \(lesson.id)")
                    for question in lesson.practice {
                        XCTAssertTrue(questionIDs.insert(question.id).inserted,
                                      "معرّف سؤال مكرر: \(question.id)")
                    }
                }
                for question in unit.quiz {
                    XCTAssertTrue(questionIDs.insert(question.id).inserted,
                                  "معرّف سؤال مكرر: \(question.id)")
                }
            }
        }
        XCTAssertGreaterThanOrEqual(wordIDs.count, 150)
        XCTAssertGreaterThanOrEqual(questionIDs.count, 200)
    }

    func testEveryQuestionIsAnswerable() {
        var checked = 0
        for level in CEFRLevel.allCases {
            for unit in curriculum.units(for: level) {
                let questions = unit.quiz + unit.lessons.flatMap(\.practice)
                for question in questions {
                    checked += 1
                    switch question.type {
                    case .multipleChoice, .trueFalse, .listening:
                        XCTAssertGreaterThanOrEqual(question.options.count, 2,
                                                    "\(question.id): خيارات ناقصة")
                        guard let index = question.correctIndex else {
                            return XCTFail("\(question.id): لا توجد إجابة صحيحة")
                        }
                        XCTAssertTrue(question.options.indices.contains(index),
                                      "\(question.id): فهرس الإجابة خارج النطاق")
                        if question.type == .listening {
                            XCTAssertNotNil(question.audioText, "\(question.id): بلا نص صوتي")
                        }
                    case .fillInBlank:
                        XCTAssertFalse(question.acceptedAnswers.isEmpty,
                                       "\(question.id): بلا إجابات مقبولة")
                    case .arrangeWords:
                        guard let sentence = question.correctSentence else {
                            return XCTFail("\(question.id): بلا جملة صحيحة")
                        }
                        XCTAssertEqual(
                            TextTools.words(question.scrambledWords.joined(separator: " ")).sorted(),
                            TextTools.words(sentence).sorted(),
                            "\(question.id): الكلمات المخلوطة لا تطابق الجملة"
                        )
                    }
                }
            }
        }
        XCTAssertGreaterThan(checked, 200)
    }

    func testCorrectAnswersActuallyPassTheQuizEngine() {
        for level in CEFRLevel.allCases {
            for unit in curriculum.units(for: level) {
                for question in unit.quiz + unit.lessons.flatMap(\.practice) {
                    let response: QuizResponse
                    switch question.type {
                    case .multipleChoice, .trueFalse, .listening:
                        response = .option(question.correctIndex ?? -1)
                    case .fillInBlank:
                        response = .text(question.acceptedAnswers.first ?? "")
                    case .arrangeWords:
                        response = .ordered(TextTools.words(question.correctSentence ?? ""))
                    }
                    XCTAssertTrue(
                        QuizEngine.isCorrect(question: question, response: response),
                        "\(question.id): الإجابة الصحيحة المخزّنة لا تُقبل من محرك التصحيح"
                    )
                }
            }
        }
    }

    func testRelatedWordIDsPointToRealWords() {
        let allWordIDs = Set(curriculum.allWords.map(\.id))
        for level in CEFRLevel.allCases {
            for unit in curriculum.units(for: level) {
                for question in unit.quiz + unit.lessons.flatMap(\.practice) {
                    if let wordID = question.relatedWordID {
                        XCTAssertTrue(allWordIDs.contains(wordID),
                                      "\(question.id) يشير إلى كلمة غير موجودة: \(wordID)")
                    }
                }
            }
        }
    }

    func testPlacementBankCoversAllLevelsAndSkills() {
        let bank = curriculum.placementBank
        XCTAssertGreaterThanOrEqual(bank.count, 24, "بنك تحديد المستوى صغير جدًا")
        for level in CEFRLevel.allCases {
            let count = bank.filter { $0.level == level }.count
            XCTAssertGreaterThanOrEqual(count, 3, "أسئلة المستوى \(level.rawValue) قليلة")
        }
        let skills = Set(bank.map(\.skill))
        XCTAssertGreaterThanOrEqual(skills.count, 4, "البنك لا يغطي مهارات كافية")
    }

    func testPlacementRunOnRealBankProducesAValidLevel() {
        var engine = PlacementEngine(bank: curriculum.placementBank, totalQuestions: 25)
        var asked = 0
        while let question = engine.nextQuestion() {
            asked += 1
            let correct = question.level <= .a2
            engine.record(QuizAnswer(
                questionID: question.id,
                isCorrect: correct,
                skill: question.skill
            ))
        }
        XCTAssertEqual(asked, 25)
        let result = engine.result()
        XCTAssertTrue(CEFRLevel.allCases.contains(result.level))
        XCTAssertLessThanOrEqual(result.level, .b1,
                                 "من يجيب على أسئلة A1/A2 فقط لا ينبغي أن يُصنَّف متقدمًا")
    }

    func testQuickQuizIsDeterministicAndSized() {
        let first = curriculum.quickQuiz(level: .a1, count: 5, seed: "2026-01-01")
        let second = curriculum.quickQuiz(level: .a1, count: 5, seed: "2026-01-01")
        XCTAssertEqual(first.map(\.id), second.map(\.id))
        XCTAssertEqual(first.count, 5)
    }

    func testLookupHelpers() {
        guard let unit = curriculum.units(for: .a1).first,
              let lesson = unit.lessons.first,
              let word = unit.vocabulary.first else {
            return XCTFail("محتوى A1 ناقص")
        }
        XCTAssertEqual(curriculum.unit(id: unit.id)?.id, unit.id)
        XCTAssertEqual(curriculum.lesson(id: lesson.id)?.id, lesson.id)
        XCTAssertEqual(curriculum.word(id: word.id)?.id, word.id)
        XCTAssertEqual(curriculum.unit(forLessonID: lesson.id)?.id, unit.id)
        XCTAssertNil(curriculum.word(id: "does-not-exist"))
    }
}
