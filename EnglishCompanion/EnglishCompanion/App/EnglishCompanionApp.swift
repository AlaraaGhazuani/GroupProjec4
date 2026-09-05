import SwiftUI

@main
struct EnglishCompanionApp: App {

    @State private var appEnvironment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appEnvironment)
                .modelContainer(appEnvironment.container)
                // واجهة التطبيق عربية بالكامل: نفرض اتجاه اليمين إلى اليسار
                // بغض النظر عن لغة الجهاز، والمحتوى الإنجليزي يُعرض LTR داخليًا.
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "ar"))
                .preferredColorScheme(appEnvironment.preferredColorScheme)
                .tint(AppColor.primary)
        }
    }
}
