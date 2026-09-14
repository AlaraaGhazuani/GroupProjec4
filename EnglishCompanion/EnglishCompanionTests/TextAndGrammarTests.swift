import XCTest
@testable import EnglishCompanion

/// اختبارات الأدوات النصية ومدقق القواعد الذي يعمل دون إنترنت.
final class TextAndGrammarTests: XCTestCase {

    func testNormalisation() {
        XCTAssertEqual(TextTools.normalized("  Hello, World!  "), "hello world")
        XCTAssertEqual(TextTools.normalized("I don't know."), "i don't know")
        XCTAssertEqual(TextTools.normalized(""), "")
    }

    func testSimilarity() {
        XCTAssertEqual(TextTools.similarity("hello", "hello"), 1, accuracy: 0.0001)
        XCTAssertEqual(TextTools.similarity("", ""), 1, accuracy: 0.0001)
        XCTAssertLessThan(TextTools.similarity("hello", "world"), 0.5)
        XCTAssertGreaterThan(TextTools.similarity("I am a student", "I am a studen"), 0.9)
    }

    func testLevenshtein() {
        XCTAssertEqual(TextTools.levenshtein("cat", "cat"), 0)
        XCTAssertEqual(TextTools.levenshtein("cat", "cut"), 1)
        XCTAssertEqual(TextTools.levenshtein("", "abc"), 3)
    }

    func testMissingWords() {
        let missing = TextTools.missingWords(
            target: "I would like a window seat",
            spoken: "I would like a seat"
        )
        XCTAssertEqual(missing, ["window"])
    }

    func testSentenceCasing() {
        XCTAssertEqual(TextTools.sentenceCased("i went home"), "I went home.")
        XCTAssertEqual(TextTools.sentenceCased("Are you ready?"), "Are you ready?")
        XCTAssertEqual(TextTools.sentenceCased("   "), "")
    }

    func testDetectsAuxiliaryVerbMistakeInThePast() {
        let corrections = OfflineGrammarChecker.check("I am go to school yesterday.")
        XCTAssertFalse(corrections.isEmpty)
        let corrected = corrections.first?.corrected ?? ""
        XCTAssertTrue(corrected.lowercased().contains("went"),
                      "توقعنا تصحيحًا إلى went، لكن جاء: \(corrected)")
        XCTAssertFalse(corrections.first?.explanationAr.isEmpty ?? true, "لا بد من شرح بالعربية")
    }

    func testDetectsMissingThirdPersonS() {
        let corrections = OfflineGrammarChecker.check("She work in a bank")
        XCTAssertFalse(corrections.isEmpty)
        XCTAssertTrue((corrections.first?.corrected ?? "").lowercased().contains("works"))
    }

    func testDetectsArticleMistake() {
        let corrections = OfflineGrammarChecker.check("I saw a elephant")
        XCTAssertFalse(corrections.isEmpty)
        XCTAssertTrue((corrections.first?.corrected ?? "").lowercased().contains("an elephant"))
    }

    func testDetectsAgeExpression() {
        let corrections = OfflineGrammarChecker.check("I have 20 years")
        XCTAssertTrue(corrections.contains { $0.corrected.contains("years old") })
    }

    func testCorrectSentencesProduceNoNoise() {
        XCTAssertTrue(OfflineGrammarChecker.check("I went to school yesterday.").isEmpty)
        XCTAssertTrue(OfflineGrammarChecker.check("She works in a bank.").isEmpty)
        XCTAssertTrue(OfflineGrammarChecker.check("").isEmpty)
    }

    func testStableHashIsDeterministic() {
        XCTAssertEqual(Hashing.fnv1a("english"), Hashing.fnv1a("english"))
        XCTAssertNotEqual(Hashing.fnv1a("english"), Hashing.fnv1a("companion"))
    }
}
