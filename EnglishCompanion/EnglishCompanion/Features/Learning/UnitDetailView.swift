import SwiftUI

/// تفاصيل وحدة: دروسها، كلماتها، واختبارها.
struct UnitDetailView: View {

    let unit: LearningUnit
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                header

                SectionHeader(title: "الدروس")
                ForEach(unit.lessons.sorted(by: { $0.order < $1.order })) { lesson in
                    NavigationLink {
                        LessonView(unit: unit, lesson: lesson)
                    } label: {
                        lessonRow(lesson)
                    }
                    .buttonStyle(.plain)
                }

                if !unit.vocabulary.isEmpty {
                    SectionHeader(title: "كلمات الوحدة (\(unit.vocabulary.count))")
                    NavigationLink {
                        UnitVocabularyView(unit: unit)
                    } label: {
                        AppCard {
                            HStack(spacing: AppSpacing.sm) {
                                Image(systemName: "textformat.abc")
                                    .font(.system(size: 20))
                                    .foregroundStyle(AppColor.primary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("تصفّح كلمات الوحدة")
                                        .font(AppFont.bodyEmphasis)
                                        .foregroundStyle(AppColor.text)
                                    Text(unit.vocabulary.prefix(4).map(\.en).joined(separator: " • "))
                                        .font(AppFont.caption)
                                        .foregroundStyle(AppColor.textSecondary)
                                        .lineLimit(1)
                                        .environment(\.layoutDirection, .leftToRight)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(AppColor.textSecondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }

                if !unit.quiz.isEmpty {
                    SectionHeader(title: "اختبار الوحدة")
                    NavigationLink {
                        QuizView(
                            quizID: "\(unit.id)-quiz",
                            titleAr: "اختبار \(unit.titleAr)",
                            questions: unit.quiz
                        )
                    } label: {
                        AppCard(background: AppColor.success.opacity(0.10)) {
                            HStack(spacing: AppSpacing.sm) {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 22))
                                    .foregroundStyle(AppColor.success)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("اختبر نفسك")
                                        .font(AppFont.bodyEmphasis)
                                        .foregroundStyle(AppColor.text)
                                    Text("\(unit.quiz.count) أسئلة متنوعة من الوحدة")
                                        .font(AppFont.caption)
                                        .foregroundStyle(AppColor.textSecondary)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(AppColor.textSecondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle(unit.titleAr)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                HStack {
                    Text(unit.titleEn)
                        .font(AppFont.english)
                        .foregroundStyle(AppColor.text)
                        .environment(\.layoutDirection, .leftToRight)
                    Spacer()
                    LevelBadge(level: unit.level, showsName: false)
                }
                Text(unit.summaryAr)
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                AppProgressBar(value: env.store.completion(of: unit))
                    .padding(.top, AppSpacing.xxs)
            }
        }
    }

    private func lessonRow(_ lesson: Lesson) -> some View {
        let isDone = env.store.isLessonCompleted(lesson.id)
        return AppCard {
            HStack(spacing: AppSpacing.sm) {
                ZStack {
                    Circle()
                        .fill((isDone ? AppColor.success : AppColor.skill(lesson.skill)).opacity(0.14))
                        .frame(width: 42, height: 42)
                    Image(systemName: isDone ? "checkmark" : lesson.skill.systemImage)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(isDone ? AppColor.success : AppColor.skill(lesson.skill))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(lesson.titleAr)
                        .font(AppFont.bodyEmphasis)
                        .foregroundStyle(AppColor.text)
                    HStack(spacing: AppSpacing.xxs) {
                        Text(lesson.skill.arabicName)
                        Text("•")
                        Text("\(lesson.estimatedMinutes) دقيقة")
                        Text("•")
                        Text("+\(lesson.xpReward) نقطة")
                    }
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                }

                Spacer(minLength: 0)
                Image(systemName: "chevron.left")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppColor.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(lesson.titleAr)، \(isDone ? "مكتمل" : "لم يكتمل")")
    }
}
