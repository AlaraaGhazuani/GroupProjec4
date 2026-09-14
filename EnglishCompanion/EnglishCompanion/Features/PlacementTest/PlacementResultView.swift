import SwiftUI

/// نتيجة اختبار تحديد المستوى.
struct PlacementResultView: View {

    let result: PlacementResult
    var seconds: Int = 0

    @Environment(AppEnvironment.self) private var env

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                VStack(spacing: AppSpacing.sm) {
                    Text("مستواك الحالي")
                        .font(AppFont.callout)
                        .foregroundStyle(AppColor.textSecondary)

                    Text(result.level.displayTitle)
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .foregroundStyle(AppColor.primary)
                        .environment(\.layoutDirection, .leftToRight)

                    Text(result.level.arabicName)
                        .font(AppFont.heading)
                        .foregroundStyle(AppColor.text)

                    Text(result.level.summaryAr)
                        .font(AppFont.body)
                        .foregroundStyle(AppColor.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, AppSpacing.sm)
                }
                .padding(.top, AppSpacing.lg)

                AppCard {
                    HStack(spacing: AppSpacing.sm) {
                        StatChip(
                            systemImage: "checkmark.circle.fill",
                            value: "\(result.correctCount)/\(result.totalCount)",
                            caption: "إجابات صحيحة",
                            tint: AppColor.success
                        )
                        StatChip(
                            systemImage: "percent",
                            value: "\(result.scorePercent)%",
                            caption: "النسبة",
                            tint: AppColor.primary
                        )
                        StatChip(
                            systemImage: "clock",
                            value: "\(max(1, seconds / 60))",
                            caption: "دقيقة",
                            tint: AppColor.info
                        )
                    }
                }

                if !result.skillAccuracy.isEmpty {
                    AppCard {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            SectionHeader(title: "أداؤك حسب المهارة")
                            ForEach(LanguageSkill.allCases) { skill in
                                if let accuracy = result.skillAccuracy[skill] {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Label(skill.arabicName, systemImage: skill.systemImage)
                                                .font(AppFont.caption)
                                                .foregroundStyle(AppColor.text)
                                            Spacer()
                                            Text("\(Int((accuracy * 100).rounded()))%")
                                                .font(AppFont.captionEmphasis)
                                                .foregroundStyle(AppColor.textSecondary)
                                                .environment(\.layoutDirection, .leftToRight)
                                        }
                                        AppProgressBar(value: accuracy, height: 7)
                                    }
                                }
                            }
                        }
                    }
                }

                AppCard(background: AppColor.primary.opacity(0.08)) {
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text("سنبدأ من هنا.")
                            .font(AppFont.heading)
                            .foregroundStyle(AppColor.text)
                        Text("خطتك جاهزة: دروس قصيرة يوميًا، كلمات جديدة، ومراجعة ذكية تركّز على ما تنساه.")
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                PrimaryButton(title: "ابدأ التعلّم", systemImage: "arrow.left") {
                    env.store.applyPlacement(result)
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("النتيجة")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
    }
}
