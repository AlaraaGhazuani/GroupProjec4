import Foundation

/// تقييم المستخدم لكلمة أثناء المراجعة.
enum ReviewGrade: String, Sendable, CaseIterable {
    /// نسيتها تمامًا.
    case again
    /// تذكرتها بصعوبة.
    case hard
    /// تذكرتها.
    case good
    /// سهلة جدًا.
    case easy

    var titleAr: String {
        switch self {
        case .again: return "نسيتها"
        case .hard: return "صعبة"
        case .good: return "تذكرتها"
        case .easy: return "سهلة"
        }
    }

    var systemImage: String {
        switch self {
        case .again: return "arrow.counterclockwise"
        case .hard: return "tortoise"
        case .good: return "checkmark"
        case .easy: return "hare"
        }
    }

    var isCorrect: Bool { self != .again }
}

/// حالة التكرار المتباعد لكلمة واحدة.
struct SpacedRepetitionState: Equatable, Sendable {
    var box: Int
    var easeFactor: Double
    var intervalDays: Int
    var repetitions: Int
    var lapses: Int
    var dueDate: Date

    init(
        box: Int = 0,
        easeFactor: Double = 2.5,
        intervalDays: Int = 0,
        repetitions: Int = 0,
        lapses: Int = 0,
        dueDate: Date = Date()
    ) {
        self.box = box
        self.easeFactor = easeFactor
        self.intervalDays = intervalDays
        self.repetitions = repetitions
        self.lapses = lapses
        self.dueDate = dueDate
    }
}

/// جدولة المراجعة الذكية (Spaced Repetition) على طريقة صناديق ليتنر
/// مع معامل سهولة مستوحى من SM-2.
///
/// الفواصل الأساسية: اليوم ← غدًا ← بعد ٣ أيام ← بعد أسبوع ← بعد أسبوعين ← بعد شهر.
enum SpacedRepetitionScheduler {

    static let intervals: [Int] = [0, 1, 3, 7, 14, 30]
    static let maxBox = 5
    static let minEase = 1.3
    static let maxEase = 2.8

    /// يحسب الحالة التالية بعد إجابة المستخدم.
    static func next(
        from state: SpacedRepetitionState,
        grade: ReviewGrade,
        now: Date = Date(),
        calendar: Calendar = DateTools.calendar
    ) -> SpacedRepetitionState {
        var result = state

        switch grade {
        case .again:
            result.box = 0
            result.lapses += 1
            result.repetitions = 0
            result.easeFactor = max(minEase, state.easeFactor - 0.20)
        case .hard:
            result.box = max(0, state.box - 1)
            result.repetitions += 1
            result.easeFactor = max(minEase, state.easeFactor - 0.05)
        case .good:
            result.box = min(maxBox, state.box + 1)
            result.repetitions += 1
        case .easy:
            result.box = min(maxBox, state.box + 2)
            result.repetitions += 1
            result.easeFactor = min(maxEase, state.easeFactor + 0.10)
        }

        let baseInterval = intervals[min(result.box, intervals.count - 1)]
        let adjusted: Int
        if baseInterval <= 1 {
            adjusted = baseInterval
        } else {
            adjusted = max(1, Int((Double(baseInterval) * (result.easeFactor / 2.5)).rounded()))
        }
        result.intervalDays = adjusted

        if adjusted == 0 {
            // تعود بعد قليل في نفس الجلسة.
            result.dueDate = now.addingTimeInterval(10 * 60)
        } else {
            let startOfToday = calendar.startOfDay(for: now)
            result.dueDate = calendar.date(byAdding: .day, value: adjusted, to: startOfToday) ?? now
        }
        return result
    }

    /// أولوية الكلمة في طابور المراجعة: الأعلى يظهر أولًا.
    /// تعتمد على التأخير عن موعدها، وضعف الحفظ، وعدد الأخطاء.
    static func priority(
        box: Int,
        lapses: Int,
        wrongCount: Int,
        dueDate: Date,
        now: Date = Date()
    ) -> Double {
        let overdueDays = max(0, Double(DateTools.dayDifference(from: dueDate, to: now)))
        let boxPenalty = Double(maxBox - min(box, maxBox)) * 2.0
        return overdueDays * 3.0 + boxPenalty + Double(lapses) * 1.5 + Double(wrongCount)
    }

    /// وصف عربي لموعد المراجعة القادم.
    static func dueDescription(intervalDays: Int) -> String {
        switch intervalDays {
        case 0: return "اليوم"
        case 1: return "غدًا"
        case 2...6: return "بعد \(intervalDays) أيام"
        case 7...13: return "بعد أسبوع"
        case 14...20: return "بعد أسبوعين"
        case 21...29: return "بعد ثلاثة أسابيع"
        default: return "بعد شهر"
        }
    }
}
