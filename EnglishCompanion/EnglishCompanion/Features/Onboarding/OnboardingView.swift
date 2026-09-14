import SwiftUI

/// أربع شاشات تعريفية ثم إدخال الاسم والانتقال إلى اختبار تحديد المستوى.
struct OnboardingView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var page = 0
    @State private var name = ""
    @FocusState private var nameFocused: Bool

    private struct Page: Identifiable {
        let id: Int
        let systemImage: String
        let title: String
        let message: String
    }

    private let pages: [Page] = [
        Page(id: 0, systemImage: "flag.checkered",
             title: "ابدأ رحلتك في الإنجليزية",
             message: "تعلم من A1 إلى C2 بخطة مصممة حسب مستواك."),
        Page(id: 1, systemImage: "bubble.left.and.bubble.right.fill",
             title: "تحدث مع رفيقك",
             message: "تدرب على المحادثة الإنجليزية مع ذكاء اصطناعي يتكيف مع مستواك."),
        Page(id: 2, systemImage: "waveform",
             title: "حسّن نطقك",
             message: "تحدث بصوتك واحصل على ملاحظات تساعدك على تحسين النطق."),
        Page(id: 3, systemImage: "calendar.badge.clock",
             title: "تعلّم كل يوم",
             message: "دروس قصيرة ومراجعة ذكية تساعدك على الاستمرار.")
    ]

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $page) {
                    ForEach(pages) { item in
                        pageView(item)
                            .tag(item.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                pageIndicator
                    .padding(.bottom, AppSpacing.md)

                if page == pages.count - 1 {
                    nameField
                        .padding(.horizontal, AppSpacing.screen)
                        .padding(.bottom, AppSpacing.sm)
                        .transition(.opacity)
                }

                bottomControls
                    .padding(.horizontal, AppSpacing.screen)
                    .padding(.bottom, AppSpacing.lg)
            }
        }
        .onTapGesture { nameFocused = false }
    }

    private func pageView(_ item: Page) -> some View {
        VStack(spacing: AppSpacing.lg) {
            Spacer(minLength: AppSpacing.lg)

            ZStack {
                Circle()
                    .fill(AppColor.primary.opacity(0.12))
                    .frame(width: 176, height: 176)
                Image(systemName: item.systemImage)
                    .font(.system(size: 68, weight: .light))
                    .foregroundStyle(AppColor.primary)
            }
            .accessibilityHidden(true)

            VStack(spacing: AppSpacing.sm) {
                Text(item.title)
                    .font(AppFont.title)
                    .foregroundStyle(AppColor.text)
                    .multilineTextAlignment(.center)

                Text(item.message)
                    .font(AppFont.body)
                    .foregroundStyle(AppColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, AppSpacing.lg)

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var pageIndicator: some View {
        HStack(spacing: 8) {
            ForEach(pages) { item in
                Capsule()
                    .fill(item.id == page ? AppColor.primary : AppColor.border)
                    .frame(width: item.id == page ? 22 : 8, height: 8)
                    .animation(.spring(response: 0.3, dampingFraction: 0.8), value: page)
            }
        }
        .accessibilityHidden(true)
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("ما اسمك؟ (اختياري)")
                .font(AppFont.captionEmphasis)
                .foregroundStyle(AppColor.textSecondary)

            TextField("اكتب اسمك", text: $name)
                .font(AppFont.body)
                .padding(AppSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                        .fill(AppColor.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                        .strokeBorder(AppColor.border, lineWidth: 1)
                )
                .focused($nameFocused)
                .submitLabel(.done)
                .onSubmit { nameFocused = false }
        }
    }

    private var bottomControls: some View {
        VStack(spacing: AppSpacing.xs) {
            if page == pages.count - 1 {
                PrimaryButton(title: "ابدأ الآن", systemImage: "arrow.left") {
                    env.store.completeOnboarding(name: name)
                }
            } else {
                PrimaryButton(title: "التالي", systemImage: "arrow.left") {
                    withAnimation { page += 1 }
                }
                Button("تخطٍ") {
                    withAnimation { page = pages.count - 1 }
                }
                .font(AppFont.caption)
                .foregroundStyle(AppColor.textSecondary)
            }
        }
    }
}
