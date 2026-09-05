import XCTest
@testable import EnglishCompanion

/// اختبارات جدولة المراجعة الذكية.
final class SpacedRepetitionTests: XCTestCase {

    private let now = Date()

    func testCorrectAnswerMovesUpABox() {
        let state = SpacedRepetitionState(box: 1, intervalDays: 1)
        let next = SpacedRepetitionScheduler.next(from: state, grade: .good, now: now)
        XCTAssertEqual(next.box, 2)
        XCTAssertEqual(next.repetitions, 1)
        XCTAssertGreaterThan(next.intervalDays, state.intervalDays)
    }

    func testForgettingResetsToFirstBox() {
        let state = SpacedRepetitionState(box: 4, easeFactor: 2.5, intervalDays: 14, repetitions: 6)
        let next = SpacedRepetitionScheduler.next(from: state, grade: .again, now: now)
        XCTAssertEqual(next.box, 0)
        XCTAssertEqual(next.repetitions, 0)
        XCTAssertEqual(next.lapses, 1)
        XCTAssertLessThan(next.easeFactor, state.easeFactor)
        XCTAssertEqual(next.intervalDays, 0, "الكلمة المنسية تعود في نفس اليوم")
    }

    func testEaseFactorStaysInRange() {
        var state = SpacedRepetitionState()
        for _ in 0..<25 {
            state = SpacedRepetitionScheduler.next(from: state, grade: .again, now: now)
        }
        XCTAssertGreaterThanOrEqual(state.easeFactor, SpacedRepetitionScheduler.minEase)

        var easy = SpacedRepetitionState()
        for _ in 0..<25 {
            easy = SpacedRepetitionScheduler.next(from: easy, grade: .easy, now: now)
        }
        XCTAssertLessThanOrEqual(easy.easeFactor, SpacedRepetitionScheduler.maxEase)
        XCTAssertEqual(easy.box, SpacedRepetitionScheduler.maxBox)
    }

    func testIntervalsFollowTheExpectedLadder() {
        var state = SpacedRepetitionState()
        var intervals: [Int] = []
        for _ in 0..<5 {
            state = SpacedRepetitionScheduler.next(from: state, grade: .good, now: now)
            intervals.append(state.intervalDays)
        }
        // اليوم ← غدًا ← ٣ أيام ← أسبوع ← أسبوعان ← شهر
        XCTAssertEqual(intervals.first, 1)
        XCTAssertTrue(intervals == intervals.sorted(), "الفواصل يجب أن تتزايد: \(intervals)")
        XCTAssertGreaterThanOrEqual(intervals.last ?? 0, 25)
    }

    func testDueDateIsInTheFutureForCorrectAnswers() {
        let next = SpacedRepetitionScheduler.next(from: SpacedRepetitionState(), grade: .good, now: now)
        XCTAssertGreaterThan(next.dueDate, now)
    }

    func testHardReducesBoxButKeepsProgress() {
        let state = SpacedRepetitionState(box: 3, repetitions: 4)
        let next = SpacedRepetitionScheduler.next(from: state, grade: .hard, now: now)
        XCTAssertEqual(next.box, 2)
        XCTAssertEqual(next.repetitions, 5)
        XCTAssertEqual(next.lapses, 0)
    }

    func testPriorityFavoursOverdueAndWeakWords() {
        let old = Date(timeIntervalSinceNow: -5 * 86_400)
        let overdueWeak = SpacedRepetitionScheduler.priority(
            box: 0, lapses: 3, wrongCount: 4, dueDate: old, now: now)
        let freshStrong = SpacedRepetitionScheduler.priority(
            box: 5, lapses: 0, wrongCount: 0, dueDate: now, now: now)
        XCTAssertGreaterThan(overdueWeak, freshStrong)
    }

    func testDueDescriptionIsArabicAndStable() {
        XCTAssertEqual(SpacedRepetitionScheduler.dueDescription(intervalDays: 0), "اليوم")
        XCTAssertEqual(SpacedRepetitionScheduler.dueDescription(intervalDays: 1), "غدًا")
        XCTAssertEqual(SpacedRepetitionScheduler.dueDescription(intervalDays: 7), "بعد أسبوع")
        XCTAssertEqual(SpacedRepetitionScheduler.dueDescription(intervalDays: 40), "بعد شهر")
    }
}
