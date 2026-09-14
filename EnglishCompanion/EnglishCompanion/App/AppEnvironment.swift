import Foundation
import SwiftData
import SwiftUI

/// حاوية الخدمات المشتركة في التطبيق. تُنشأ مرة واحدة عند الإقلاع
/// وتُمرَّر إلى الشاشات عبر `@Environment`.
@MainActor
@Observable
final class AppEnvironment {

    let container: ModelContainer
    let store: ProgressStore
    let curriculum: CurriculumService
    let speechRecognizer: SpeechRecognizerService
    let speechSynthesizer: SpeechSynthesizerService
    let notifications: NotificationService
    let subscriptions: SubscriptionService
    let network: NetworkMonitor

    /// خدمة الذكاء الاصطناعي الحالية — يُعاد بناؤها عند تغيير الإعدادات.
    private(set) var ai: AIService

    init(inMemory: Bool = false) {
        let container = inMemory
            ? PersistenceController.makeInMemoryContainer()
            : PersistenceController.makeContainer()
        self.container = container

        let curriculum = CurriculumService.shared
        self.curriculum = curriculum

        let store = ProgressStore(context: container.mainContext, curriculum: curriculum)
        self.store = store

        self.speechRecognizer = SpeechRecognizerService()
        self.speechSynthesizer = SpeechSynthesizerService()
        self.notifications = NotificationService()
        self.subscriptions = SubscriptionService()
        self.network = NetworkMonitor()
        self.ai = AIService(configuration: store.aiConfiguration)

        Haptics.isEnabled = store.settings.hapticsEnabled
        store.refreshStreakOnLaunch()
    }

    /// يعيد بناء خدمة الذكاء الاصطناعي بعد تغيير الإعدادات أو المفتاح.
    func rebuildAIService() {
        ai = AIService(configuration: store.aiConfiguration)
    }

    /// المظهر المفضل حسب إعدادات المستخدم.
    var preferredColorScheme: ColorScheme? {
        switch store.settings.theme {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    /// حالة المستخدم عند الإقلاع.
    enum LaunchDestination: Equatable {
        case onboarding
        case placement
        case main
    }

    var launchDestination: LaunchDestination {
        if !store.profile.hasCompletedOnboarding { return .onboarding }
        if !store.profile.hasCompletedPlacement { return .placement }
        return .main
    }

    /// يُستدعى عند ظهور التطبيق لتحديث الحالات التي قد تتغير خارجه.
    func refreshOnAppear() async {
        store.refreshStreakOnLaunch()
        await notifications.refreshAuthorizationStatus()
        await subscriptions.loadProducts()
    }
}
