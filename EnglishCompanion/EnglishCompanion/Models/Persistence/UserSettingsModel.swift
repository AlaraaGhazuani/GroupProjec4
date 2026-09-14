import Foundation
import SwiftData

/// إعدادات التطبيق. سجل واحد فقط.
@Model
final class UserSettingsModel {
    @Attribute(.unique) var id: UUID
    var theme: ThemePreference
    var notificationsEnabled: Bool
    var reminderHour: Int
    var reminderMinute: Int
    /// هدف التعلّم اليومي بالدقائق.
    var dailyGoalMinutes: Int
    var soundEffectsEnabled: Bool
    var autoPlayPronunciation: Bool
    var hapticsEnabled: Bool

    // إعدادات الذكاء الاصطناعي — المفتاح نفسه لا يُخزَّن هنا أبدًا، بل في Keychain.
    var aiProvider: AIProviderKind
    var aiBaseURL: String
    var aiModel: String
    /// هل حفظ المستخدم مفتاحًا في Keychain؟ (للعرض فقط)
    var hasStoredAPIKey: Bool

    init(
        id: UUID = UUID(),
        theme: ThemePreference = .system,
        notificationsEnabled: Bool = false,
        reminderHour: Int = 20,
        reminderMinute: Int = 0,
        dailyGoalMinutes: Int = 15,
        soundEffectsEnabled: Bool = true,
        autoPlayPronunciation: Bool = true,
        hapticsEnabled: Bool = true,
        aiProvider: AIProviderKind = .demo,
        aiBaseURL: String = "",
        aiModel: String = "",
        hasStoredAPIKey: Bool = false
    ) {
        self.id = id
        self.theme = theme
        self.notificationsEnabled = notificationsEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.dailyGoalMinutes = dailyGoalMinutes
        self.soundEffectsEnabled = soundEffectsEnabled
        self.autoPlayPronunciation = autoPlayPronunciation
        self.hapticsEnabled = hapticsEnabled
        self.aiProvider = aiProvider
        self.aiBaseURL = aiBaseURL
        self.aiModel = aiModel
        self.hasStoredAPIKey = hasStoredAPIKey
    }
}
