import Foundation

/// أخطاء التطبيق مع رسائل عربية واضحة للمستخدم.
enum AppError: LocalizedError, Equatable {
    case noInternet
    case timeout
    case apiError(status: Int, message: String)
    case invalidResponse
    case aiNotConfigured
    case microphonePermissionDenied
    case speechPermissionDenied
    case speechUnavailable
    case audioEngineFailure(String)
    case storageFailure(String)
    case contentMissing(String)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .noInternet:
            return "لا يوجد اتصال بالإنترنت."
        case .timeout:
            return "انتهت مهلة الاتصال."
        case .apiError(let status, let message):
            return message.isEmpty
                ? "حدث خطأ من الخادم (رمز \(status))."
                : "حدث خطأ من الخادم (رمز \(status)): \(message)"
        case .invalidResponse:
            return "وصل رد غير مفهوم من الخادم."
        case .aiNotConfigured:
            return "لم يتم إعداد مزوّد الذكاء الاصطناعي بعد."
        case .microphonePermissionDenied:
            return "لم يُسمح للتطبيق باستخدام الميكروفون."
        case .speechPermissionDenied:
            return "لم يُسمح للتطبيق بالتعرّف على الكلام."
        case .speechUnavailable:
            return "التعرّف على الكلام غير متاح على هذا الجهاز الآن."
        case .audioEngineFailure(let detail):
            return "تعذّر تشغيل الصوت. \(detail)"
        case .storageFailure(let detail):
            return "تعذّر حفظ البيانات. \(detail)"
        case .contentMissing(let detail):
            return "تعذّر تحميل المحتوى التعليمي (\(detail))."
        case .unknown(let detail):
            return detail.isEmpty ? "حدث خطأ غير متوقع." : detail
        }
    }

    /// اقتراح عملي يُعرض تحت رسالة الخطأ.
    var recoveryHintAr: String {
        switch self {
        case .noInternet:
            return "تحقق من اتصالك ثم أعد المحاولة. يمكنك متابعة مراجعة الكلمات والدروس المحفوظة بدون إنترنت."
        case .timeout:
            return "قد تكون الشبكة بطيئة. حاول مرة أخرى."
        case .apiError:
            return "تأكد من صحة مفتاح الـ API واسم النموذج في إعدادات الذكاء الاصطناعي."
        case .invalidResponse:
            return "أعد المحاولة، وإن تكرر الأمر جرّب نموذجًا آخر من الإعدادات."
        case .aiNotConfigured:
            return "اذهب إلى حسابي ← إعدادات الذكاء الاصطناعي وأضف مفتاح الـ API الخاص بك."
        case .microphonePermissionDenied, .speechPermissionDenied:
            return "افتح الإعدادات ← رفيق الإنجليزي وفعّل الإذن المطلوب."
        case .speechUnavailable:
            return "تأكد من تحميل اللغة الإنجليزية في إعدادات النظام، أو أعد المحاولة لاحقًا."
        case .audioEngineFailure:
            return "أغلق التطبيقات الأخرى التي تستخدم الصوت ثم أعد المحاولة."
        case .storageFailure:
            return "أعد تشغيل التطبيق. إن استمرت المشكلة تحقق من مساحة التخزين."
        case .contentMissing:
            return "أعد تثبيت التطبيق للحصول على أحدث نسخة من المحتوى."
        case .unknown:
            return "أعد المحاولة."
        }
    }

    /// هل يمكن للمستخدم إعادة المحاولة مباشرة؟
    var isRetryable: Bool {
        switch self {
        case .noInternet, .timeout, .apiError, .invalidResponse, .unknown:
            return true
        default:
            return false
        }
    }

    /// يحوّل أي خطأ إلى `AppError`.
    static func wrap(_ error: Error) -> AppError {
        if let appError = error as? AppError { return appError }
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return .noInternet
            case .timedOut:
                return .timeout
            case .cancelled:
                return .unknown("أُلغيت العملية.")
            default:
                return .unknown(urlError.localizedDescription)
            }
        }
        if error is DecodingError { return .invalidResponse }
        return .unknown(error.localizedDescription)
    }
}
