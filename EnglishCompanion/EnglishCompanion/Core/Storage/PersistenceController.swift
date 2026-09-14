import Foundation
import SwiftData

/// إعداد حاوية SwiftData المستخدمة في التطبيق.
enum PersistenceController {

    /// كل النماذج المخزَّنة. أي نموذج جديد يجب أن يُضاف هنا.
    static let schema = Schema([
        UserProfile.self,
        UserSettingsModel.self,
        VocabularyProgress.self,
        LessonProgress.self,
        QuizResultRecord.self,
        DailyProgress.self,
        AchievementRecord.self,
        ConversationRecord.self,
        ConversationMessageRecord.self
    ])

    /// الحاوية الدائمة على القرص.
    /// إن تعذّر فتح المخزن (غالبًا بسبب تغيّر المخطط أثناء التطوير) نعمل
    /// في الذاكرة بدل أن ينهار التطبيق عند الإقلاع.
    static func makeContainer() -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        if let container = try? ModelContainer(for: schema, configurations: [configuration]) {
            return container
        }
        let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        if let container = try? ModelContainer(for: schema, configurations: [fallback]) {
            return container
        }
        fatalError("تعذّر إنشاء مخزن البيانات.")
    }

    /// حاوية في الذاكرة تُستخدم في المعاينات والاختبارات.
    static func makeInMemoryContainer() -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        // swiftlint:disable:next force_try
        return try! ModelContainer(for: schema, configurations: [configuration])
    }
}
