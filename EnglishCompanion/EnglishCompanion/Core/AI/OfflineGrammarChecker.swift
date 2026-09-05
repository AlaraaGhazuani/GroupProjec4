import Foundation

/// مدقّق قواعد بسيط يعمل بالكامل دون إنترنت.
///
/// هذا ليس بديلًا عن نموذج ذكاء اصطناعي حقيقي — إنه مجموعة قواعد محدودة
/// تغطي الأخطاء الشائعة جدًا لدى المتعلمين العرب في المستويين A1 و A2،
/// ويُستخدم في «الوضع التجريبي» وعندما يتعذّر الوصول إلى المزوّد.
enum OfflineGrammarChecker {

    private static let pastTimeMarkers = [
        "yesterday", "last night", "last week", "last year", "ago", "last month"
    ]

    private static let irregularPast: [String: String] = [
        "go": "went", "goed": "went", "eat": "ate", "eated": "ate", "see": "saw",
        "seed": "saw", "buy": "bought", "buyed": "bought", "come": "came",
        "take": "took", "make": "made", "write": "wrote", "drink": "drank",
        "give": "gave", "get": "got", "know": "knew", "run": "ran",
        "speak": "spoke", "read": "read", "meet": "met", "teach": "taught",
        "think": "thought", "say": "said", "do": "did", "have": "had",
        "sleep": "slept", "leave": "left", "find": "found", "feel": "felt"
    ]

    private static let thirdPersonSubjects: Set<String> = ["he", "she", "it"]

    private static let commonBaseVerbs: Set<String> = [
        "go", "eat", "play", "work", "study", "like", "love", "want", "need",
        "live", "read", "write", "watch", "speak", "learn", "know", "think",
        "come", "make", "take", "drink", "run", "walk", "help", "buy", "teach"
    ]

    /// يفحص جملة ويعيد قائمة تصحيحات (قد تكون فارغة).
    static func check(_ sentence: String) -> [AICorrection] {
        let trimmed = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        var corrections: [AICorrection] = []
        var working = trimmed
        let lowered = TextTools.normalized(trimmed)
        let tokens = lowered.split(separator: " ").map(String.init)
        guard !tokens.isEmpty else { return [] }

        let hasPastMarker = pastTimeMarkers.contains { lowered.contains($0) }

        // 1) "I am go" / "he is play" — فعل مساعد + فعل أساسي بدون ing
        for (index, token) in tokens.enumerated() where ["am", "is", "are"].contains(token) {
            guard index + 1 < tokens.count else { continue }
            let nextWord = tokens[index + 1]
            guard commonBaseVerbs.contains(nextWord) else { continue }

            if hasPastMarker {
                let past = irregularPast[nextWord] ?? regularPast(nextWord)
                let wrong = "\(token) \(nextWord)"
                let right = past
                working = replace(wrong, with: right, in: working)
                corrections.append(AICorrection(
                    original: trimmed,
                    corrected: TextTools.sentenceCased(working),
                    explanationAr: "الجملة تتحدث عن الماضي، لذلك نستخدم صيغة الماضي «\(past)» بدل «\(wrong)».",
                    kind: "grammar"
                ))
            } else {
                let wrong = "\(token) \(nextWord)"
                let right = "\(token) \(nextWord)ing"
                working = replace(wrong, with: right, in: working)
                corrections.append(AICorrection(
                    original: trimmed,
                    corrected: TextTools.sentenceCased(working),
                    explanationAr: "بعد الفعل المساعد (am / is / are) يأتي الفعل بصيغة ing، أو نحذف الفعل المساعد في المضارع البسيط.",
                    kind: "grammar"
                ))
            }
        }

        // 2) he/she/it + فعل بدون s في المضارع البسيط
        if corrections.isEmpty && !hasPastMarker {
            for (index, token) in tokens.enumerated() where thirdPersonSubjects.contains(token) {
                guard index + 1 < tokens.count else { continue }
                let verb = tokens[index + 1]
                guard commonBaseVerbs.contains(verb) else { continue }
                let corrected = replace("\(token) \(verb)", with: "\(token) \(thirdPerson(verb))", in: working)
                corrections.append(AICorrection(
                    original: trimmed,
                    corrected: TextTools.sentenceCased(corrected),
                    explanationAr: "مع he / she / it في المضارع البسيط نضيف s إلى الفعل: \(verb) ← \(thirdPerson(verb)).",
                    kind: "grammar"
                ))
                working = corrected
                break
            }
        }

        // 3) فعل مضارع مع كلمة تدل على الماضي
        if corrections.isEmpty && hasPastMarker {
            for token in tokens {
                guard let past = irregularPast[token], past != token else { continue }
                let corrected = replace(token, with: past, in: working)
                corrections.append(AICorrection(
                    original: trimmed,
                    corrected: TextTools.sentenceCased(corrected),
                    explanationAr: "لأن الجملة تدل على الماضي، نستخدم «\(past)» بدل «\(token)».",
                    kind: "grammar"
                ))
                working = corrected
                break
            }
        }

        // 4) a قبل حرف متحرك
        if let match = firstArticleMistake(in: tokens) {
            let corrected = replace("a \(match)", with: "an \(match)", in: working)
            corrections.append(AICorrection(
                original: trimmed,
                corrected: TextTools.sentenceCased(corrected),
                explanationAr: "نستخدم «an» قبل الكلمات التي تبدأ بحرف متحرك (a, e, i, o, u).",
                kind: "grammar"
            ))
            working = corrected
        }

        // 5) "I have 20 years" — تعبير العمر
        if lowered.contains("i have") , tokens.contains("years") {
            if let ageIndex = tokens.firstIndex(of: "years"), ageIndex > 0,
               Int(tokens[ageIndex - 1]) != nil {
                let age = tokens[ageIndex - 1]
                corrections.append(AICorrection(
                    original: trimmed,
                    corrected: "I am \(age) years old.",
                    explanationAr: "في الإنجليزية نعبّر عن العمر بـ «I am … years old» وليس «I have … years».",
                    kind: "vocabulary"
                ))
            }
        }

        return corrections.filter(\.isMeaningful)
    }

    // MARK: أدوات

    private static func regularPast(_ verb: String) -> String {
        if verb.hasSuffix("e") { return verb + "d" }
        if verb.hasSuffix("y"), let beforeLast = verb.dropLast().last,
           !"aeiou".contains(beforeLast) {
            return verb.dropLast() + "ied"
        }
        return verb + "ed"
    }

    private static func thirdPerson(_ verb: String) -> String {
        if verb.hasSuffix("s") || verb.hasSuffix("sh") || verb.hasSuffix("ch") || verb.hasSuffix("x") || verb.hasSuffix("o") {
            return verb + "es"
        }
        if verb.hasSuffix("y"), let beforeLast = verb.dropLast().last,
           !"aeiou".contains(beforeLast) {
            return verb.dropLast() + "ies"
        }
        return verb + "s"
    }

    private static func firstArticleMistake(in tokens: [String]) -> String? {
        for (index, token) in tokens.enumerated() where token == "a" {
            guard index + 1 < tokens.count else { continue }
            let next = tokens[index + 1]
            guard let first = next.first, "aeiou".contains(first) else { continue }
            // استثناءات شائعة تُلفظ بحرف ساكن.
            if next.hasPrefix("uni") || next.hasPrefix("eu") || next.hasPrefix("one") { continue }
            return next
        }
        return nil
    }

    private static func replace(_ needle: String, with replacement: String, in text: String) -> String {
        text.replacingOccurrences(
            of: needle,
            with: replacement,
            options: [.caseInsensitive]
        )
    }
}
