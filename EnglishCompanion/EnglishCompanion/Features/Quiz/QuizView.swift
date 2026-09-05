import SwiftUI

/// مشغّل اختبار: يعرض الأسئلة واحدًا تلو الآخر ثم صفحة النتيجة.
struct QuizView: View {

    let quizID: String
    let titleAr: String
    let questions: [QuizQuestion]
    /// يُستدعى بعد انتهاء الاختبار وحفظ النتيجة.
    var onFinish: ((QuizOutcome) -> Void)?
    /// هل نحفظ النتيجة في قاعدة البيانات؟ (نُعطّلها لتدريب الدروس)
    var savesResult: Bool = true

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss

    @State private var index = 0
    @State private var answers: [QuizAnswer] = []
    @State private var outcome: QuizOutcome?
    @State private var startedAt = Date()

    var body: some View {
        Group {
            if questions.isEmpty {
                EmptyStateView(
                    systemImage: "questionmark.circle",
                    title: "لا توجد أسئلة بعد",
                    message: "هذا القسم لا يحتوي على أسئلة في هذا المستوى. جرّب وحدة أخرى.",
                    actionTitle: "رجوع"
                ) { dismiss() }
            } else if let outcome {
                QuizResultView(
                    outcome: outcome,
                    questions: questions,
                    onRetry: restart,
                    onDone: {
                        onFinish?(outcome)
                        dismiss()
                    }
                )
            } else {
                quizBody
            }
        }
        .navigationTitle(titleAr)
        .navigationBarTitleDisplayMode(.inline)
        .background(AppColor.background.ignoresSafeArea())
    }

    private var quizBody: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                AppProgressBar(value: Double(index) / Double(max(1, questions.count)))
                    .padding(.top, AppSpacing.xs)

                QuestionCardView(
                    question: questions[index],
                    index: index,
                    total: questions.count,
                    nextTitle: index == questions.count - 1 ? "عرض النتيجة" : "التالي"
                ) { answer in
                    handle(answer)
                }
                .id(questions[index].id)
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func handle(_ answer: QuizAnswer) {
        answers.append(answer)
        if index + 1 < questions.count {
            withAnimation(.easeInOut(duration: AppDuration.quick)) {
                index += 1
            }
        } else {
            finish()
        }
    }

    private func finish() {
        let seconds = Int(Date().timeIntervalSince(startedAt))
        let result = QuizEngine.outcome(
            quizID: quizID,
            titleAr: titleAr,
            questions: questions,
            answers: answers
        )
        if savesResult {
            env.store.saveQuizOutcome(result, seconds: seconds)
        }
        withAnimation(.easeInOut) { outcome = result }
    }

    private func restart() {
        index = 0
        answers = []
        outcome = nil
        startedAt = Date()
    }
}

/// صفحة نتيجة الاختبار.
struct QuizResultView: View {
    let outcome: QuizOutcome
    let questions: [QuizQuestion]
    var onRetry: () -> Void
    var onDone: () -> Void

    private var wrongQuestions: [QuizQuestion] {
        let wrongIDs = Set(outcome.answers.filter { !$0.isCorrect }.map(\.questionID))
        return questions.filter { wrongIDs.contains($0.id) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                AppCard {
                    VStack(spacing: AppSpacing.md) {
                        ProgressRing(
                            value: outcome.score,
                            size: 120,
                            lineWidth: 12,
                            label: "\(outcome.scorePercent)%"
                        )

                        Text(QuizEngine.performanceText(score: outcome.score))
                            .font(AppFont.heading)
                            .foregroundStyle(AppColor.text)
                            .multilineTextAlignment(.center)

                        HStack(spacing: AppSpacing.sm) {
                            StatChip(
                                systemImage: "checkmark.circle.fill",
                                value: "\(outcome.correctCount)",
                                caption: "إجابات صحيحة",
                                tint: AppColor.success
                            )
                            StatChip(
                                systemImage: "xmark.circle.fill",
                                value: "\(outcome.wrongCount)",
                                caption: "إجابات خاطئة",
                                tint: AppColor.error
                            )
                            StatChip(
                                systemImage: "bolt.fill",
                                value: "+\(outcome.earnedXP)",
                                caption: "نقطة خبرة",
                                tint: AppColor.warning
                            )
                        }
                    }
                }

                if !outcome.weakSkills.isEmpty {
                    AppCard {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            SectionHeader(title: "نقاط تحتاج إلى تقوية")
                            ForEach(outcome.weakSkills) { skill in
                                HStack(spacing: AppSpacing.xs) {
                                    Image(systemName: skill.systemImage)
                                        .foregroundStyle(AppColor.skill(skill))
                                    Text(skill.arabicName)
                                        .font(AppFont.body)
                                        .foregroundStyle(AppColor.text)
                                    Spacer()
                                }
                            }
                            Text("راجع الدروس المرتبطة بهذه المهارات، وستجد كلماتك الخاطئة في المراجعة الذكية.")
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.textSecondary)
                        }
                    }
                }

                if !wrongQuestions.isEmpty {
                    AppCard {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            SectionHeader(title: "راجع أخطاءك")
                            ForEach(wrongQuestions) { question in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(question.promptEn.isEmpty ? question.promptAr : question.promptEn)
                                        .font(AppFont.englishBody)
                                        .foregroundStyle(AppColor.text)
                                        .environment(\.layoutDirection,
                                                     question.promptEn.isEmpty ? .rightToLeft : .leftToRight)
                                    if let explanation = question.explanationAr {
                                        Text(explanation)
                                            .font(AppFont.caption)
                                            .foregroundStyle(AppColor.textSecondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                if question.id != wrongQuestions.last?.id {
                                    Divider().overlay(AppColor.separator)
                                }
                            }
                        }
                    }
                }

                VStack(spacing: AppSpacing.xs) {
                    PrimaryButton(title: "تم", systemImage: "checkmark", action: onDone)
                    SecondaryButton(title: "إعادة الاختبار", systemImage: "arrow.clockwise", action: onRetry)
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.vertical, AppSpacing.md)
        }
    }
}
