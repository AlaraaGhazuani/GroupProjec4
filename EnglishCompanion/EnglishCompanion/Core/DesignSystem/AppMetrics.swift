import SwiftUI

// MARK: - Design Tokens: المسافات والأنصاف والظلال

enum AppSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 44

    /// الهامش الأفقي القياسي للشاشات.
    static let screen: CGFloat = 20
}

enum AppRadius {
    static let sm: CGFloat = 10
    static let md: CGFloat = 16
    static let lg: CGFloat = 22
    static let xl: CGFloat = 28
    static let pill: CGFloat = 999
}

enum AppShadow {
    static let cardRadius: CGFloat = 18
    static let cardY: CGFloat = 6
    static let cardOpacity: Double = 0.10
}

enum AppDuration {
    static let quick: Double = 0.18
    static let standard: Double = 0.28
    static let slow: Double = 0.45
}
