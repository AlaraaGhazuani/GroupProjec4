import Foundation

/// يحمّل المحتوى التعليمي المرفق داخل التطبيق (يعمل بدون إنترنت).
///
/// المحتوى ملفات JSON داخل حزمة التطبيق، ويُفكّ ترميزه مرة واحدة عند أول استخدام.
final class CurriculumService: Sendable {

    static let shared = CurriculumService()

    private let levels: [CEFRLevel: CurriculumLevel]
    private let wordsByID: [String: VocabularyWord]
    private let unitsByID: [String: LearningUnit]
    private let lessonsByID: [String: Lesson]
    /// بنك أسئلة اختبار تحديد المستوى.
    let placementBank: [QuizQuestion]
    /// أخطاء التحميل — تُعرض في الإعدادات فقط، ولا توقف التطبيق.
    let loadingIssues: [String]

    init(bundle: Bundle = .main) {
        var levels: [CEFRLevel: CurriculumLevel] = [:]
        var issues: [String] = []

        for level in CEFRLevel.allCases {
            let name = "curriculum_\(level.rawValue.lowercased())"
            guard let url = Self.locate(name, in: bundle) else {
                issues.append("لم يُعثر على ملف \(name).json")
                continue
            }
            do {
                let data = try Data(contentsOf: url)
                let decoded = try JSONDecoder().decode(CurriculumLevel.self, from: data)
                levels[level] = decoded
            } catch {
                issues.append("تعذّر قراءة \(name).json")
            }
        }

        var bank: [QuizQuestion] = []
        if let url = Self.locate("placement_bank", in: bundle) {
            do {
                let data = try Data(contentsOf: url)
                bank = try JSONDecoder().decode([QuizQuestion].self, from: data)
            } catch {
                issues.append("تعذّر قراءة بنك أسئلة تحديد المستوى")
            }
        } else {
            issues.append("لم يُعثر على placement_bank.json")
        }

        self.levels = levels
        self.placementBank = bank
        self.loadingIssues = issues

        var words: [String: VocabularyWord] = [:]
        var units: [String: LearningUnit] = [:]
        var lessons: [String: Lesson] = [:]
        for curriculum in levels.values {
            for unit in curriculum.units {
                units[unit.id] = unit
                for word in unit.vocabulary { words[word.id] = word }
                for lesson in unit.lessons { lessons[lesson.id] = lesson }
            }
        }
        self.wordsByID = words
        self.unitsByID = units
        self.lessonsByID = lessons
    }

    private static func locate(_ name: String, in bundle: Bundle) -> URL? {
        bundle.url(forResource: name, withExtension: "json")
            ?? bundle.url(forResource: name, withExtension: "json", subdirectory: "Curriculum")
    }

    // MARK: الوصول إلى المحتوى

    var isEmpty: Bool { unitsByID.isEmpty }

    func curriculum(for level: CEFRLevel) -> CurriculumLevel? {
        levels[level]
    }

    func units(for level: CEFRLevel) -> [LearningUnit] {
        (levels[level]?.units ?? []).sorted { $0.order < $1.order }
    }

    func unit(id: String) -> LearningUnit? { unitsByID[id] }
    func lesson(id: String) -> Lesson? { lessonsByID[id] }
    func word(id: String) -> VocabularyWord? { wordsByID[id] }

    func words(for level: CEFRLevel) -> [VocabularyWord] {
        units(for: level).flatMap(\.vocabulary)
    }

    var allWords: [VocabularyWord] {
        CEFRLevel.allCases.flatMap { words(for: $0) }
    }

    func words(unitID: String) -> [VocabularyWord] {
        unitsByID[unitID]?.vocabulary ?? []
    }

    /// الوحدة التي ينتمي إليها درس ما.
    func unit(forLessonID lessonID: String) -> LearningUnit? {
        unitsByID.values.first { unit in
            unit.lessons.contains { $0.id == lessonID }
        }
    }

    /// كل أسئلة مستوى ما (للاختبارات السريعة).
    func questions(for level: CEFRLevel) -> [QuizQuestion] {
        units(for: level).flatMap { unit in
            unit.quiz + unit.lessons.flatMap(\.practice)
        }
    }

    /// اختبار سريع من خمسة أسئلة متنوعة في المستوى.
    func quickQuiz(level: CEFRLevel, count: Int = 5, seed: String = "quick") -> [QuizQuestion] {
        let pool = questions(for: level)
        guard !pool.isEmpty else { return [] }
        let indices = QuizEngine.stableShuffledIndices(count: pool.count, seed: seed)
        return indices.prefix(count).map { pool[$0] }
    }
}
