import SwiftUI

/// تقييم نهاية المحادثة.
struct ConversationReportView: View {

    let conversation: ConversationRecord
    var evaluation: AIConversationEvaluation?
    var error: AppError?

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss

    private var grammar: Int { evaluation?.grammar ?? conversation.grammarScore ?? 0 }
    private var vocabulary: Int { evaluation?.vocabulary ?? conversation.vocabularyScore ?? 0 }
    private var fluency: Int { evaluation?.fluency ?? conversation.fluencyScore ?? 0 }
    private var accuracy: Int { evaluation?.accuracy ?? conversation.accuracyScore ?? 0 }
    private var focus: LanguageSkill? { evaluation?.focusArea ?? conversation.focusArea }
    private var recommendations: [String] {
        evaluation?.recommendationsAr ?? conversation.recommendationsAr
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                if let error {
                    ErrorStateView(error: error)
                }

                AppCard {
                    VStack(spacing: AppSpacing.md) {
                        Text("تقييم المحادثة")
                            .font(AppFont.title)
                            .foregroundStyle(AppColor.text)

                        scoreRow("Grammar", "القواعد", grammar, AppColor.skill(.grammar))
                        scoreRow("Vocabulary", "المفردات", vocabulary, AppColor.skill(.vocabulary))
                        scoreRow("Fluency", "الطلاقة", fluency, AppColor.skill(.speaking))
                        scoreRow("Accuracy", "الدقة", accuracy, AppColor.success)
                    }
                }

                if let focus {
                    AppCard(background: AppColor.warning.opacity(0.10)) {
                        VStack(alignment: .leading, spacing: AppSpacing.xs) {
                            Text("أكثر شيء تحتاج إلى تحسينه")
                                .font(AppFont.captionEmphasis)
                                .foregroundStyle(AppColor.textSecondary)
                            HStack(spacing: AppSpacing.xs) {
                                Image(systemName: focus.systemImage)
                                    .foregroundStyle(AppColor.skill(focus))
                                Text(focus.englishName)
                                    .font(AppFont.heading)
                                    .foregroundStyle(AppColor.text)
                                    .environment(\.layoutDirection, .leftToRight)
                                Text("(\(focus.arabicName))")
                                    .font(AppFont.callout)
                                    .foregroundStyle(AppColor.textSecondary)
                            }
                        }
                    }
                }

                if !recommendations.isEmpty {
                    AppCard {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            SectionHeader(title: "توصيات لك")
                            ForEach(Array(recommendations.enumerated()), id: \.offset) { item in
                                HStack(alignment: .top, spacing: AppSpacing.xs) {
                                    Text("\(item.offset + 1).")
                                        .font(AppFont.captionEmphasis)
                                        .foregroundStyle(AppColor.primary)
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

                AppCard {
                    HStack(spacing: AppSpacing.sm) {
                        StatChip(systemImage: "bubble.left.fill",
                                 value: "\(conversation.userMessageCount)",
                                 caption: "رسائلك", tint: AppColor.primary)
                        StatChip(systemImage: "bolt.fill",
                                 value: "+\(XPRules.conversationXP(userMessages: conversation.userMessageCount))",
                                 caption: "نقطة خبرة", tint: AppColor.warning)
                        StatChip(systemImage: "flame.fill",
                                 value: "\(env.store.profile.currentStreak)",
                                 caption: "أيام متتالية", tint: AppColor.error)
                    }
                }

                PrimaryButton(title: "تم", systemImage: "checkmark") { dismiss() }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("التقييم")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
    }

    private func scoreRow(_ english: String, _ arabic: String, _ score: Int, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(english)
                    .font(AppFont.bodyEmphasis)
                    .foregroundStyle(AppColor.text)
                    .environment(\.layoutDirection, .leftToRight)
                Text("• \(arabic)")
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                Spacer()
                Text("\(score)%")
                    .font(AppFont.bodyEmphasis)
                    .foregroundStyle(tint)
                    .environment(\.layoutDirection, .leftToRight)
            }
            AppProgressBar(value: Double(score) / 100, height: 8)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(arabic): \(score) بالمئة")
    }
}

/// عرض نص محادثة سابقة.
struct ConversationTranscriptView: View {
    let conversation: ConversationRecord
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.md) {
                ForEach(conversation.sortedMessages) { message in
                    ChatBubbleView(
                        role: message.role,
                        text: message.text,
                        corrections: decode(message),
                        isFromSpeech: message.isFromSpeech
                    )
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.vertical, AppSpacing.md)
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle(conversation.titleAr)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if conversation.grammarScore != nil {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink("التقييم") {
                        ConversationReportView(conversation: conversation)
                    }
                    .font(AppFont.captionEmphasis)
                }
            }
        }
    }

    private func decode(_ message: ConversationMessageRecord) -> [AICorrection] {
        guard let data = message.correctionsData else { return [] }
        return (try? JSONDecoder().decode([AICorrection].self, from: data)) ?? []
    }
}
