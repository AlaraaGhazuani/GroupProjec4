import SwiftUI

/// التبويبات الرئيسية للتطبيق.
struct MainTabView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var selection: Tab = .home

    enum Tab: Hashable {
        case home, learn, chat, review, profile
    }

    var body: some View {
        TabView(selection: $selection) {
            HomeView(selection: $selection)
                .tabItem {
                    Label("الرئيسية", systemImage: "house.fill")
                }
                .tag(Tab.home)

            LearningView()
                .tabItem {
                    Label("التعلم", systemImage: "books.vertical.fill")
                }
                .tag(Tab.learn)

            ConversationHomeView()
                .tabItem {
                    Label("المحادثة", systemImage: "bubble.left.and.bubble.right.fill")
                }
                .tag(Tab.chat)

            ReviewHomeView()
                .tabItem {
                    Label("المراجعة", systemImage: "arrow.triangle.2.circlepath")
                }
                .tag(Tab.review)

            ProfileView()
                .tabItem {
                    Label("حسابي", systemImage: "person.crop.circle.fill")
                }
                .tag(Tab.profile)
        }
        .tint(AppColor.primary)
        .overlay(alignment: .top) {
            OfflineBanner()
        }
        .overlay(alignment: .top) {
            AchievementToast()
        }
    }
}
