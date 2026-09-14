import SwiftUI
import UIKit

// MARK: - Design Tokens: الألوان
//
// كل ألوان التطبيق تُعرّف هنا فقط. لا تكتب قيمة لون Hex في أي ملف آخر.

extension UIColor {
    /// ينشئ لونًا من قيمة hex بصيغة 0xRRGGBB في فضاء sRGB.
    convenience init(ec hex: UInt32, alpha: CGFloat = 1) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}

extension Color {
    /// لون ثابت من hex.
    init(ec hex: UInt32, opacity: Double = 1) {
        self.init(uiColor: UIColor(ec: hex, alpha: CGFloat(opacity)))
    }

    /// لون يتغير تلقائيًا بين الوضع الفاتح والداكن.
    static func ec(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(ec: dark)
                : UIColor(ec: light)
        })
    }
}

enum AppColor {

    // MARK: العلامة
    static let primary = Color(ec: 0x5B5FEF)
    static let secondary = Color(ec: 0x7C82FF)

    /// تدرّج العلامة المستخدم في البطاقات البارزة والأزرار الرئيسية.
    static let brandGradient = LinearGradient(
        colors: [Color(ec: 0x5B5FEF), Color(ec: 0x7C82FF)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: الخلفيات
    static let background = Color.ec(light: 0xF7F7FA, dark: 0x111216)
    /// خلفية البطاقات فوق الخلفية الأساسية.
    static let surface = Color.ec(light: 0xFFFFFF, dark: 0x1A1C22)
    /// خلفية ثانوية (حقول الإدخال، الشرائح).
    static let surfaceMuted = Color.ec(light: 0xEFEFF4, dark: 0x23262E)

    // MARK: النصوص
    static let text = Color.ec(light: 0x17181C, dark: 0xF2F3F7)
    static let textSecondary = Color.ec(light: 0x777A85, dark: 0x9A9DA0)
    static let textOnPrimary = Color.white

    // MARK: الحالات
    static let success = Color(ec: 0x36B37E)
    static let warning = Color(ec: 0xFFB020)
    static let error = Color(ec: 0xE5484D)
    static let info = Color(ec: 0x4C8DFF)

    // MARK: الحدود والفواصل
    static let border = Color.ec(light: 0xE3E4EA, dark: 0x2C2F38)
    static let separator = Color.ec(light: 0xEAEBF0, dark: 0x262932)

    /// ظل ناعم موحّد للبطاقات.
    static let shadow = Color.ec(light: 0x9294A5, dark: 0x000000)

    // MARK: ألوان المهارات
    static func skill(_ skill: LanguageSkill) -> Color {
        switch skill {
        case .vocabulary: return Color(ec: 0x5B5FEF)
        case .grammar:    return Color(ec: 0x7C5CFF)
        case .listening:  return Color(ec: 0x2BB3C0)
        case .reading:    return Color(ec: 0xF2953C)
        case .speaking:   return Color(ec: 0xE5484D)
        case .writing:    return Color(ec: 0x36B37E)
        }
    }
}
