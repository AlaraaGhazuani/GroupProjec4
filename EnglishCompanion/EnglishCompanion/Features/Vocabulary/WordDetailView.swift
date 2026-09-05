import SwiftUI

/// تفاصيل كلمة واحدة مع حالتها في نظام المراجعة.
struct WordDetailView: View {

    let word: VocabularyWord
    @Environment(AppEnvironment.self) private var env

    private var progress: VocabularyProgress? {
        env.store.vocabularyProgress(for: word.id)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(word.en)
                                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                                    .foregroundStyle(AppColor.text)
                                    .environment(\.layoutDirection, .leftToRight)
                                Text(word.phonetic)
                                    .font(AppFont.mono)
                                    .foregroundStyle(AppColor.textSecondary)
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                            Spacer()
                            VStack(spacing: AppSpacing.xs) {
                                SpeakButton(text: word.en, id: "detail-\(word.id)")
                                SpeakButton(text: word.en, id: "detail-slow-\(word.id)", slow: true, compact: true)
                            }
                        }

                        Text(word.ar)
                            .font(AppFont.title)
                            .foregroundStyle(AppColor.primary)

                        HStack(spacing: AppSpacing.xs) {
                            TagChip(text: word.partOfSpeechAr, tint: AppColor.info)
                            TagChip(text: word.category, tint: AppColor.secondary)
                            TagChip(text: word.level.rawValue, tint: AppColor.primary)
                            TagChip(text: word.difficultyAr, tint: AppColor.warning)
                        }
                    }
                }

                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        SectionHeader(title: "في جملة")
                        HStack(alignment: .top, spacing: AppSpacing.xs) {
                            Text(word.example)
                                .font(AppFont.englishBody)
                                .foregroundStyle(AppColor.text)
                                .environment(\.layoutDirection, .leftToRight)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            SpeakButton(text: word.example, id: "ex-\(word.id)", compact: true)
                        }
                        Text(word.exampleAr)
                            .font(AppFont.caption)
                            .foregroundStyle(AppColor.textSecondary)
                    }
                }

                if let progress {
                    AppCard {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            SectionHeader(title: "حالتك مع هذه الكلمة")
                            HStack(spacing: AppSpacing.sm) {
                                StatChip(
                                    systemImage: "checkmark.circle.fill",
                                    value: "\(progress.correctCount)",
                                    caption: "إجابات صحيحة",
                                    tint: AppColor.success
                                )
                                StatChip(
                                    systemImage: "xmark.circle.fill",
                                    value: "\(progress.wrongCount)",
                                    caption: "أخطاء",
                                    tint: AppColor.error
                                )
                                StatChip(
                                    systemImage: "square.stack.3d.up.fill",
                                    value: "\(progress.box)/5",
                                    caption: "مستوى الحفظ",
                                    tint: AppColor.primary
                                )
                            }
                            Text(progress.isDue
                                 ? "هذه الكلمة مستحقة للمراجعة الآن."
                                 : "المراجعة القادمة: \(SpacedRepetitionScheduler.dueDescription(intervalDays: progress.intervalDays))")
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.textSecondary)
                        }
                    }
                }

                PrimaryButton(
                    title: env.store.isSaved(word.id) ? "إزالة من المراجعة" : "أضف للمراجعة",
                    systemImage: env.store.isSaved(word.id) ? "bookmark.slash" : "bookmark.fill"
                ) {
                    env.store.toggleSaved(word)
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle(word.en)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// كلمات وحدة واحدة مع بحث.
struct UnitVocabularyView: View {
    let unit: LearningUnit
    @Environment(AppEnvironment.self) private var env
    @State private var query = ""

    private var filtered: [VocabularyWord] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return unit.vocabulary }
        return unit.vocabulary.filter {
            $0.en.localizedCaseInsensitiveContains(trimmed) || $0.ar.contains(trimmed)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.sm) {
                if filtered.isEmpty {
                    EmptyStateView(
                        systemImage: "magnifyingglass",
                        title: "لا نتائج",
                        message: "لم نجد كلمة تطابق بحثك في هذه الوحدة.",
                        actionTitle: "امسح البحث"
                    ) { query = "" }
                } else {
                    ForEach(filtered) { word in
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
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
        .searchable(text: $query, prompt: "ابحث عن كلمة")
        .navigationTitle(unit.titleAr)
        .navigationBarTitleDisplayMode(.inline)
    }
}
