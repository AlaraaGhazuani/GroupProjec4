import SwiftUI

/// شاشة التعلم: المستويات ووحداتها.
struct LearningView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var selectedLevel: CEFRLevel?

    private var level: CEFRLevel {
        selectedLevel ?? env.store.profile.level
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    levelPicker

                    levelSummary

                    let units = env.curriculum.units(for: level)
                    if units.isEmpty {
                        EmptyStateView(
                            systemImage: "books.vertical",
                            title: "لا توجد وحدات في هذا المستوى بعد",
                            message: "محتوى هذا المستوى قيد الإضافة. تابع في مستواك الحالي حتى يصبح جاهزًا.",
                            actionTitle: "ارجع إلى مستواي"
                        ) {
                            selectedLevel = env.store.profile.level
                        }
                    } else {
                        ForEach(units) { unit in
                            NavigationLink(value: unit.id) {
                                unitRow(unit)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, AppSpacing.screen)
                .padding(.bottom, AppSpacing.xl)
            }
            .background(AppColor.background.ignoresSafeArea())
            .navigationTitle("التعلم")
            .navigationDestination(for: String.self) { unitID in
                if let unit = env.curriculum.unit(id: unitID) {
                    UnitDetailView(unit: unit)
                } else {
                    EmptyStateView(
                        systemImage: "questionmark.folder",
                        title: "الوحدة غير متاحة",
                        message: "تعذّر العثور على هذه الوحدة."
                    )
                }
            }
        }
    }

    private var levelPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.xs) {
                ForEach(CEFRLevel.allCases) { item in
                    let isSelected = item == level
                    let isCurrent = item == env.store.profile.level
                    Button {
                        Haptics.light()
                        withAnimation(.easeInOut(duration: AppDuration.quick)) {
                            selectedLevel = item
                        }
                    } label: {
                        VStack(spacing: 2) {
                            Text(item.rawValue)
                                .font(.system(.subheadline, design: .rounded, weight: .bold))
                                .environment(\.layoutDirection, .leftToRight)
                            if isCurrent {
                                Text("مستواك")
                                    .font(.system(size: 9, weight: .semibold))
                            }
                        }
                        .foregroundStyle(isSelected ? .white : AppColor.text)
                        .frame(minWidth: 58)
                        .padding(.vertical, AppSpacing.xs)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                                .fill(isSelected ? AnyShapeStyle(AppColor.brandGradient) : AnyShapeStyle(AppColor.surface))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                                .strokeBorder(isCurrent && !isSelected ? AppColor.primary : AppColor.border, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("المستوى \(item.rawValue)\(isCurrent ? "، مستواك الحالي" : "")")
                }
            }
            .padding(.vertical, AppSpacing.xxs)
        }
    }

    private var levelSummary: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(level.displayTitle)
                    .font(AppFont.heading)
                    .foregroundStyle(AppColor.text)
                    .environment(\.layoutDirection, .leftToRight)
                Text(level.summaryAr)
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let curriculum = env.curriculum.curriculum(for: level) {
                    HStack(spacing: AppSpacing.sm) {
                        TagChip(text: "\(curriculum.units.count) وحدة", tint: AppColor.primary)
                        TagChip(text: "\(curriculum.lessonCount) درس", tint: AppColor.secondary)
                        TagChip(text: "\(curriculum.wordCount) كلمة", tint: AppColor.info)
                    }
                    .padding(.top, 2)
                }
            }
        }
    }

    private func unitRow(_ unit: LearningUnit) -> some View {
        let completion = env.store.completion(of: unit)
        return AppCard {
            HStack(spacing: AppSpacing.sm) {
                ZStack {
                    Circle()
                        .fill(AppColor.primary.opacity(0.12))
                        .frame(width: 48, height: 48)
                    Image(systemName: unit.systemImage)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(AppColor.primary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: AppSpacing.xxs) {
                        Text("\(unit.order).")
                            .font(AppFont.captionEmphasis)
                            .foregroundStyle(AppColor.textSecondary)
                        Text(unit.titleAr)
                            .font(AppFont.bodyEmphasis)
                            .foregroundStyle(AppColor.text)
                    }
                    Text(unit.titleEn)
                        .font(AppFont.caption)
                        .foregroundStyle(AppColor.textSecondary)
                        .environment(\.layoutDirection, .leftToRight)
                    AppProgressBar(value: completion, height: 6)
                        .padding(.top, 2)
                }

                Spacer(minLength: 0)

                VStack(spacing: 2) {
                    Text("\(Int((completion * 100).rounded()))%")
                        .font(AppFont.captionEmphasis)
                        .foregroundStyle(completion >= 1 ? AppColor.success : AppColor.textSecondary)
                        .environment(\.layoutDirection, .leftToRight)
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppColor.textSecondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(unit.titleAr)، \(Int((completion * 100).rounded())) بالمئة مكتمل")
    }
}
