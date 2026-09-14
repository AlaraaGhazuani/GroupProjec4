import Foundation

/// أدوات نصية تُستخدم في تصحيح الإجابات ومقارنة النطق.
enum TextTools {

    /// يوحّد النص للمقارنة: حروف صغيرة، بلا علامات ترقيم، بمسافة واحدة.
    static func normalized(_ text: String) -> String {
        let lowered = text.lowercased()
        let stripped = lowered.unicodeScalars.map { scalar -> Character in
            if CharacterSet.alphanumerics.contains(scalar) { return Character(scalar) }
            if scalar == "'" || scalar == "\u{2019}" { return "'" }
            return " "
        }
        return String(stripped)
            .split(separator: " ", omittingEmptySubsequences: true)
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// يقسّم النص إلى كلمات بعد التوحيد.
    static func words(_ text: String) -> [String] {
        normalized(text).split(separator: " ").map(String.init)
    }

    /// مسافة ليفنشتاين بين نصين.
    static func levenshtein(_ lhs: String, _ rhs: String) -> Int {
        let a = Array(lhs)
        let b = Array(rhs)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }

        var previous = Array(0...b.count)
        var current = [Int](repeating: 0, count: b.count + 1)

        for i in 1...a.count {
            current[0] = i
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                current[j] = min(
                    previous[j] + 1,
                    current[j - 1] + 1,
                    previous[j - 1] + cost
                )
            }
            previous = current
        }
        return previous[b.count]
    }

    /// تشابه من 0 إلى 1 بين نصين بعد التوحيد.
    static func similarity(_ lhs: String, _ rhs: String) -> Double {
        let a = normalized(lhs)
        let b = normalized(rhs)
        if a.isEmpty && b.isEmpty { return 1 }
        let distance = levenshtein(a, b)
        let longest = max(a.count, b.count)
        guard longest > 0 else { return 1 }
        return max(0, 1 - Double(distance) / Double(longest))
    }

    /// هل تطابق إجابة المستخدم إحدى الإجابات المقبولة؟
    /// يسمح بفارق حرف واحد في الكلمات الطويلة (أخطاء إملائية بسيطة).
    static func matches(answer: String, accepted: [String], allowTypos: Bool = true) -> Bool {
        let normalizedAnswer = normalized(answer)
        guard !normalizedAnswer.isEmpty else { return false }
        for candidate in accepted {
            let normalizedCandidate = normalized(candidate)
            if normalizedAnswer == normalizedCandidate { return true }
            if allowTypos, normalizedCandidate.count >= 5,
               levenshtein(normalizedAnswer, normalizedCandidate) <= 1 {
                return true
            }
        }
        return false
    }

    /// الكلمات الموجودة في `spoken` والمفقودة مقارنة بـ `target`.
    static func missingWords(target: String, spoken: String) -> [String] {
        let targetWords = words(target)
        var spokenWords = words(spoken)
        var missing: [String] = []
        for word in targetWords {
            if let index = spokenWords.firstIndex(of: word) {
                spokenWords.remove(at: index)
            } else {
                missing.append(word)
            }
        }
        return missing
    }

    /// يضيف نقطة في نهاية الجملة إن لم توجد علامة ترقيم.
    static func sentenceCased(_ text: String) -> String {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return value }
        value.replaceSubrange(value.startIndex...value.startIndex,
                              with: value[value.startIndex].uppercased())
        if let last = value.last, !".!?".contains(last) {
            value.append(".")
        }
        return value
    }
}
