import Foundation

/// إعدادات التطبيق القادمة من حزمة التطبيق ومتغيرات البيئة.
///
/// ترتيب أولوية مفتاح الـ API:
///   1) Keychain (ما يُدخله المستخدم داخل التطبيق) — الطريقة الموصى بها.
///   2) متغير البيئة `EC_AI_API_KEY` (أثناء التطوير من Xcode Scheme).
///   3) قيمة `ECAIAPIKey` في Info.plist القادمة من Config/Secrets.xcconfig (تطوير فقط).
///
/// لا يوجد أي مفتاح مكتوب داخل الكود المصدري.
enum AppConfiguration {

    enum Environment: String {
        case development
        case production
    }

    static var environment: Environment {
        let raw = infoValue("ECBuildEnvironment") ?? ""
        return Environment(rawValue: raw) ?? .production
    }

    static var appVersion: String {
        infoValue("CFBundleShortVersionString") ?? "1.0.0"
    }

    static var buildNumber: String {
        infoValue("CFBundleVersion") ?? "1"
    }

    static var bundleIdentifier: String {
        Bundle.main.bundleIdentifier ?? "com.yourcompany.englishcompanion"
    }

    static var displayName: String {
        infoValue("CFBundleDisplayName") ?? "رفيق الإنجليزي"
    }

    // MARK: إعدادات الذكاء الاصطناعي الافتراضية (من بيئة التطوير)

    static var defaultProviderKind: AIProviderKind? {
        guard let raw = infoValue("ECAIProvider"), !raw.isEmpty else { return nil }
        return AIProviderKind(rawValue: raw)
    }

    static var defaultBaseURL: String? {
        nonEmpty(infoValue("ECAIBaseURL"))
    }

    static var defaultModel: String? {
        nonEmpty(infoValue("ECAIModel"))
    }

    /// مفتاح تطوير من البيئة أو من Secrets.xcconfig — يُستخدم فقط إن لم يوجد مفتاح في Keychain.
    static var developmentAPIKey: String? {
        if let fromEnvironment = nonEmpty(ProcessInfo.processInfo.environment["EC_AI_API_KEY"]) {
            return fromEnvironment
        }
        return nonEmpty(infoValue("ECAIAPIKey"))
    }

    // MARK: أدوات

    private static func infoValue(_ key: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: key) as? String
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
