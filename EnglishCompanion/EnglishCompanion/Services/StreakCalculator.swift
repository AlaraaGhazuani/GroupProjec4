import Foundation

/// حساب سلسلة الأيام المتتالية.
enum StreakCalculator {

    struct Result: Equatable, Sendable {
        var streak: Int
        var isNewDay: Bool
        var didBreak: Bool
    }

    /// يحدّث السلسلة عند تسجيل نشاط في `today`.
    /// - نفس اليوم: لا تغيير.
    /// - اليوم التالي مباشرة: +1.
    /// - فجوة يومين فأكثر (أو أول مرة): تبدأ من 1.
    static func update(
        currentStreak: Int,
        lastActiveDay: Date?,
        today: Date = Date(),
        calendar: Calendar = DateTools.calendar
    ) -> Result {
        guard let lastActiveDay else {
            return Result(streak: 1, isNewDay: true, didBreak: false)
        }
        let difference = DateTools.dayDifference(from: lastActiveDay, to: today, calendar: calendar)
        switch difference {
        case ..<0:
            // تاريخ في المستقبل (تغيير ساعة الجهاز) — نُبقي القيمة الحالية.
            return Result(streak: max(1, currentStreak), isNewDay: false, didBreak: false)
        case 0:
            return Result(streak: max(1, currentStreak), isNewDay: false, didBreak: false)
        case 1:
            return Result(streak: max(1, currentStreak) + 1, isNewDay: true, didBreak: false)
        default:
            return Result(streak: 1, isNewDay: true, didBreak: currentStreak > 0)
        }
    }

    /// هل انقطعت السلسلة بمرور الوقت دون تسجيل نشاط؟
    static func isBroken(
        lastActiveDay: Date?,
        now: Date = Date(),
        calendar: Calendar = DateTools.calendar
    ) -> Bool {
        guard let lastActiveDay else { return false }
        return DateTools.dayDifference(from: lastActiveDay, to: now, calendar: calendar) > 1
    }
}
