import SwiftUI

/// كلمات اليوم: عشر كلمات جديدة من مستوى المستخدم.
struct WordsOfDayView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var words: [VocabularyWord] = []
    @State private var addedAll = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                AppCard(background: AppColor.primary.opacity(0.08)) {
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text("كلمات اليوم")
                            .font(AppFont.heading)
                            .foregroundStyle(AppColor.text)
                        Text("استمع إلى كل كلمة، اقرأ المثال، ثم أضفها إلى المراجعة الذكية لتعود إليك في الوقت المناسب.")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)

                        SecondaryButton(
                            title: addedAll ? "تمت الإضافة ✓" : "أضف الكل إلى المراجعة",
                            systemImage: addedAll ? "checkmark" : "bookmark.fill"
                        ) {
                            for word in words where !env.store.isSaved(word.id) {
                                env.store.toggleSaved(word)
                            }
                            addedAll = true
                            Haptics.success()
                        }
                    }
                }

                if words.isEmpty {
                    EmptyStateView(
                        systemImage: "textformat.abc",
                        title: "لا توجد كلمات جديدة الآن",
                        message: "أكملت كلمات هذا المستوى. راجع كلماتك المحفوظة أو انتقل إلى المستوى التالي.",
                        actionTitle: "تحديث"
                    ) { load() }
                } else {
                    ForEach(words) { word in
                        NavigationLink {
                            WordDetailView(word: word)
                        } label: {
                            WordCard(
                                word: word,
                                isSaved: env.store.isSaved(word.id),
                                onToggleSave: { env.store.toggleSaved(word) }
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    NavigationLink {
                        QuizView(
                            quizID: "words-day-\(DateTools.dayKey(for: Date()))",
                            titleAr: "اختبار كلمات اليوم",
                            questions: wordQuestions
                        )
                    } label: {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text("اختبر كلمات اليوم")
                                .font(AppFont.bodyEmphasis)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 50)
                        .foregroundStyle(.white)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                                .fill(AppColor.brandGradient)
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, AppSpacing.xs)
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("كلمات اليوم")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
    }

    private func load() {
        guard words.isEmpty else { return }
        words = env.store.wordsOfTheDay(count: 10)
    }

    /// يبني أسئلة معنى سريعة من كلمات اليوم نفسها.
    private var wordQuestions: [QuizQuestion] {
        VocabularyQuizBuilder.meaningQuestions(for: words, pool: env.curriculum.words(for: env.store.profile.level))
    }
}

/// يبني أسئلة اختيار من متعدد من الكلمات نفسها (بدون أي محتوى وهمي).
enum VocabularyQuizBuilder {

    /// سؤال «ما معنى الكلمة؟» مع مشتّتات حقيقية من نفس المستوى.
    static func meaningQuestions(for words: [VocabularyWord], pool: [VocabularyWord]) -> [QuizQuestion] {
        words.compactMap { word in
            let distractors = pool
                .filter { $0.id != word.id && $0.ar != word.ar }
                .sorted { lhs, rhs in
                    Hashing.fnv1a(word.id + lhs.id) < Hashing.fnv1a(word.id + rhs.id)
                }
                .prefix(2)
                .map(\.ar)
            guard distractors.count == 2 else { return nil }

            var options = [word.ar] + distractors
            let order = QuizEngine.stableShuffledIndices(count: options.count, seed: word.id)
            options = order.map { options[$0] }
            guard let correctIndex = options.firstIndex(of: word.ar) else { return nil }

            return QuizQuestion(
                id: "vq-\(word.id)",
                type: .multipleChoice,
                skill: .vocabulary,
                level: word.level,
                promptAr: "ما معنى هذه الكلمة؟",
                promptEn: word.en,
                options: options,
                correctIndex: correctIndex,
                explanationAr: "\(word.en) تعني «\(word.ar)». مثال: \(word.example)",
                relatedWordID: word.id
            )
        }
    }

    /// سؤال «أكمل الفراغ» من جملة المثال.
    static func clozeQuestions(for words: [VocabularyWord]) -> [QuizQuestion] {
        words.compactMap { word in
            let sentence = word.example
            guard sentence.range(of: word.en, options: .caseInsensitive) != nil else { return nil }
            let blanked = sentence.replacingOccurrences(
                of: word.en,
                with: "___",
                options: .caseInsensitive
            )
            return QuizQuestion(
                id: "cq-\(word.id)",
                type: .fillInBlank,
                skill: .vocabulary,
                level: word.level,
                promptAr: "أكمل الفراغ بالكلمة المناسبة",
                promptEn: blanked,
                acceptedAnswers: [word.en],
                explanationAr: "\(word.en) = \(word.ar)",
                relatedWordID: word.id
            )
        }
    }
}
