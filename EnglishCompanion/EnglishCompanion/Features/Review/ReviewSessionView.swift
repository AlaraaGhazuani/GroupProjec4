import SwiftUI

/// جلسة مراجعة بالبطاقات: اعرض الكلمة ← تذكّر ← اكشف المعنى ← قيّم نفسك.
struct ReviewSessionView: View {

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss

    @State private var queue: [(word: VocabularyWord, progress: VocabularyProgress)] = []
    @State private var index = 0
    @State private var isRevealed = false
    @State private var correctCount = 0
    @State private var startedAt = Date()
    @State private var isFinished = false

    var body: some View {
        Group {
            if isFinished {
                summary
            } else if queue.indices.contains(index) {
                card(for: queue[index].word, progress: queue[index].progress)
            } else {
                EmptyStateView(
                    systemImage: "checkmark.circle",
                    title: "لا توجد كلمات للمراجعة الآن",
                    message: "أحسنت! عد لاحقًا عندما تحين مواعيد الكلمات، أو أضف كلمات جديدة.",
                    actionTitle: "رجوع"
                ) { dismiss() }
            }
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("المراجعة الذكية")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
    }

    private func load() {
        guard queue.isEmpty else { return }
        queue = env.store.reviewQueue(limit: 20)
        startedAt = Date()
    }

    private func card(for word: VocabularyWord, progress: VocabularyProgress) -> some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                HStack {
                    Text("\(index + 1) من \(queue.count)")
                        .font(AppFont.caption)
                        .foregroundStyle(AppColor.textSecondary)
                    Spacer()
                    TagChip(text: "مستوى الحفظ \(progress.box)/5", tint: AppColor.primary)
                }
                AppProgressBar(value: Double(index) / Double(max(1, queue.count)), height: 6)

                AppCard {
                    VStack(spacing: AppSpacing.md) {
                        Text(word.en)
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .foregroundStyle(AppColor.text)
                            .environment(\.layoutDirection, .leftToRight)
                            .multilineTextAlignment(.center)

                        SpeakButton(text: word.en, id: "rev-\(word.id)")

                        if isRevealed {
                            VStack(spacing: AppSpacing.sm) {
                                Divider().overlay(AppColor.separator)
                                Text(word.ar)
                                    .font(AppFont.title)
                                    .foregroundStyle(AppColor.primary)
                                VStack(spacing: 2) {
                                    Text(word.example)
                                        .font(AppFont.englishBody)
                                        .foregroundStyle(AppColor.text)
                                        .environment(\.layoutDirection, .leftToRight)
                                        .multilineTextAlignment(.center)
                                    Text(word.exampleAr)
                                        .font(AppFont.caption)
                                        .foregroundStyle(AppColor.textSecondary)
                                        .multilineTextAlignment(.center)
                                }
                            }
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                        } else {
                            Text("تذكّر المعنى في ذهنك، ثم اكشف الإجابة.")
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.textSecondary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, AppSpacing.md)
                }

                if isRevealed {
                    VStack(spacing: AppSpacing.xs) {
                        Text("كيف كانت؟")
                            .font(AppFont.captionEmphasis)
                            .foregroundStyle(AppColor.textSecondary)
                        HStack(spacing: AppSpacing.xs) {
                            ForEach(ReviewGrade.allCases, id: \.self) { grade in
                                gradeButton(grade, word: word)
                            }
                        }
                    }
                } else {
                    PrimaryButton(title: "اكشف المعنى", systemImage: "eye") {
                        withAnimation(.easeInOut(duration: AppDuration.quick)) {
                            isRevealed = true
                        }
                    }
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
    }

    private func gradeButton(_ grade: ReviewGrade, word: VocabularyWord) -> some View {
        Button {
            answer(grade, word: word)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: grade.systemImage)
                    .font(.system(size: 16, weight: .semibold))
                Text(grade.titleAr)
                    .font(AppFont.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppSpacing.sm)
            .foregroundStyle(color(for: grade))
            .background(
                RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                    .fill(color(for: grade).opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                    .strokeBorder(color(for: grade).opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func color(for grade: ReviewGrade) -> Color {
        switch grade {
        case .again: return AppColor.error
        case .hard: return AppColor.warning
        case .good: return AppColor.primary
        case .easy: return AppColor.success
        }
    }

    private func answer(_ grade: ReviewGrade, word: VocabularyWord) {
        env.store.recordReview(wordID: word.id, grade: grade)
        if grade.isCorrect { correctCount += 1 }
        Haptics.light()

        withAnimation(.easeInOut(duration: AppDuration.quick)) {
            isRevealed = false
            if index + 1 < queue.count {
                index += 1
            } else {
                finish()
            }
        }
    }

    private func finish() {
        let seconds = Int(Date().timeIntervalSince(startedAt))
        env.store.recordActivity(
            .review,
            xp: XPRules.reviewXP(correct: correctCount),
            seconds: seconds
        )
        isFinished = true
    }

    private var summary: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                AppCard {
                    VStack(spacing: AppSpacing.md) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 46))
                            .foregroundStyle(AppColor.primary)
                        Text("انتهت جلسة المراجعة")
                            .font(AppFont.title)
                            .foregroundStyle(AppColor.text)
                        HStack(spacing: AppSpacing.sm) {
                            StatChip(systemImage: "rectangle.stack",
                                     value: "\(queue.count)", caption: "كلمة", tint: AppColor.primary)
                            StatChip(systemImage: "checkmark.circle.fill",
                                     value: "\(correctCount)", caption: "تذكّرتها", tint: AppColor.success)
                            StatChip(systemImage: "bolt.fill",
                                     value: "+\(XPRules.reviewXP(correct: correctCount))",
                                     caption: "نقطة", tint: AppColor.warning)
                        }
                        Text("الكلمات التي نسيتها ستعود إليك اليوم أو غدًا، والتي أتقنتها ستبتعد أكثر.")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                }
                PrimaryButton(title: "تم", systemImage: "checkmark") { dismiss() }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.vertical, AppSpacing.md)
        }
    }
}
