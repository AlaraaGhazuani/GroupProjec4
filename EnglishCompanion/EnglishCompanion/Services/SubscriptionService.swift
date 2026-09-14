import Foundation
import StoreKit

/// إدارة الاشتراك عبر StoreKit 2.
///
/// النسخة الأولى من التطبيق تعمل بالكامل بدون اشتراك. هذه الطبقة جاهزة
/// لتفعيل «النسخة المميزة» متى أضفت المنتجات في App Store Connect.
///
/// ⚠️ لا يوجد أي شراء وهمي هنا: إن لم تُعثر على منتجات حقيقية يبقى التطبيق
/// في وضع التطوير `developmentNoProducts` وتُعرض للمستخدم رسالة واضحة،
/// ولا يُمنح أي وصول مدفوع.
@MainActor
@Observable
final class SubscriptionService {

    /// معرّفات المنتجات — يجب أن تطابق ما تنشئه في App Store Connect.
    enum ProductID {
        static let monthly = "com.yourcompany.englishcompanion.premium.monthly"
        static let yearly = "com.yourcompany.englishcompanion.premium.yearly"
        static let all: [String] = [monthly, yearly]
    }

    enum Mode: Equatable {
        /// لم تُضبط منتجات في App Store Connect بعد — كل الميزات الأساسية تعمل.
        case developmentNoProducts
        /// منتجات حقيقية متاحة.
        case live
    }

    private(set) var mode: Mode = .developmentNoProducts
    private(set) var products: [Product] = []
    private(set) var isPremium = false
    private(set) var isLoading = false
    private(set) var lastError: AppError?

    /// nonisolated ليكون الوصول إليها من deinit آمنًا.
    nonisolated(unsafe) private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await self.refreshEntitlements()
                }
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    /// الميزات المميزة المعروضة للمستخدم.
    static let premiumFeatures: [String] = [
        "محادثات غير محدودة مع المعلّم الذكي",
        "تحليل نطق متقدم مع ملاحظات مفصّلة",
        "دروس غير محدودة في كل المستويات",
        "إحصائيات متقدمة عن تقدّمك",
        "محتوى المستوى C2 كاملًا"
    ]

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await Product.products(for: ProductID.all)
            products = loaded.sorted { $0.price < $1.price }
            mode = loaded.isEmpty ? .developmentNoProducts : .live
            lastError = nil
        } catch {
            products = []
            mode = .developmentNoProducts
            lastError = AppError.wrap(error)
        }
        await refreshEntitlements()
    }

    /// يتحقق من الاشتراكات النشطة فعليًا لدى Apple.
    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if ProductID.all.contains(transaction.productID),
               transaction.revocationDate == nil,
               (transaction.expirationDate ?? .distantFuture) > Date() {
                active = true
            }
        }
        isPremium = active
    }

    /// شراء حقيقي عبر StoreKit. يرمي خطأً واضحًا إن لم تكن المنتجات مضبوطة.
    func purchase(_ product: Product) async throws {
        isLoading = true
        defer { isLoading = false }

        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            guard case .verified(let transaction) = verification else {
                throw AppError.invalidResponse
            }
            await transaction.finish()
            await refreshEntitlements()
        case .userCancelled:
            break
        case .pending:
            lastError = .unknown("الطلب في انتظار الموافقة.")
        @unknown default:
            throw AppError.invalidResponse
        }
    }

    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
        } catch {
            lastError = AppError.wrap(error)
        }
    }

    func clearError() { lastError = nil }
}
