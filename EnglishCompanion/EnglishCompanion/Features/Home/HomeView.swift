import SwiftUI

/// الشاشة الرئيسية: لوحة تحكم مختصرة تخبر المستخدم دائمًا بخطوته التالية.
struct HomeView: View {

    @Binding var selection: MainTabView.Tab
    @Environment(AppEnvironment.self) private var env
    @State private var path = NavigationPath()

    private var profile: UserProfile { env.store.profile }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: AppSpacing.md) {
                    header
                    levelCard
                    dailyGoalCard
                    continueLearningCard
                    quickActions
                    streakCard
                    if env.store.isReadyForNextLevel {
                        promotionCard
                    }
                }
                .padding(.horizontal, AppSpacing.screen)
                .padding(.top, AppSpacing.xs)
                .padding(.bottom, AppSpacing.xl)
            }
            .background(AppColor.background.ignoresSafeArea())
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink(value: HomeRoute.settings) {
                        Image(systemName: "gearshape")
                            .foregroundStyle(AppColor.textSecondary)
                    }
                    .accessibilityLabel("الإعدادات")
                }
            }
            .navigationDestination(for: HomeRoute.self) { route in
                destination(for: route)
            }
        }
    }

    // MARK: الأقسام

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("مرحبًا 👋")
                    .font(AppFont.title)
                    .foregroundStyle(AppColor.text)
                Text("جاهز لتتعلم اليوم يا \(profile.greetingName)؟")
                    .font(AppFont.callout)
                    .foregroundStyle(AppColor.textSecondary)
            }
            Spacer()
            LevelBadge(level: profile.level, showsName: false)
        }
        .padding(.top, AppSpacing.xs)
        .accessibilityElement(children: .combine)
    }

    private var levelCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(profile.level.displayTitle)
                            .font(AppFont.heading)
                            .foregroundStyle(AppColor.text)
                            .environment(\.layoutDirection, .leftToRight)
                        Text("\(Int((profile.levelProgress * 100).rounded()))% مكتمل من هذا المستوى")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                    }
                    Spacer()
                    ProgressRing(
                        value: profile.levelProgress,
                        size: 62,
                        lineWidth: 8,
                        label: "\(Int((profile.levelProgress * 100).rounded()))%"
                    )
                }

                AppProgressBar(value: profile.levelProgress)

                HStack(spacing: AppSpacing.sm) {
                    StatChip(systemImage: "bolt.fill", value: "\(profile.totalXP)",
                             caption: "نقطة خبرة", tint: AppColor.warning)
                    StatChip(systemImage: "flame.fill", value: "\(profile.currentStreak)",
                             caption: "أيام متتالية", tint: AppColor.error)
                    StatChip(systemImage: "textformat.abc", value: "\(profile.wordsLearned)",
                             caption: "كلمة", tint: AppColor.primary)
                }
            }
        }
    }

    private var dailyGoalCard: some View {
        let goal = max(1, env.store.settings.dailyGoalMinutes)
        let minutes = env.store.minutesLearnedToday()
        let progress = min(1, Double(minutes) / Double(goal))

        return AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack {
                    Label("هدف اليوم", systemImage: "target")
                        .font(AppFont.heading)
                        .foregroundStyle(AppColor.text)
                    Spacer()
                    Text("\(minutes) / \(goal) دقيقة")
                        .font(AppFont.captionEmphasis)
                        .foregroundStyle(progress >= 1 ? AppColor.success : AppColor.textSecondary)
                }
                AppProgressBar(value: progress)
                Text(progress >= 1
                     ? "أنجزت هدف اليوم. كل دقيقة إضافية مكسب 👏"
                     : "تبقّى \(max(0, goal - minutes)) دقيقة للوصول إلى هدفك اليوم.")
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
            }
        }
    }

    @ViewBuilder
    private var continueLearningCard: some View {
        if let next = env.store.nextLesson(for: profile.level) {
            AppCard {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    HStack {
                        Label("درس اليوم", systemImage: "book.fill")
                            .font(AppFont.heading)
                            .foregroundStyle(AppColor.text)
                        Spacer()
                        Text("\(next.lesson.estimatedMinutes) دقيقة")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(next.lesson.titleAr)
                            .font(AppFont.bodyEmphasis)
                            .foregroundStyle(AppColor.text)
                        Text("\(next.unit.titleAr) • \(next.lesson.skill.arabicName)")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                    }

                    NavigationLink(value: HomeRoute.lesson(unitID: next.unit.id, lessonID: next.lesson.id)) {
                        HStack {
                            Text("ابدأ")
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
        } else {
            AppCard {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    Text("أكملت كل دروس مستواك 🎉")
                        .font(AppFont.heading)
                        .foregroundStyle(AppColor.text)
                    Text("راجع كلماتك، أو تدرّب على المحادثة، أو انتقل إلى المستوى التالي عند اكتمال النقاط.")
                        .font(AppFont.caption)
                        .foregroundStyle(AppColor.textSecondary)
                    SecondaryButton(title: "افتح المراجعة", systemImage: "arrow.triangle.2.circlepath") {
                        selection = .review
                    }
                }
            }
        }
    }

    private var quickActions: some View {
        VStack(spacing: AppSpacing.sm) {
            SectionHeader(title: "خطوتك التالية")

            HStack(spacing: AppSpacing.sm) {
                NavigationLink(value: HomeRoute.wordsOfDay) {
                    actionTile(
                        icon: "textformat.abc",
                        title: "كلمات اليوم",
                        subtitle: "١٠ كلمات",
                        tint: AppColor.primary
                    )
                }
                .buttonStyle(.plain)

                Button {
                    selection = .chat
                } label: {
                    actionTile(
                        icon: "bubble.left.and.bubble.right.fill",
                        title: "محادثة اليوم",
                        subtitle: "٥ دقائق",
                        tint: AppColor.secondary
                    )
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: AppSpacing.sm) {
                NavigationLink(value: HomeRoute.quickQuiz) {
                    actionTile(
                        icon: "checkmark.circle.fill",
                        title: "اختبار سريع",
                        subtitle: "٥ أسئلة",
                        tint: AppColor.success
                    )
                }
                .buttonStyle(.plain)

                Button {
                    selection = .review
                } label: {
                    actionTile(
                        icon: "arrow.triangle.2.circlepath",
                        title: "المراجعة الذكية",
                        subtitle: env.store.dueWordCount > 0
                            ? "\(env.store.dueWordCount) كلمة مستحقة"
                            : "لا شيء الآن",
                        tint: AppColor.warning
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func actionTile(icon: String, title: String, subtitle: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(tint)
            Text(title)
                .font(AppFont.bodyEmphasis)
                .foregroundStyle(AppColor.text)
            Text(subtitle)
                .font(AppFont.caption)
                .foregroundStyle(AppColor.textSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                .fill(AppColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                .strokeBorder(AppColor.border.opacity(0.6), lineWidth: 0.8)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title)، \(subtitle)")
    }

    private var streakCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack {
                    Label("سلسلتك", systemImage: "flame.fill")
                        .font(AppFont.heading)
                        .foregroundStyle(AppColor.text)
                    Spacer()
                    Text("🔥 \(profile.currentStreak) أيام متتالية")
                        .font(AppFont.captionEmphasis)
                        .foregroundStyle(AppColor.error)
                }

                HStack(spacing: AppSpacing.xs) {
                    ForEach(Array(env.store.recentDays(7).enumerated()), id: \.offset) { item in
                        let active = (item.element.progress?.xpEarned ?? 0) > 0
                        VStack(spacing: 4) {
                            Circle()
                                .fill(active ? AppColor.error.opacity(0.85) : AppColor.surfaceMuted)
                                .frame(width: 28, height: 28)
                                .overlay {
                                    if active {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                            Text(DateTools.arabicWeekdayInitial(for: item.element.date))
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("سلسلة الأيام السبعة الماضية")
            }
        }
    }

    private var promotionCard: some View {
        AppCard(background: AppColor.success.opacity(0.10)) {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text("أنت جاهز للمستوى التالي 🎉")
                    .font(AppFont.heading)
                    .foregroundStyle(AppColor.text)
                Text("جمعت نقاطًا كافية للانتقال من \(profile.level.rawValue) إلى \(profile.level.next?.rawValue ?? "").")
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                PrimaryButton(title: "انتقل إلى المستوى التالي", systemImage: "arrow.up") {
                    env.store.promoteLevel()
                }
            }
        }
    }

    // MARK: التنقّل

    @ViewBuilder
    private func destination(for route: HomeRoute) -> some View {
        switch route {
        case .lesson(let unitID, let lessonID):
            if let unit = env.curriculum.unit(id: unitID),
               let lesson = unit.lessons.first(where: { $0.id == lessonID }) {
                LessonView(unit: unit, lesson: lesson)
            } else {
                EmptyStateView(
                    systemImage: "book.closed",
                    title: "الدرس غير متاح",
                    message: "تعذّر العثور على هذا الدرس في المحتوى الحالي."
                )
            }
        case .wordsOfDay:
            WordsOfDayView()
        case .quickQuiz:
            QuizView(
                quizID: "quick-\(DateTools.dayKey(for: Date()))",
                titleAr: "اختبار سريع",
                questions: env.curriculum.quickQuiz(
                    level: profile.level,
                    count: 5,
                    seed: DateTools.dayKey(for: Date())
                )
            )
        case .settings:
            SettingsView()
        }
    }
}

/// مسارات التنقّل من الشاشة الرئيسية.
enum HomeRoute: Hashable {
    case lesson(unitID: String, lessonID: String)
    case wordsOfDay
    case quickQuiz
    case settings
}
