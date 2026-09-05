import XCTest
@testable import EnglishCompanion

/// اختبارات سلسلة الأيام المتتالية.
final class StreakCalculatorTests: XCTestCase {

    private let calendar = DateTools.calendar

    private func day(_ offset: Int, from base: Date) -> Date {
        calendar.date(byAdding: .day, value: offset, to: base)!
    }

    func testFirstEverActivityStartsAtOne() {
        let result = StreakCalculator.update(currentStreak: 0, lastActiveDay: nil)
        XCTAssertEqual(result.streak, 1)
        XCTAssertTrue(result.isNewDay)
        XCTAssertFalse(result.didBreak)
    }

    func testSameDayDoesNotIncrement() {
        let now = Date()
        let result = StreakCalculator.update(currentStreak: 4, lastActiveDay: now, today: now)
        XCTAssertEqual(result.streak, 4)
        XCTAssertFalse(result.isNewDay)
    }

    func testConsecutiveDayIncrements() {
        let today = Date()
        let yesterday = day(-1, from: today)
        let result = StreakCalculator.update(currentStreak: 6, lastActiveDay: yesterday, today: today)
        XCTAssertEqual(result.streak, 7)
        XCTAssertTrue(result.isNewDay)
    }

    func testGapResetsToOne() {
        let today = Date()
        let threeDaysAgo = day(-3, from: today)
        let result = StreakCalculator.update(currentStreak: 12, lastActiveDay: threeDaysAgo, today: today)
        XCTAssertEqual(result.streak, 1)
        XCTAssertTrue(result.didBreak)
    }

    func testFutureDateDoesNotCorruptStreak() {
        let today = Date()
        let tomorrow = day(1, from: today)
        let result = StreakCalculator.update(currentStreak: 5, lastActiveDay: tomorrow, today: today)
        XCTAssertEqual(result.streak, 5)
        XCTAssertFalse(result.isNewDay)
    }

    func testIsBroken() {
        let now = Date()
        XCTAssertFalse(StreakCalculator.isBroken(lastActiveDay: nil, now: now))
        XCTAssertFalse(StreakCalculator.isBroken(lastActiveDay: now, now: now))
        XCTAssertFalse(StreakCalculator.isBroken(lastActiveDay: day(-1, from: now), now: now))
        XCTAssertTrue(StreakCalculator.isBroken(lastActiveDay: day(-2, from: now), now: now))
    }

    func testDayKeyFormat() {
        var components = DateComponents()
        components.year = 2026
        components.month = 3
        components.day = 7
        let date = DateTools.calendar.date(from: components)!
        XCTAssertEqual(DateTools.dayKey(for: date), "2026-03-07")
    }
}
