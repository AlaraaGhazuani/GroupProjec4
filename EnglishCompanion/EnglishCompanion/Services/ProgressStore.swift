import Foundation
import SwiftData

/// نوع النشاط الذي يمنح نقاط خبرة.
enum ActivityKind: String, Sendable {
    case lesson
    case quiz
    case speaking
    case conversation
    case review
    case placement
    case dailyGoal
}

/// المصدر الوحيد للحقيقة لحالة المستخدم: النقاط، السلسلة، التقدّم،
/// الكلمات، الدروس، المحادثات والإنجازات.
@MainActor
@Observable
final class ProgressStore {

    private let context: ModelContext
    private let curriculum: CurriculumService

    private(set) var profile: UserProfile
    private(set) var settings: UserSettingsModel
    /// الإنجازات التي فُتحت للتو — تعرضها الواجهة ثم تفرّغها.
    var pendingAchievements: [AchievementKind] = []
    /// آخر خطأ تخزين حدث (يُعرض للمستخدم عند الحاجة).
    private(set) var lastStorageError: AppError?

    init(context: ModelContext, curriculum: CurriculumService = .shared) {
        self.context = context
        self.curriculum = curriculum

        let existingProfile = (try? context.fetch(FetchDescriptor<UserProfile>()))?.first
        if let existingProfile {
            profile = existingProfile
        } else {
            let created = UserProfile()
            context.insert(created)
            profile = created
        }

        let existingSettings = (try? context.fetch(FetchDescriptor<UserSettingsModel>()))?.first
        if let existingSettings {
            settings = existingSettings
        } else {
            let created = UserSettingsModel()
            context.insert(created)
            settings = created
        }
        save()
    }

    // MARK: الحفظ

    func save() {
        guard context.hasChanges else { return }
        do {
            try context.save()
            lastStorageError = nil
        } catch {
            lastStorageError = .storageFailure(error.localizedDescription)
        }
    }

    func clearStorageError() { lastStorageError = nil }

    // MARK: التقدّم اليومي والسلسلة

    /// سجل اليوم الحالي (يُنشأ إن لم يوجد).
    @discardableResult
    func today(_ date: Date = Date()) -> DailyProgress {
        let key = DateTools.dayKey(for: date)
        let descriptor = FetchDescriptor<DailyProgress>(
            predicate: #Predicate { $0.dayKey == key }
        )
        if let existing = (try? context.fetch(descriptor))?.first {
            return existing
        }
        let created = DailyProgress(dayKey: key, date: DateTools.startOfDay(date))
        context.insert(created)
        return created
    }

    /// قراءة سجل اليوم دون إنشائه — تُستخدم داخل الواجهات،
    /// لأن الإدراج أثناء رسم الواجهة يسبب تحذيرات وسلوكًا غير متوقع.
    func todayIfExists(_ date: Date = Date()) -> DailyProgress? {
        let key = DateTools.dayKey(for: date)
        let descriptor = FetchDescriptor<DailyProgress>(
            predicate: #Predicate { $0.dayKey == key }
        )
        return (try? context.fetch(descriptor))?.first
    }

    /// دقائق التعلّم اليوم (0 إن لم يوجد سجل بعد).
    func minutesLearnedToday(_ date: Date = Date()) -> Int {
        todayIfExists(date)?.minutesLearned ?? 0
    }

    /// آخر `count` يومًا مرتبة من الأقدم إلى الأحدث (تشمل الأيام الفارغة).
    func recentDays(_ count: Int = 7, endingAt date: Date = Date()) -> [(date: Date, progress: DailyProgress?)] {
        let all = (try? context.fetch(FetchDescriptor<DailyProgress>())) ?? []
        let byKey = Dictionary(all.map { ($0.dayKey, $0) }, uniquingKeysWith: { first, _ in first })
        let calendar = DateTools.calendar
        return (0..<count).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: date) else { return nil }
            return (day, byKey[DateTools.dayKey(for: day)])
        }
    }

    /// يسجّل نشاطًا: يمنح النقاط، ويحدّث السلسلة، ووقت التعلّم.
    func recordActivity(_ kind: ActivityKind, xp: Int, seconds: Int = 0, date: Date = Date()) {
        let day = today(date)
        day.xpEarned += max(0, xp)
        day.secondsLearned += max(0, seconds)

        switch kind {
        case .lesson:
            day.lessonsCompleted += 1
            profile.lessonsCompleted += 1
        case .quiz:
            day.quizzesCompleted += 1
            profile.quizzesCompleted += 1
        case .conversation:
            day.conversationsCount += 1
            profile.conversationsCompleted += 1
        default:
            break
        }

        profile.totalXP += max(0, xp)
        profile.totalLearningSeconds += max(0, seconds)
        updateStreak(on: date)
        updateLevelProgress()
        grantDailyGoalRewardIfNeeded(on: date)
        refreshAchievements()
        save()
    }

    func recordLearningTime(seconds: Int, date: Date = Date()) {
        guard seconds > 0 else { return }
        let day = today(date)
        day.secondsLearned += seconds
        profile.totalLearningSeconds += seconds
        grantDailyGoalRewardIfNeeded(on: date)
        save()
    }

    private func updateStreak(on date: Date) {
        let result = StreakCalculator.update(
            currentStreak: profile.currentStreak,
            lastActiveDay: profile.lastActiveDay,
            today: date
        )
        profile.currentStreak = result.streak
        profile.longestStreak = max(profile.longestStreak, result.streak)
        profile.lastActiveDay = DateTools.startOfDay(date)
    }

    /// يعيد ضبط السلسلة إذا انقطعت (يُستدعى عند فتح التطبيق).
    func refreshStreakOnLaunch(now: Date = Date()) {
        if StreakCalculator.isBroken(lastActiveDay: profile.lastActiveDay, now: now),
           profile.currentStreak != 0 {
            profile.currentStreak = 0
            save()
        }
    }

    private func grantDailyGoalRewardIfNeeded(on date: Date) {
        let day = today(date)
        guard !day.goalRewardGranted else { return }
        guard day.minutesLearned >= settings.dailyGoalMinutes else { return }
        day.goalRewardGranted = true
        day.xpEarned += XPRules.dailyGoal
        profile.totalXP += XPRules.dailyGoal
        updateLevelProgress()
    }

    private func updateLevelProgress() {
        profile.levelProgress = LevelCalculator.progress(xp: profile.totalXP, level: profile.level)
    }

    /// هل استحق المستخدم الانتقال إلى المستوى التالي؟
    var isReadyForNextLevel: Bool {
        LevelCalculator.shouldPromote(xp: profile.totalXP, level: profile.level)
    }

    /// يرقّي المستخدم إلى المستوى التالي (بموافقته من الواجهة).
    func promoteLevel() {
        guard let next = profile.level.next, isReadyForNextLevel else { return }
        profile.level = next
        updateLevelProgress()
        save()
    }

    // MARK: الإعداد الأولي

    func completeOnboarding(name: String) {
        profile.displayName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.hasCompletedOnboarding = true
        save()
    }

    func applyPlacement(_ result: PlacementResult) {
        profile.level = result.level
        profile.hasCompletedPlacement = true
        // نمنح المستخدم النقاط الأساسية لمستواه حتى يبدأ شريط التقدّم صحيحًا.
        profile.totalXP = max(profile.totalXP, LevelCalculator.startingXP(for: result.level))
        recordActivity(.placement, xp: XPRules.placementTest)
    }

    /// إعادة تعيين كل بيانات المستخدم (من الإعدادات).
    func resetAllProgress() {
        for model in (try? context.fetch(FetchDescriptor<VocabularyProgress>())) ?? [] { context.delete(model) }
        for model in (try? context.fetch(FetchDescriptor<LessonProgress>())) ?? [] { context.delete(model) }
        for model in (try? context.fetch(FetchDescriptor<QuizResultRecord>())) ?? [] { context.delete(model) }
        for model in (try? context.fetch(FetchDescriptor<DailyProgress>())) ?? [] { context.delete(model) }
        for model in (try? context.fetch(FetchDescriptor<AchievementRecord>())) ?? [] { context.delete(model) }
        for model in (try? context.fetch(FetchDescriptor<ConversationRecord>())) ?? [] { context.delete(model) }

        profile.totalXP = 0
        profile.levelProgress = 0
        profile.currentStreak = 0
        profile.longestStreak = 0
        profile.lastActiveDay = nil
        profile.totalLearningSeconds = 0
        profile.lessonsCompleted = 0
        profile.wordsLearned = 0
        profile.conversationsCompleted = 0
        profile.quizzesCompleted = 0
        profile.hasCompletedPlacement = false
        profile.level = .a1
        save()
    }

    // MARK: الدروس

    func lessonProgress(id: String) -> LessonProgress? {
        let descriptor = FetchDescriptor<LessonProgress>(
            predicate: #Predicate { $0.lessonID == id }
        )
        return (try? context.fetch(descriptor))?.first
    }

    func isLessonCompleted(_ lessonID: String) -> Bool {
        lessonProgress(id: lessonID)?.isCompleted ?? false
    }

    func markLessonOpened(_ lesson: Lesson, unitID: String, level: CEFRLevel) {
        if let existing = lessonProgress(id: lesson.id) {
            existing.lastOpenedAt = Date()
        } else {
            context.insert(LessonProgress(lessonID: lesson.id, unitID: unitID, level: level))
        }
        save()
    }

    /// يُكمل درسًا ويمنح نقاطه (مرة واحدة فقط لأول إكمال، ثم نقاط أقل عند التكرار).
    func completeLesson(_ lesson: Lesson, unitID: String, level: CEFRLevel, score: Double, seconds: Int) {
        let record: LessonProgress
        if let existing = lessonProgress(id: lesson.id) {
            record = existing
        } else {
            let created = LessonProgress(lessonID: lesson.id, unitID: unitID, level: level)
            context.insert(created)
            record = created
        }

        let isFirstCompletion = !record.isCompleted
        record.attempts += 1
        record.bestScore = max(record.bestScore, score)
        record.isCompleted = true
        if record.completedAt == nil { record.completedAt = Date() }

        let xp = isFirstCompletion ? lesson.xpReward : max(5, lesson.xpReward / 4)
        recordActivity(lesson.skill == .speaking ? .speaking : .lesson, xp: xp, seconds: seconds)
    }

    /// نسبة إكمال وحدة (0...1).
    func completion(of unit: LearningUnit) -> Double {
        guard !unit.lessons.isEmpty else { return 0 }
        let done = unit.lessons.filter { lessonProgress(id: $0.id)?.isCompleted == true }.count
        return Double(done) / Double(unit.lessons.count)
    }

    /// الدرس التالي الذي ينبغي أن يتابعه المستخدم.
    func nextLesson(for level: CEFRLevel) -> (unit: LearningUnit, lesson: Lesson)? {
        for unit in curriculum.units(for: level) {
            for lesson in unit.lessons.sorted(by: { $0.order < $1.order })
            where lessonProgress(id: lesson.id)?.isCompleted != true {
                return (unit, lesson)
            }
        }
        return nil
    }

    // MARK: المفردات والمراجعة الذكية

    func vocabularyProgress(for wordID: String) -> VocabularyProgress? {
        let descriptor = FetchDescriptor<VocabularyProgress>(
            predicate: #Predicate { $0.wordID == wordID }
        )
        return (try? context.fetch(descriptor))?.first
    }

    @discardableResult
    func ensureProgress(for word: VocabularyWord) -> VocabularyProgress {
        if let existing = vocabularyProgress(for: word.id) { return existing }
        let created = VocabularyProgress(
            wordID: word.id,
            level: word.level,
            unitID: word.unitID,
            dueDate: Date()
        )
        context.insert(created)
        save()
        return created
    }

    func isSaved(_ wordID: String) -> Bool {
        vocabularyProgress(for: wordID)?.isSaved ?? false
    }

    func toggleSaved(_ word: VocabularyWord) {
        let progress = ensureProgress(for: word)
        progress.isSaved.toggle()
        save()
    }

    /// يسجّل نتيجة مراجعة كلمة ويعيد جدولتها.
    func recordReview(wordID: String, grade: ReviewGrade, date: Date = Date()) {
        guard let word = curriculum.word(id: wordID) else { return }
        let progress = ensureProgress(for: word)

        let state = SpacedRepetitionState(
            box: progress.box,
            easeFactor: progress.easeFactor,
            intervalDays: progress.intervalDays,
            repetitions: progress.repetitions,
            lapses: progress.lapses,
            dueDate: progress.dueDate
        )
        let next = SpacedRepetitionScheduler.next(from: state, grade: grade, now: date)

        progress.box = next.box
        progress.easeFactor = next.easeFactor
        progress.intervalDays = next.intervalDays
        progress.repetitions = next.repetitions
        progress.lapses = next.lapses
        progress.dueDate = next.dueDate
        progress.lastReviewedAt = date
        if grade.isCorrect { progress.correctCount += 1 } else { progress.wrongCount += 1 }

        today(date).wordsReviewed += 1
        refreshWordsLearned()
        save()
    }

    /// يُعلّم كلمة بأنها أُجيبت خطأً في اختبار أو محادثة، فتعود إلى المراجعة قريبًا.
    func markWordMistake(wordID: String, date: Date = Date()) {
        guard curriculum.word(id: wordID) != nil else { return }
        recordReview(wordID: wordID, grade: .again, date: date)
    }

    /// كل سجلات التقدّم على الكلمات.
    var allVocabularyProgress: [VocabularyProgress] {
        (try? context.fetch(FetchDescriptor<VocabularyProgress>())) ?? []
    }

    /// طابور المراجعة: الكلمات المستحقة مرتبة حسب الأولوية.
    func reviewQueue(limit: Int = 20, now: Date = Date()) -> [(word: VocabularyWord, progress: VocabularyProgress)] {
        let due = allVocabularyProgress.filter { $0.dueDate <= now }
        let pairs = due.compactMap { progress -> (VocabularyWord, VocabularyProgress)? in
            guard let word = curriculum.word(id: progress.wordID) else { return nil }
            return (word, progress)
        }
        let sorted = pairs.sorted { lhs, rhs in
            let lhsPriority = SpacedRepetitionScheduler.priority(
                box: lhs.1.box, lapses: lhs.1.lapses, wrongCount: lhs.1.wrongCount,
                dueDate: lhs.1.dueDate, now: now
            )
            let rhsPriority = SpacedRepetitionScheduler.priority(
                box: rhs.1.box, lapses: rhs.1.lapses, wrongCount: rhs.1.wrongCount,
                dueDate: rhs.1.dueDate, now: now
            )
            if lhsPriority != rhsPriority { return lhsPriority > rhsPriority }
            return lhs.0.id < rhs.0.id
        }
        return Array(sorted.prefix(limit))
    }

    var dueWordCount: Int {
        let now = Date()
        return allVocabularyProgress.filter { $0.dueDate <= now }.count
    }

    /// كلمات اليوم: كلمات جديدة من المستوى الحالي لم يبدأها المستخدم بعد.
    func wordsOfTheDay(count: Int = 10) -> [VocabularyWord] {
        let started = Set(allVocabularyProgress.map(\.wordID))
        let pool = curriculum.words(for: profile.level).filter { !started.contains($0.id) }
        if pool.count >= count { return Array(pool.prefix(count)) }
        let extra = curriculum.words(for: profile.level).filter { started.contains($0.id) }
        return Array((pool + extra).prefix(count))
    }

    var savedWords: [VocabularyWord] {
        allVocabularyProgress
            .filter(\.isSaved)
            .compactMap { curriculum.word(id: $0.wordID) }
            .sorted { $0.en < $1.en }
    }

    var masteredWordCount: Int {
        allVocabularyProgress.filter(\.isMastered).count
    }

    private func refreshWordsLearned() {
        profile.wordsLearned = allVocabularyProgress.filter { $0.correctCount > 0 }.count
    }

    // MARK: الاختبارات

    func saveQuizOutcome(_ outcome: QuizOutcome, seconds: Int = 0) {
        let record = QuizResultRecord(
            quizID: outcome.quizID,
            titleAr: outcome.titleAr,
            score: outcome.score,
            correctCount: outcome.correctCount,
            questionCount: outcome.questionCount,
            weakSkillsRaw: outcome.weakSkills.map(\.rawValue),
            earnedXP: outcome.earnedXP
        )
        context.insert(record)

        // الكلمات التي أُجيبت خطأً تعود إلى المراجعة.
        for answer in outcome.answers where !answer.isCorrect {
            if let wordID = answer.relatedWordID {
                markWordMistake(wordID: wordID)
            }
        }
        if outcome.correctCount == outcome.questionCount, outcome.questionCount >= 3 {
            unlock(.perfectQuiz)
        }
        recordActivity(.quiz, xp: outcome.earnedXP, seconds: seconds)
    }

    var recentQuizResults: [QuizResultRecord] {
        var descriptor = FetchDescriptor<QuizResultRecord>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 10
        return (try? context.fetch(descriptor)) ?? []
    }

    /// المهارات الضعيفة حسب آخر نتائج الاختبارات.
    var weakSkills: [LanguageSkill] {
        var counts: [LanguageSkill: Int] = [:]
        for result in recentQuizResults {
            for skill in result.weakSkills { counts[skill, default: 0] += 1 }
        }
        return counts
            .sorted { $0.value > $1.value }
            .prefix(2)
            .map(\.key)
    }

    // MARK: المحادثات

    @discardableResult
    func createConversation(mode: ConversationMode, scenarioID: String?, titleAr: String) -> ConversationRecord {
        let record = ConversationRecord(
            mode: mode,
            titleAr: titleAr,
            scenarioID: scenarioID,
            level: profile.level
        )
        context.insert(record)
        save()
        return record
    }

    func appendMessage(
        to conversation: ConversationRecord,
        role: ChatRole,
        text: String,
        corrections: [AICorrection] = [],
        isFromSpeech: Bool = false
    ) {
        let data = corrections.isEmpty ? nil : try? JSONEncoder().encode(corrections)
        let message = ConversationMessageRecord(
            role: role,
            text: text,
            correctionsData: data,
            isFromSpeech: isFromSpeech,
            conversation: conversation
        )
        context.insert(message)
        conversation.messages.append(message)
        conversation.updatedAt = Date()
        save()
    }

    func finishConversation(_ conversation: ConversationRecord, evaluation: AIConversationEvaluation?, seconds: Int) {
        conversation.isFinished = true
        conversation.updatedAt = Date()
        if let evaluation {
            conversation.grammarScore = evaluation.grammar
            conversation.vocabularyScore = evaluation.vocabulary
            conversation.fluencyScore = evaluation.fluency
            conversation.accuracyScore = evaluation.accuracy
            conversation.focusAreaRaw = evaluation.focusArea.rawValue
            conversation.recommendationsAr = evaluation.recommendationsAr
        }
        let xp = XPRules.conversationXP(userMessages: conversation.userMessageCount)
        recordActivity(.conversation, xp: xp, seconds: seconds)
    }

    var conversations: [ConversationRecord] {
        let descriptor = FetchDescriptor<ConversationRecord>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func deleteConversation(_ conversation: ConversationRecord) {
        context.delete(conversation)
        save()
    }

    /// أخطاء المستخدم الأخيرة — تُمرَّر إلى المعلّم الذكي ليعالجها.
    func recentMistakes(limit: Int = 8) -> [String] {
        var mistakes: [String] = []
        for conversation in conversations.prefix(5) {
            for message in conversation.sortedMessages where message.role == .user {
                guard let data = message.correctionsData,
                      let corrections = try? JSONDecoder().decode([AICorrection].self, from: data)
                else { continue }
                for correction in corrections {
                    mistakes.append("\(correction.original) → \(correction.corrected)")
                    if mistakes.count >= limit { return mistakes }
                }
            }
        }
        return mistakes
    }

    // MARK: الإنجازات

    var unlockedAchievements: Set<AchievementKind> {
        let records = (try? context.fetch(FetchDescriptor<AchievementRecord>())) ?? []
        return Set(records.compactMap(\.kind))
    }

    func achievementRecords() -> [AchievementRecord] {
        (try? context.fetch(FetchDescriptor<AchievementRecord>())) ?? []
    }

    private func unlock(_ kind: AchievementKind) {
        guard !unlockedAchievements.contains(kind) else { return }
        context.insert(AchievementRecord(kindRaw: kind.rawValue))
        pendingAchievements.append(kind)
    }

    /// يفحص كل شروط الإنجازات ويفتح ما تحقق منها.
    func refreshAchievements() {
        refreshWordsLearned()
        if profile.lessonsCompleted >= AchievementKind.firstLesson.target { unlock(.firstLesson) }
        if profile.currentStreak >= AchievementKind.sevenDayStreak.target { unlock(.sevenDayStreak) }
        if profile.longestStreak >= AchievementKind.thirtyDayStreak.target { unlock(.thirtyDayStreak) }
        if profile.wordsLearned >= AchievementKind.hundredWords.target { unlock(.hundredWords) }
        if profile.conversationsCompleted >= AchievementKind.firstConversation.target { unlock(.firstConversation) }
        if profile.conversationsCompleted >= AchievementKind.tenConversations.target { unlock(.tenConversations) }
    }

    /// التقدّم نحو إنجاز معيّن (0...1).
    func achievementProgress(_ kind: AchievementKind) -> Double {
        let current: Int
        switch kind {
        case .firstLesson: current = profile.lessonsCompleted
        case .sevenDayStreak: current = profile.currentStreak
        case .thirtyDayStreak: current = profile.longestStreak
        case .hundredWords: current = profile.wordsLearned
        case .firstConversation, .tenConversations: current = profile.conversationsCompleted
        case .perfectQuiz: current = unlockedAchievements.contains(.perfectQuiz) ? 1 : 0
        }
        return min(1, Double(current) / Double(max(1, kind.target)))
    }

    // MARK: الإعدادات

    func updateSettings(_ mutate: (UserSettingsModel) -> Void) {
        mutate(settings)
        save()
    }

    /// إعدادات الذكاء الاصطناعي الجاهزة للاستخدام (المفتاح من Keychain).
    var aiConfiguration: AIConfiguration {
        let key = KeychainStore.get(.aiAPIKey) ?? AppConfiguration.developmentAPIKey ?? ""
        var kind = settings.aiProvider
        var baseURL = settings.aiBaseURL
        var model = settings.aiModel

        // إن لم يضبط المستخدم شيئًا، نستخدم قيم بيئة التطوير إن وُجدت.
        if kind == .demo, let defaultKind = AppConfiguration.defaultProviderKind {
            kind = defaultKind
        }
        if baseURL.isEmpty {
            baseURL = AppConfiguration.defaultBaseURL ?? kind.suggestedBaseURL
        }
        if model.isEmpty {
            model = AppConfiguration.defaultModel ?? kind.suggestedModel
        }
        return AIConfiguration(kind: kind, baseURL: baseURL, model: model, apiKey: key)
    }

    /// السياق التعليمي الذي يُمرَّر إلى المعلّم الذكي.
    func tutorContext(mode: ConversationMode, scenario: RolePlayScenario?) -> TutorContext {
        let focusWords = reviewQueue(limit: 10).map(\.word.en)
            + wordsOfTheDay(count: 5).map(\.en)
        return TutorContext(
            learnerName: profile.displayName,
            level: profile.level,
            mode: mode,
            scenarioSituation: scenario?.situationEn,
            focusWords: Array(Set(focusWords)).sorted().prefix(12).map { $0 },
            recentMistakes: recentMistakes(),
            weakSkills: weakSkills,
            dailyGoalMinutes: settings.dailyGoalMinutes,
            streakDays: profile.currentStreak
        )
    }
}
