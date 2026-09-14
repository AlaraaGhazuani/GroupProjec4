import XCTest
@testable import EnglishCompanion

/// اختبارات حساب المستوى ونقاط الخبرة.
final class LevelAndXPTests: XCTestCase {

    func testThresholdsAreIncreasing() {
        var previous = -1
        for level in CEFRLevel.allCases {
            let threshold = LevelCalculator.xpThreshold(for: level)
            XCTAssertGreaterThan(threshold, previous, "عتبة \(level.rawValue) يجب أن تكون أكبر مما قبلها")
            previous = threshold
        }
    }

    func testLevelForXP() {
        XCTAssertEqual(LevelCalculator.level(forXP: 0), .a1)
        XCTAssertEqual(LevelCalculator.level(forXP: 599), .a1)
        XCTAssertEqual(LevelCalculator.level(forXP: 600), .a2)
        XCTAssertEqual(LevelCalculator.level(forXP: 1799), .a2)
        XCTAssertEqual(LevelCalculator.level(forXP: 1800), .b1)
        XCTAssertEqual(LevelCalculator.level(forXP: 100_000), .c2)
    }

    func testProgressIsClampedBetweenZeroAndOne() {
        XCTAssertEqual(LevelCalculator.progress(xp: 0, level: .a1), 0, accuracy: 0.0001)
        XCTAssertEqual(LevelCalculator.progress(xp: 300, level: .a1), 0.5, accuracy: 0.0001)
        XCTAssertEqual(LevelCalculator.progress(xp: 600, level: .a1), 1, accuracy: 0.0001)
        // مستخدم في B1 بنقاط أقل من عتبته لا ينتج نسبة سالبة
        XCTAssertEqual(LevelCalculator.progress(xp: 0, level: .b1), 0, accuracy: 0.0001)
        // نقاط أعلى من السقف لا تتجاوز 1
        XCTAssertEqual(LevelCalculator.progress(xp: 99_999, level: .a1), 1, accuracy: 0.0001)
    }

    func testPromotionOnlyWhenCeilingReached() {
        XCTAssertFalse(LevelCalculator.shouldPromote(xp: 599, level: .a1))
        XCTAssertTrue(LevelCalculator.shouldPromote(xp: 600, level: .a1))
        // لا ترقية بعد أعلى مستوى
        XCTAssertFalse(LevelCalculator.shouldPromote(xp: 1_000_000, level: .c2))
    }

    func testStartingXPMatchesThreshold() {
        for level in CEFRLevel.allCases {
            XCTAssertEqual(LevelCalculator.startingXP(for: level),
                           LevelCalculator.xpThreshold(for: level))
            // بعد تطبيق نتيجة الاختبار يبدأ شريط التقدّم من الصفر لا من قيمة سالبة
            XCTAssertEqual(LevelCalculator.progress(xp: LevelCalculator.startingXP(for: level),
                                                    level: level), 0, accuracy: 0.0001)
        }
    }

    func testQuizXPRewardsAccuracy() {
        let perfect = XPRules.quizXP(correct: 5, total: 5)
        let half = XPRules.quizXP(correct: 2, total: 5)
        let zero = XPRules.quizXP(correct: 0, total: 5)
        XCTAssertGreaterThan(perfect, half)
        XCTAssertGreaterThan(half, zero)
        XCTAssertEqual(zero, XPRules.quiz)
        XCTAssertEqual(XPRules.quizXP(correct: 0, total: 0), 0)
    }

    func testReviewAndConversationXP() {
        XCTAssertEqual(XPRules.reviewXP(correct: 5), 5 * XPRules.reviewedWord)
        XCTAssertEqual(XPRules.reviewXP(correct: -3), 0)
        XCTAssertEqual(XPRules.conversationXP(userMessages: 0), 0)
        XCTAssertGreaterThan(XPRules.conversationXP(userMessages: 6),
                             XPRules.conversationXP(userMessages: 2))
        // المكافأة لا تنمو بلا حدود
        XCTAssertEqual(XPRules.conversationXP(userMessages: 50),
                       XPRules.conversationXP(userMessages: 10))
    }
}
