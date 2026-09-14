import SwiftUI

/// تبويب المحادثة: اختيار الوضع والسيناريو، وسجل المحادثات السابقة.
struct ConversationHomeView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var route: ChatRoute?

    struct ChatRoute: Hashable, Identifiable {
        let mode: ConversationMode
        let scenarioID: String?
        var id: String { mode.rawValue + (scenarioID ?? "") }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    header

                    if env.ai.isDemoMode {
                        demoNotice
                    }

                    SectionHeader(title: "اختر نوع المحادثة")
                    ForEach(ConversationMode.allCases.filter { $0 != .rolePlay }) { mode in
                        NavigationLink(value: ChatRoute(mode: mode, scenarioID: nil)) {
                            modeRow(mode)
                        }
                        .buttonStyle(.plain)
                    }

                    SectionHeader(title: "تمثيل أدوار")
                    Text("اختر موقفًا حقيقيًا وتدرّب عليه كما لو كنت فيه.")
                        .font(AppFont.caption)
                        .foregroundStyle(AppColor.textSecondary)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: AppSpacing.sm),
                                        GridItem(.flexible(), spacing: AppSpacing.sm)],
                              spacing: AppSpacing.sm) {
                        ForEach(RolePlayScenario.all) { scenario in
                            NavigationLink(value: ChatRoute(mode: .rolePlay, scenarioID: scenario.id)) {
                                scenarioTile(scenario)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    historySection
                }
                .padding(.horizontal, AppSpacing.screen)
                .padding(.bottom, AppSpacing.xl)
            }
            .background(AppColor.background.ignoresSafeArea())
            .navigationTitle("المحادثة")
            .navigationDestination(for: ChatRoute.self) { route in
                ChatView(
                    mode: route.mode,
                    scenario: RolePlayScenario.scenario(id: route.scenarioID)
                )
            }
            .navigationDestination(for: ConversationRecord.self) { record in
                ConversationTranscriptView(conversation: record)
            }
        }
    }

    private var header: some View {
        AppCard(background: AppColor.primary.opacity(0.08)) {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text("تحدث مع رفيقك")
                    .font(AppFont.heading)
                    .foregroundStyle(AppColor.text)
                Text("رفيقك يعرف مستواك (\(env.store.profile.level.rawValue))، والكلمات التي تتعلمها، وأخطاءك السابقة — ويتحدث بلغة تناسبك.")
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var demoNotice: some View {
        AppCard(background: AppColor.warning.opacity(0.12)) {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Label("الوضع التجريبي", systemImage: "exclamationmark.circle.fill")
                    .font(AppFont.bodyEmphasis)
                    .foregroundStyle(AppColor.warning)
                Text("لم تضف مفتاح ذكاء اصطناعي بعد، لذلك تعمل المحادثة الآن بمحرّك قواعد محدود داخل الجهاز — وليس بذكاء اصطناعي حقيقي. أضف مفتاحك لتفعيل المحادثة الكاملة.")
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.text)
                    .fixedSize(horizontal: false, vertical: true)
                NavigationLink {
                    AISettingsView()
                } label: {
                    Text("افتح إعدادات الذكاء الاصطناعي")
                        .font(AppFont.captionEmphasis)
                        .foregroundStyle(AppColor.primary)
                }
            }
        }
    }

    private func modeRow(_ mode: ConversationMode) -> some View {
        AppCard {
            HStack(spacing: AppSpacing.sm) {
                ZStack {
                    Circle()
                        .fill(AppColor.primary.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: mode.systemImage)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(AppColor.primary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.titleAr)
                        .font(AppFont.bodyEmphasis)
                        .foregroundStyle(AppColor.text)
                    Text(mode.subtitleAr)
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

    private func scenarioTile(_ scenario: RolePlayScenario) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Image(systemName: scenario.systemImage)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(AppColor.secondary)
            Text(scenario.titleAr)
                .font(AppFont.bodyEmphasis)
                .foregroundStyle(AppColor.text)
            Text(scenario.titleEn)
                .font(AppFont.caption)
                .foregroundStyle(AppColor.textSecondary)
                .environment(\.layoutDirection, .leftToRight)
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
    }

    @ViewBuilder
    private var historySection: some View {
        let history = env.store.conversations
        if !history.isEmpty {
            SectionHeader(title: "محادثاتك السابقة")
            ForEach(history.prefix(8)) { record in
                NavigationLink(value: record) {
                    AppCard {
                        HStack(spacing: AppSpacing.sm) {
                            Image(systemName: record.mode.systemImage)
                                .foregroundStyle(AppColor.primary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.titleAr)
                                    .font(AppFont.bodyEmphasis)
                                    .foregroundStyle(AppColor.text)
                                Text("\(record.userMessageCount) رسالة • \(record.level.rawValue)")
                                    .font(AppFont.caption)
                                    .foregroundStyle(AppColor.textSecondary)
                            }
                            Spacer(minLength: 0)
                            if let grammar = record.grammarScore {
                                Text("\(grammar)%")
                                    .font(AppFont.captionEmphasis)
                                    .foregroundStyle(AppColor.success)
                                    .environment(\.layoutDirection, .leftToRight)
                            }
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}
