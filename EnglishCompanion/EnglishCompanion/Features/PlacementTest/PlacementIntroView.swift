import SwiftUI

/// مقدمة اختبار تحديد المستوى ثم الاختبار ثم النتيجة.
struct PlacementIntroView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var isTesting = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    VStack(spacing: AppSpacing.sm) {
                        ZStack {
                            Circle()
                                .fill(AppColor.primary.opacity(0.12))
                                .frame(width: 140, height: 140)
                            Image(systemName: "chart.bar.doc.horizontal")
                                .font(.system(size: 56, weight: .light))
                                .foregroundStyle(AppColor.primary)
                        }
                        .accessibilityHidden(true)

                        Text("ما مستواك في الإنجليزية؟")
                            .font(AppFont.title)
                            .foregroundStyle(AppColor.text)
                            .multilineTextAlignment(.center)

                        Text("اختبار قصير يحدد مستواك بدقة، ويتكيّف مع إجاباتك: كلما أجبت صحيحًا صعّبنا، وكلما أخطأت سهّلنا.")
                            .font(AppFont.body)
                            .foregroundStyle(AppColor.textSecondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, AppSpacing.lg)

                    AppCard {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            infoRow("textformat.abc", "المفردات", "معرفة الكلمات ومعانيها")
                            Divider().overlay(AppColor.separator)
                            infoRow("text.book.closed", "القواعد", "الأزمنة وبناء الجملة")
                            Divider().overlay(AppColor.separator)
                            infoRow("book", "القراءة", "فهم النصوص القصيرة")
                            Divider().overlay(AppColor.separator)
                            infoRow("ear", "الاستماع", "فهم الجمل المنطوقة")
                            Divider().overlay(AppColor.separator)
                            infoRow("square.and.pencil", "تركيب الجمل", "ترتيب الكلمات ترتيبًا صحيحًا")
                        }
                    }

                    AppCard(background: AppColor.primary.opacity(0.08)) {
                        HStack(spacing: AppSpacing.sm) {
                            Image(systemName: "clock")
                                .foregroundStyle(AppColor.primary)
                            Text("حوالي ٢٥ سؤالًا — من ٥ إلى ٨ دقائق. لا توجد إجابات خاطئة تضرّك، الهدف أن نعرف من أين نبدأ.")
                                .font(AppFont.caption)
                                .foregroundStyle(AppColor.text)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    PrimaryButton(title: "ابدأ الاختبار", systemImage: "play.fill") {
                        isTesting = true
                    }
                }
                .padding(.horizontal, AppSpacing.screen)
                .padding(.bottom, AppSpacing.xl)
            }
            .background(AppColor.background.ignoresSafeArea())
            .navigationDestination(isPresented: $isTesting) {
                PlacementTestView()
            }
        }
    }

    private func infoRow(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(AppColor.primary)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppFont.bodyEmphasis)
                    .foregroundStyle(AppColor.text)
                Text(subtitle)
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
            }
            Spacer()
        }
    }
}
