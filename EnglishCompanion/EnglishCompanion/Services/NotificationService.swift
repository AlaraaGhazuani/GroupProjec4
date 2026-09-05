import Foundation
import UserNotifications

/// تذكير يومي بموعد الدرس.
/// لا نطلب الإذن إلا بعد أن يشرح التطبيق الفائدة ويوافق المستخدم صراحةً.
@MainActor
@Observable
final class NotificationService {

    private let center = UNUserNotificationCenter.current()
    private let reminderIdentifier = "ec.daily.reminder"

    private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    private(set) var lastError: AppError?

    func refreshAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorized || authorizationStatus == .provisional
    }

    /// يطلب الإذن ويعيد ما إذا مُنح.
    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            return granted
        } catch {
            lastError = .unknown(error.localizedDescription)
            await refreshAuthorizationStatus()
            return false
        }
    }

    /// يجدول تذكيرًا يوميًا متكررًا في الوقت المحدد.
    func scheduleDailyReminder(hour: Int, minute: Int, streak: Int = 0) async {
        await cancelDailyReminder()
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "حان وقت درس الإنجليزية 🇬🇧"
        content.body = streak > 1
            ? "لا تكسر سلسلتك! لديك \(streak) أيام متتالية. خمس دقائق تكفي اليوم."
            : "خمس دقائق فقط اليوم تكفي لتبقى على المسار."
        content.sound = .default

        var components = DateComponents()
        components.hour = min(max(hour, 0), 23)
        components.minute = min(max(minute, 0), 59)

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(
            identifier: reminderIdentifier,
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
            lastError = nil
        } catch {
            lastError = .unknown(error.localizedDescription)
        }
    }

    func cancelDailyReminder() async {
        center.removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])
    }

    func cancelAll() async {
        center.removeAllPendingNotificationRequests()
    }

    func clearError() { lastError = nil }
}
