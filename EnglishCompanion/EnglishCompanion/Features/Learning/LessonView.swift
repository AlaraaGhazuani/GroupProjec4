import SwiftUI

/// شاشة الدرس: شرح مختصر ← أمثلة ← تدريب ← إنهاء.
struct LessonView: View {

    let unit: LearningUnit
    let lesson: Lesson

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss

    @State private var stage: Stage = .content
    @State private var practiceIndex = 0
    @State private var answers: [QuizAnswer] = []
    @State private var startedAt = Date()
    @State private var revealListeningScript = false
    @State private var writingText = ""

    private enum Stage: Equatable {
        case content
        case practice
        case finished
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                switch stage {
                case .content:
                    contentStage
                case .practice:
                    practiceStage
                case .finished:
                    finishedStage
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle(lesson.titleAr)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            startedAt = Date()
            env.store.markLessonOpened(lesson, unitID: unit.id, level: unit.level)
        }
    }

    // MARK: مرحلة الشرح

    private var contentStage: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            AppCard {
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    HStack {
                        Label(lesson.skill.arabicName, systemImage: lesson.skill.systemImage)
                            .font(AppFont.captionEmphasis)
                            .foregroundStyle(AppColor.skill(lesson.skill))
                        Spacer()
                        Text("\(lesson.estimatedMinutes) دقيقة")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                    }

                    Text(lesson.titleEn)
                        .font(AppFont.english)
                        .foregroundStyle(AppColor.text)
                        .environment(\.layoutDirection, .leftToRight)

                    Text(lesson.explanationAr)
                        .font(AppFont.body)
                        .foregroundStyle(AppColor.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !lesson.keyPointsAr.isEmpty {
                AppCard(background: AppColor.primary.opacity(0.07)) {
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text("اختصر ذلك في")
                            .font(AppFont.captionEmphasis)
                            .foregroundStyle(AppColor.primary)
                        ForEach(Array(lesson.keyPointsAr.enumerated()), id: \.offset) { item in
                            HStack(alignment: .top, spacing: AppSpacing.xs) {
                                Image(systemName: "circle.fill")
                                    .font(.system(size: 5))
                                    .foregroundStyle(AppColor.primary)
                                    .padding(.top, 7)
                                Text(item.element)
                                    .font(AppFont.callout)
                                    .foregroundStyle(AppColor.text)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                            }
                        }
                    }
                }
            }

            if !lesson.examples.isEmpty {
                SectionHeader(title: "أمثلة")
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        ForEach(lesson.examples) { example in
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(alignment: .top, spacing: AppSpacing.xs) {
                                    Text(example.en)
                                        .font(AppFont.englishBody)
                                        .foregroundStyle(AppColor.text)
                                        .environment(\.layoutDirection, .leftToRight)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                    SpeakButton(text: example.en, id: "ex-\(example.en)", compact: true)
                                }
                                Text(example.ar)
                                    .font(AppFont.caption)
                                    .foregroundStyle(AppColor.textSecondary)
                            }
                            if example.id != lesson.examples.last?.id {
                                Divider().overlay(AppColor.separator)
                            }
                        }
                    }
                }
            }

            if let passage = lesson.readingPassage, !passage.isEmpty {
                SectionHeader(title: "نص القراءة")
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Text(passage)
                            .font(AppFont.englishBody)
                            .foregroundStyle(AppColor.text)
                            .environment(\.layoutDirection, .leftToRight)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack {
                            SpeakButton(text: passage, id: "passage-\(lesson.id)")
                            Text("استمع للنص أثناء القراءة.")
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.textSecondary)
                            Spacer()
                        }
                    }
                }
            }

            if let script = lesson.listeningScript, !script.isEmpty {
                SectionHeader(title: "استماع")
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        HStack(spacing: AppSpacing.sm) {
                            SpeakButton(text: script, id: "listen-\(lesson.id)")
                            VStack(alignment: .leading, spacing: 2) {
                                Text("استمع مرتين قبل أن تقرأ النص.")
                                    .font(AppFont.callout)
                                    .foregroundStyle(AppColor.text)
                                Button(revealListeningScript ? "إخفاء النص" : "إظهار النص") {
                                    withAnimation { revealListeningScript.toggle() }
                                }
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.primary)
                            }
                            Spacer(minLength: 0)
                        }
                        if revealListeningScript {
                            Text(script)
                                .font(AppFont.englishBody)
                                .foregroundStyle(AppColor.textSecondary)
                                .environment(\.layoutDirection, .leftToRight)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            if !lesson.speakingPrompts.isEmpty {
                SectionHeader(title: "تدرب على النطق")
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Text("انطق هذه الجمل بصوتك واحصل على ملاحظات فورية.")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                        ForEach(Array(lesson.speakingPrompts.enumerated()), id: \.offset) { item in
                            HStack(spacing: AppSpacing.xs) {
                                Text(item.element)
                                    .font(AppFont.englishBody)
                                    .foregroundStyle(AppColor.text)
                                    .environment(\.layoutDirection, .leftToRight)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                                SpeakButton(text: item.element, id: "sp-\(lesson.id)-\(item.offset)", compact: true)
                            }
                        }
                        NavigationLink {
                            SpeakingView(prompts: lesson.speakingPrompts, titleAr: lesson.titleAr)
                        } label: {
                            HStack {
                                Image(systemName: "mic.fill")
                                Text("افتح تدريب النطق")
                                    .font(AppFont.bodyEmphasis)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 48)
                            .foregroundStyle(AppColor.primary)
                            .background(
                                RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                                    .fill(AppColor.primary.opacity(0.10))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if let writingPrompt = lesson.writingPromptAr, !writingPrompt.isEmpty {
                SectionHeader(title: "اكتب")
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Text(writingPrompt)
                            .font(AppFont.callout)
                            .foregroundStyle(AppColor.text)
                            .fixedSize(horizontal: false, vertical: true)
                        TextEditor(text: $writingText)
                            .font(AppFont.englishBody)
                            .environment(\.layoutDirection, .leftToRight)
                            .frame(minHeight: 110)
                            .scrollContentBackground(.hidden)
                            .padding(AppSpacing.xs)
                            .background(
                                RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                                    .fill(AppColor.surfaceMuted)
                            )
                        Text("اكتب هنا ثم انسخ نصّك إلى شاشة المحادثة ليصححه رفيقك.")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                    }
                }
            }

            PrimaryButton(
                title: lesson.practice.isEmpty ? "أنهِ الدرس" : "ابدأ التدريب",
                systemImage: "arrow.left"
            ) {
                withAnimation {
                    if lesson.practice.isEmpty {
                        complete(score: 1)
                    } else {
                        stage = .practice
                    }
                }
            }
        }
    }

    // MARK: مرحلة التدريب

    @ViewBuilder
    private var practiceStage: some View {
        if lesson.practice.indices.contains(practiceIndex) {
            VStack(spacing: AppSpacing.md) {
                AppProgressBar(value: Double(practiceIndex) / Double(max(1, lesson.practice.count)))
                QuestionCardView(
                    question: lesson.practice[practiceIndex],
                    index: practiceIndex,
                    total: lesson.practice.count,
                    nextTitle: practiceIndex == lesson.practice.count - 1 ? "أنهِ الدرس" : "التالي"
                ) { answer in
                    answers.append(answer)
                    if !answer.isCorrect, let wordID = answer.relatedWordID {
                        env.store.markWordMistake(wordID: wordID)
                    }
                    if practiceIndex + 1 < lesson.practice.count {
                        withAnimation(.easeInOut(duration: AppDuration.quick)) {
                            practiceIndex += 1
                        }
                    } else {
                        let correct = answers.filter(\.isCorrect).count
                        complete(score: Double(correct) / Double(max(1, lesson.practice.count)))
                    }
                }
                .id(lesson.practice[practiceIndex].id)
            }
        } else {
            ProgressView().tint(AppColor.primary)
        }
    }

    // MARK: مرحلة الإنهاء

    private var finishedStage: some View {
        let correct = answers.filter(\.isCorrect).count
        let total = max(1, answers.count)
        let score = Double(correct) / Double(total)

        return VStack(spacing: AppSpacing.lg) {
            AppCard {
                VStack(spacing: AppSpacing.md) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(AppColor.success)

                    Text("أحسنت! أكملت الدرس")
                        .font(AppFont.title)
                        .foregroundStyle(AppColor.text)

                    if !answers.isEmpty {
                        Text("\(correct) من \(total) إجابات صحيحة — \(QuizEngine.performanceText(score: score))")
                            .font(AppFont.callout)
                            .foregroundStyle(AppColor.textSecondary)
                            .multilineTextAlignment(.center)
                    }

                    HStack(spacing: AppSpacing.sm) {
                        StatChip(systemImage: "bolt.fill", value: "+\(lesson.xpReward)",
                                 caption: "نقطة خبرة", tint: AppColor.warning)
                        StatChip(systemImage: "flame.fill", value: "\(env.store.profile.currentStreak)",
                                 caption: "أيام متتالية", tint: AppColor.error)
                    }
                }
            }

            if let next = env.store.nextLesson(for: unit.level), next.lesson.id != lesson.id {
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text("الدرس التالي")
                            .font(AppFont.captionEmphasis)
                            .foregroundStyle(AppColor.textSecondary)
                        Text(next.lesson.titleAr)
                            .font(AppFont.bodyEmphasis)
                            .foregroundStyle(AppColor.text)
                        NavigationLink {
                            LessonView(unit: next.unit, lesson: next.lesson)
                        } label: {
                            HStack {
                                Text("تابع")
                                    .font(AppFont.bodyEmphasis)
                                Image(systemName: "arrow.left")
                            }
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 48)
                            .foregroundStyle(.white)
                            .background(
                                RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                                    .fill(AppColor.brandGradient)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            SecondaryButton(title: "رجوع إلى الوحدة", systemImage: "chevron.right") {
                dismiss()
            }
        }
    }

    private func complete(score: Double) {
        let seconds = Int(Date().timeIntervalSince(startedAt))
        env.store.completeLesson(
            lesson,
            unitID: unit.id,
            level: unit.level,
            score: score,
            seconds: seconds
        )
        // كل كلمات الوحدة التي ظهرت في الدرس تدخل نظام المراجعة.
        for word in unit.vocabulary.prefix(6) {
            env.store.ensureProgress(for: word)
        }
        Haptics.success()
        withAnimation { stage = .finished }
    }
}
