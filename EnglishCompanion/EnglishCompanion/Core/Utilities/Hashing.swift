import Foundation

/// تجزئة ثابتة لا تتغير بين تشغيل وآخر (على عكس `hashValue` في Swift).
/// تُستخدم لخلط الخيارات واختيار القوالب بشكل قابل لإعادة الإنتاج والاختبار.
enum Hashing {
    static func fnv1a(_ text: String) -> UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return hash
    }
}
