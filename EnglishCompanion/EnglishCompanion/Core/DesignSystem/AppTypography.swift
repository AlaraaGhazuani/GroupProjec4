import SwiftUI

// MARK: - Design Tokens: الخطوط
//
// كل الأحجام تعتمد على أنماط النص الديناميكية (Dynamic Type) لتدعم
// إعدادات إمكانية الوصول وحجم الخط الكبير تلقائيًا.

enum AppFont {
    static let display = Font.system(.largeTitle, design: .rounded, weight: .bold)
    static let title = Font.system(.title2, design: .rounded, weight: .bold)
    static let heading = Font.system(.headline, design: .rounded, weight: .semibold)
    static let body = Font.system(.body, design: .rounded, weight: .regular)
    static let bodyEmphasis = Font.system(.body, design: .rounded, weight: .semibold)
    static let callout = Font.system(.callout, design: .rounded, weight: .regular)
    static let caption = Font.system(.caption, design: .rounded, weight: .regular)
    static let captionEmphasis = Font.system(.caption, design: .rounded, weight: .semibold)

    /// خط للمحتوى الإنجليزي — تصميم مستدير أيضًا لكن بوزن مختلف لتمييزه.
    static let english = Font.system(.title3, design: .rounded, weight: .semibold)
    static let englishBody = Font.system(.body, design: .default, weight: .regular)
    static let mono = Font.system(.footnote, design: .monospaced, weight: .regular)
}

extension View {
    /// يضبط النص الإنجليزي ليُعرض دائمًا من اليسار إلى اليمين حتى داخل واجهة عربية.
    func englishText() -> some View {
        self
            .environment(\.layoutDirection, .leftToRight)
            .multilineTextAlignment(.leading)
    }
}
