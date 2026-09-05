import SwiftUI

/// تبويب المراجعة: طابور المراجعة الذكية والكلمات المحفوظة والإحصائيات.
struct ReviewHomeView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var showSession = false

    private var dueCount: Int { env.store.dueWordCount }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    dueCard
                    statsCard
                    savedSection
                }
                .padding(.horizontal, AppSpacing.screen)
                .padding(.bottom, AppSpacing.xl)
            }
            .background(AppColor.background.ignoresSafeArea())
            .navigationTitle("المراجعة")
            .navigationDestination(isPresented: $showSession) {
                ReviewSessionView()
            }
        }
    }

    private var dueCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack {
                    Label("المراجعة الذكية", systemImage: "arrow.triangle.2.circlepath")
                        .font(AppFont.heading)
                        .foregroundStyle(AppColor.text)
                    Spacer()
                    if dueCount > 0 {
                        Text("\(dueCount)")
                            .font(AppFont.captionEmphasis)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppColor.error))
                    }
                }

                Text(dueCount > 0
                     ? "لديك \(dueCount) كلمة مستحقة اليوم. الكلمات التي تخطئ فيها تعود أسرع، والتي تتقنها تبتعد."
                     : "لا توجد كلمات مستحقة الآن. أضف كلمات جديدة من «كلمات اليوم» أو من الوحدات.")
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if dueCount > 0 {
                    PrimaryButton(title: "ابدأ المراجعة", systemImage: "play.fill") {
                        showSession = true
                    }
                } else {
                    NavigationLink {
                        WordsOfDayView()
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("أضف كلمات جديدة")
                                .font(AppFont.bodyEmphasis)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 50)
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
    }

    private var statsCard: some View {
        let all = env.store.allVocabularyProgress
        let mastered = all.filter(\.isMastered).count
        let learning = all.count - mastered
        return AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                SectionHeader(title: "كلماتك")
                HStack(spacing: AppSpacing.sm) {
                    StatChip(systemImage: "brain.head.profile", value: "\(all.count)",
                             caption: "قيد التعلم", tint: AppColor.primary)
                    StatChip(systemImage: "checkmark.seal.fill", value: "\(mastered)",
                             caption: "متقنة", tint: AppColor.success)
                    StatChip(systemImage: "clock.arrow.circlepath", value: "\(learning)",
                             caption: "تحتاج تكرارًا", tint: AppColor.warning)
                }
            }
        }
    }

    @ViewBuilder
    private var savedSection: some View {
        let saved = env.store.savedWords
        SectionHeader(title: "الكلمات المحفوظة (\(saved.count))")
        if saved.isEmpty {
            AppCard {
                VStack(spacing: AppSpacing.sm) {
                    Image(systemName: "bookmark")
                        .font(.system(size: 36, weight: .light))
                        .foregroundStyle(AppColor.primary.opacity(0.7))
                    Text("لم تحفظ أي كلمة بعد")
                        .font(AppFont.heading)
                        .foregroundStyle(AppColor.text)
                    Text("اضغط على أيقونة الحفظ بجانب أي كلمة لتضيفها هنا وتراجعها لاحقًا.")
                        .font(AppFont.caption)
                        .foregroundStyle(AppColor.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    NavigationLink {
                        WordsOfDayView()
                    } label: {
                        Text("تصفّح كلمات اليوم")
                            .font(AppFont.bodyEmphasis)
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
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppSpacing.sm)
            }
        } else {
            ForEach(saved) { word in
                NavigationLink {
                    WordDetailView(word: word)
                } label: {
                    WordCard(
                        word: word,
                        isSaved: true,
                        showsExample: false,
                        onToggleSave: { env.store.toggleSaved(word) }
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
