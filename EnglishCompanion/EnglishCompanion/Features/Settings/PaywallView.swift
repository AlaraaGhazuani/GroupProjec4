import StoreKit
import SwiftUI

/// شاشة النسخة المميزة.
/// لا تعرض أي شراء وهمي: إن لم توجد منتجات حقيقية في App Store Connect،
/// تُعرض رسالة تطوير واضحة ولا يُمنح أي وصول مدفوع.
struct PaywallView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var purchaseError: AppError?

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                header

                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        SectionHeader(title: "ما الذي تشمله؟")
                        ForEach(SubscriptionService.premiumFeatures, id: \.self) { feature in
                            HStack(alignment: .top, spacing: AppSpacing.xs) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(AppColor.success)
                                Text(feature)
                                    .font(AppFont.callout)
                                    .foregroundStyle(AppColor.text)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                            }
                        }
                    }
                }

                switch env.subscriptions.mode {
                case .live:
                    productsSection
                case .developmentNoProducts:
                    developmentNotice
                }

                if let purchaseError {
                    ErrorStateView(error: purchaseError, onDismiss: { self.purchaseError = nil })
                }

                Text("النسخة الأولى من التطبيق تعمل بالكامل بدون اشتراك: كل الدروس والمفردات والمراجعة والمحادثة متاحة لك الآن.")
                    .font(AppFont.caption)
                    .foregroundStyle(AppColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, AppSpacing.sm)
            }
            .padding(.horizontal, AppSpacing.screen)
            .padding(.bottom, AppSpacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle("النسخة المميزة")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await env.subscriptions.loadProducts()
        }
    }

    private var header: some View {
        VStack(spacing: AppSpacing.xs) {
            Image(systemName: env.subscriptions.isPremium ? "checkmark.seal.fill" : "sparkles")
                .font(.system(size: 46))
                .foregroundStyle(AppColor.primary)
            Text(env.subscriptions.isPremium ? "أنت مشترك" : "رفيق الإنجليزي — مميز")
                .font(AppFont.title)
                .foregroundStyle(AppColor.text)
        }
        .padding(.top, AppSpacing.md)
    }

    @ViewBuilder
    private var productsSection: some View {
        VStack(spacing: AppSpacing.sm) {
            ForEach(env.subscriptions.products, id: \.id) { product in
                Button {
                    Task { await purchase(product) }
                } label: {
                    AppCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(product.displayName)
                                    .font(AppFont.bodyEmphasis)
                                    .foregroundStyle(AppColor.text)
                                Text(product.description)
                                    .font(AppFont.caption)
                                    .foregroundStyle(AppColor.textSecondary)
                            }
                            Spacer()
                            Text(product.displayPrice)
                                .font(AppFont.heading)
                                .foregroundStyle(AppColor.primary)
                        }
                    }
                }
                .buttonStyle(.plain)
                .disabled(env.subscriptions.isLoading)
            }

            SecondaryButton(title: "استعادة المشتريات", systemImage: "arrow.clockwise") {
                Task { await env.subscriptions.restorePurchases() }
            }
        }
    }

    private var developmentNotice: some View {
        AppCard(background: AppColor.warning.opacity(0.12)) {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Label("وضع التطوير", systemImage: "hammer.fill")
                    .font(AppFont.bodyEmphasis)
                    .foregroundStyle(AppColor.warning)
                Text("""
                لم يُعثر على منتجات اشتراك في App Store Connect بهذه المعرّفات:
                \(SubscriptionService.ProductID.all.joined(separator: "\n"))

                أنشئ المنتجات في App Store Connect بنفس المعرّفات (أو غيّرها في SubscriptionService)، \
                ثم أعد تشغيل التطبيق. لا يوجد أي شراء وهمي هنا.
                """)
                .font(AppFont.caption)
                .foregroundStyle(AppColor.text)
                .fixedSize(horizontal: false, vertical: true)
                .environment(\.layoutDirection, .leftToRight)
                .multilineTextAlignment(.leading)
            }
        }
    }

    private func purchase(_ product: Product) async {
        do {
            try await env.subscriptions.purchase(product)
        } catch {
            purchaseError = AppError.wrap(error)
        }
    }
}
