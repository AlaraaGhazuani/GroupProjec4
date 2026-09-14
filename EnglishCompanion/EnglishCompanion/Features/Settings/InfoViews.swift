import SwiftUI

/// عن التطبيق.
struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                AppLogoMark(size: 96)
                    .padding(.top, AppSpacing.lg)

                VStack(spacing: AppSpacing.xxs) {
                    Text("رفيق الإنجليزي")
                        .font(AppFont.title)
                        .foregroundStyle(AppColor.text)
                    Text("English Companion")
                        .font(AppFont.callout)
                        .foregroundStyle(AppColor.textSecondary)
                        .environment(\.layoutDirection, .leftToRight)
                    Text("الإصدار \(AppConfiguration.appVersion) (\(AppConfiguration.buildNumber))")
                        .font(AppFont.caption)
                        .foregroundStyle(AppColor.textSecondary)
                }

                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Text("تطبيق شخصي لتعلّم الإنجليزية من A1 إلى C2: دروس قصيرة، مفردات، مراجعة ذكية بالتكرار المتباعد، محادثة مع معلّم ذكي، وتدريب على النطق.")
                            .font(AppFont.callout)
                            .foregroundStyle(AppColor.text)
                            .fixedSize(horizontal: false, vertical: true)

                        Divider().overlay(AppColor.separator)

                        row("swift", "مبني بـ SwiftUI و SwiftData")
                        row("waveform", "التعرّف على الكلام عبر Speech Framework")
                        row("speaker.wave.2", "نطق النصوص عبر AVFoundation")
                        row("lock.shield", "بياناتك محفوظة على جهازك")
                    }
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("عن التطبيق")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ icon: String, _ text: String) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: icon)
                .foregroundStyle(AppColor.primary)
                .frame(width: 24)
            Text(text)
                .font(AppFont.callout)
                .foregroundStyle(AppColor.text)
            Spacer(minLength: 0)
        }
    }
}

/// سياسة الخصوصية داخل التطبيق.
struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                section("أين تُحفظ بياناتك؟",
                        "كل تقدّمك — النقاط، السلسلة، الكلمات، الدروس، والمحادثات — يُحفظ على جهازك فقط باستخدام SwiftData. لا نملك خادمًا يجمع بياناتك.")

                section("الميكروفون",
                        "لا يبدأ التسجيل إلا عند ضغطك على زر الميكروفون. يُحوَّل الصوت إلى نص عبر Speech Framework من Apple، ويُفضَّل التعرّف على الجهاز متى كان متاحًا. لا نحتفظ بملفات صوتية.")

                section("الذكاء الاصطناعي",
                        "عند إضافتك لمفتاح مزوّد، تُرسل نصوص محادثتك إلى ذلك المزوّد فقط لتوليد الرد. راجع سياسة خصوصية المزوّد الذي تختاره. بدون مفتاح، يعمل التطبيق دون إرسال أي شيء إلى الإنترنت.")

                section("مفاتيح الـ API",
                        "يُحفظ مفتاحك في Keychain على جهازك، ولا يظهر في السجلات، ولا يُرسل إلى أي جهة غير المزوّد الذي اخترته.")

                section("الأطفال",
                        "التطبيق لا يجمع بيانات شخصية ولا يعرض إعلانات.")

                section("حذف بياناتك",
                        "يمكنك حذف كل شيء في أي وقت من: الإعدادات ← إعادة تعيين كل التقدّم. وحذف التطبيق يزيل كل البيانات المحلية.")
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("الخصوصية")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: String, _ body: String) -> some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(title)
                    .font(AppFont.heading)
                    .foregroundStyle(AppColor.text)
                Text(body)
                    .font(AppFont.callout)
                    .foregroundStyle(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// شروط الاستخدام.
struct TermsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Text("شروط الاستخدام")
                            .font(AppFont.heading)
                            .foregroundStyle(AppColor.text)
                        Text("""
                        هذا التطبيق أداة تعليمية مساعدة. المحتوى التعليمي والتصحيحات التي يقدّمها \
                        المعلّم الذكي قد تحتوي على أخطاء، ولا تُغني عن مصدر تعليمي معتمد أو معلّم بشري.

                        عند استخدامك لمزوّد ذكاء اصطناعي خارجي، تخضع تلك الاستخدامات لشروط ذلك المزوّد \
                        وتتحمل تكلفتها.

                        استخدامك للتطبيق يعني موافقتك على هذه الشروط.
                        """)
                        .font(AppFont.callout)
                        .foregroundStyle(AppColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("الشروط")
        .navigationBarTitleDisplayMode(.inline)
    }
}
