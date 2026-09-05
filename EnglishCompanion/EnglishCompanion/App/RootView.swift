import SwiftUI

/// نقطة الدخول: شاشة البداية ثم التعريف ثم اختبار المستوى ثم التطبيق.
struct RootView: View {

    @Environment(AppEnvironment.self) private var env
    @State private var showSplash = true

    var body: some View {
        ZStack {
            content
                .opacity(showSplash ? 0 : 1)

            if showSplash {
                SplashView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: AppDuration.slow), value: showSplash)
        .task {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            showSplash = false
            await env.refreshOnAppear()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch env.launchDestination {
        case .onboarding:
            OnboardingView()
        case .placement:
            PlacementIntroView()
        case .main:
            MainTabView()
        }
    }
}
