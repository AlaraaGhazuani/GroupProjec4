import Foundation
import SwiftData

/// إنجاز مفتوح لدى المستخدم.
@Model
final class AchievementRecord {
    @Attribute(.unique) var kindRaw: String
    var unlockedAt: Date

    init(kindRaw: String, unlockedAt: Date = Date()) {
        self.kindRaw = kindRaw
        self.unlockedAt = unlockedAt
    }

    var kind: AchievementKind? { AchievementKind(rawValue: kindRaw) }
}
