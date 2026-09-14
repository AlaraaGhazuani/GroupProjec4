import SwiftUI

/// الملف الشخصي: المستوى، النقاط، السلسلة، الإحصائيات والإنجازات.
struct ProfileView: View {

    @Environment(AppEnvironment.self) private var env

    private var profile: UserProfile { env.store.profile }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.md) {
                    headerCard
                    statsGrid
                    achievementsSection
                    subscriptionCard
                    NavigationLink {
                        SettingsView()
                    } label: {
                        AppCard {
                            HStack(spacing: AppSpacing.sm) {
                                Image(systemName: "gearshape.fill")
                                    .foregroundStyle(AppColor.primary)
                                Text("الإعدادات")
                                    .font(AppFont.bodyEmphasis)
                                    .foregroundStyle(AppColor.text)
                                Spacer()
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(AppColor.textSecondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, AppSpacing.screen)
                .padding(.bottom, AppSpacing.xl)
            }
            .background(AppColor.background.ignoresSafeArea())
            .navigationTitle("حسابي")
        }
    }

    private var headerCard: some View {
        AppCard {
            VStack(spacing: AppSpacing.md) {
                ZStack {
                    Circle()
                        .fill(AppColor.brandGradient)
                        .frame(width: 84, height: 84)
                    Text(initials)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }

                VStack(spacing: 4) {
                    Text(profile.greetingName)
                        .font(AppFont.title)
                        .foregroundStyle(AppColor.text)
                    LevelBadge(level: profile.level)
                }

                VStack(spacing: AppSpacing.xs) {
                    AppProgressBar(value: profile.levelProgress)
                    HStack {
                        Text("\(profile.totalXP) نقطة")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                        Spacer()
                        if profile.level.next != nil {
                            Text("تبقّى \(LevelCalculator.xpToNextLevel(xp: profile.totalXP, level: profile.level)) نقطة للمستوى التالي")
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.textSecondary)
                        } else {
                            Text("أعلى مستوى 🎉")
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.success)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var initials: String {
        let name = profile.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = name.first else { return "E" }
        return String(first).uppercased()
    }

    private var statsGrid: some View {
        VStack(spacing: AppSpacing.sm) {
            HStack(spacing: AppSpacing.sm) {
                StatChip(systemImage: "flame.fill", value: "\(profile.currentStreak)",
                         caption: "سلسلة حالية", tint: AppColor.error)
                StatChip(systemImage: "crown.fill", value: "\(profile.longestStreak)",
                         caption: "أطول سلسلة", tint: AppColor.warning)
                StatChip(systemImage: "book.fill", value: "\(profile.lessonsCompleted)",
                         caption: "درس مكتمل", tint: AppColor.primary)
            }
            HStack(spacing: AppSpacing.sm) {
                StatChip(systemImage: "textformat.abc", value: "\(profile.wordsLearned)",
                         caption: "كلمة", tint: AppColor.secondary)
                StatChip(systemImage: "bubble.left.and.bubble.right.fill",
                         value: "\(profile.conversationsCompleted)",
                         caption: "محادثة", tint: AppColor.info)
                StatChip(systemImage: "clock.fill", value: "\(profile.totalLearningMinutes)",
                         caption: "دقيقة تعلّم", tint: AppColor.success)
            }
        }
    }

    @ViewBuilder
    private var achievementsSection: some View {
        let unlocked = env.store.unlockedAchievements
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            SectionHeader(title: "الإنجازات (\(unlocked.count)/\(AchievementKind.allCases.count))")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: AppSpacing.sm),
                                GridItem(.flexible(), spacing: AppSpacing.sm)],
                      spacing: AppSpacing.sm) {
                ForEach(AchievementKind.allCases) { kind in
                    achievementTile(kind, isUnlocked: unlocked.contains(kind))
                }
            }
        }
    }

    private func achievementTile(_ kind: AchievementKind, isUnlocked: Bool) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack {
                Image(systemName: kind.systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isUnlocked ? AppColor.warning : AppColor.textSecondary.opacity(0.5))
                Spacer()
                if isUnlocked {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AppColor.success)
                        .font(.system(size: 14))
                }
            }
            Text(kind.titleAr)
                .font(AppFont.bodyEmphasis)
                .foregroundStyle(isUnlocked ? AppColor.text : AppColor.textSecondary)
            Text(kind.detailAr)
                .font(AppFont.caption)
                .foregroundStyle(AppColor.textSecondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            if !isUnlocked {
                AppProgressBar(value: env.store.achievementProgress(kind), height: 5)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                .fill(AppColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous)
                .strokeBorder(isUnlocked ? AppColor.warning.opacity(0.4) : AppColor.border.opacity(0.6),
                              lineWidth: 1)
        )
        .opacity(isUnlocked ? 1 : 0.75)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(kind.titleAr)، \(isUnlocked ? "مفتوح" : "مغلق")")
    }

    private var subscriptionCard: some View {
        NavigationLink {
            PaywallView()
        } label: {
            AppCard(background: AppColor.primary.opacity(0.08)) {
                HStack(spacing: AppSpacing.sm) {
                    Image(systemName: env.subscriptions.isPremium ? "checkmark.seal.fill" : "sparkles")
                        .font(.system(size: 22))
                        .foregroundStyle(AppColor.primary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(env.subscriptions.isPremium ? "النسخة المميزة مفعّلة" : "النسخة المميزة")
                            .font(AppFont.bodyEmphasis)
                            .foregroundStyle(AppColor.text)
                        Text(env.subscriptions.isPremium
                             ? "شكرًا لدعمك."
                             : "كل ميزات النسخة الأولى مجانية — اطّلع على ما هو قادم.")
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
