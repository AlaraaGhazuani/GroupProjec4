import Foundation

/// أدوات التاريخ المستخدمة في السلسلة اليومية وسجلات التقدّم.
enum DateTools {

    /// تقويم محلي ثابت الاستخدام في التطبيق كله.
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "ar")
        calendar.timeZone = TimeZone.current
        return calendar
    }

    /// مفتاح اليوم بصيغة yyyy-MM-dd (بأرقام لاتينية دائمًا).
    static func dayKey(for date: Date, calendar: Calendar = DateTools.calendar) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 2000
        let month = components.month ?? 1
        let day = components.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    static func startOfDay(_ date: Date, calendar: Calendar = DateTools.calendar) -> Date {
        calendar.startOfDay(for: date)
    }

    /// عدد الأيام الكاملة بين يومين (بحسب بداية اليوم).
    static func dayDifference(from: Date, to: Date, calendar: Calendar = DateTools.calendar) -> Int {
        let start = calendar.startOfDay(for: from)
        let end = calendar.startOfDay(for: to)
        return calendar.dateComponents([.day], from: start, to: end).day ?? 0
    }

    static func isSameDay(_ lhs: Date, _ rhs: Date, calendar: Calendar = DateTools.calendar) -> Bool {
        calendar.isDate(lhs, inSameDayAs: rhs)
    }

    /// اسم اليوم بالعربية (السبت، الأحد ...).
    static func arabicWeekdayName(for date: Date, calendar: Calendar = DateTools.calendar) -> String {
        let names = ["الأحد", "الإثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"]
        let index = calendar.component(.weekday, from: date) - 1
        guard names.indices.contains(index) else { return "" }
        return names[index]
    }

    /// حرف واحد لاسم اليوم (للعرض في شريط السلسلة).
    static func arabicWeekdayInitial(for date: Date, calendar: Calendar = DateTools.calendar) -> String {
        let names = ["ح", "ن", "ث", "ر", "خ", "ج", "س"]
        let index = calendar.component(.weekday, from: date) - 1
        guard names.indices.contains(index) else { return "" }
        return names[index]
    }

    /// يحوّل عدد الثواني إلى نص عربي مختصر: "١٢ دقيقة".
    static func minutesText(fromSeconds seconds: Int) -> String {
        let minutes = max(0, seconds) / 60
        if minutes == 0 { return "أقل من دقيقة" }
        if minutes == 1 { return "دقيقة واحدة" }
        if minutes == 2 { return "دقيقتان" }
        if minutes <= 10 { return "\(minutes) دقائق" }
        return "\(minutes) دقيقة"
    }
}
