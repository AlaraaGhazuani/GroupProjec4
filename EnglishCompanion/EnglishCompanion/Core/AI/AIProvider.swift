import Foundation

/// نوع المهمة المطلوبة من النموذج — يُستخدم لاختيار المخطط المتوقع
/// وللسماح للمزوّد التجريبي بتوليد رد مناسب دون إنترنت.
enum AITaskKind: String, Sendable {
    case tutorReply
    case conversationEvaluation
    case pronunciationFeedback
}

/// طلب إكمال موحّد يُترجمه كل مزوّد إلى صيغة الـ API الخاصة به.
struct AICompletionRequest: Sendable {
    var task: AITaskKind
    var system: String
    var messages: [AIChatMessage]
    /// نطلب من النموذج إخراج JSON فقط.
    var expectsJSON: Bool = true
    var maxTokens: Int = 900
    var temperature: Double = 0.6
    /// سياق المتعلّم — يستخدمه الوضع التجريبي لتوليد رد مناسب دون إنترنت.
    var context: TutorContext?
    /// نص مرجعي (الجملة المستهدفة في تقييم النطق مثلًا).
    var referenceText: String?
}

/// إعدادات مزوّد جاهزة للاستخدام.
struct AIConfiguration: Sendable, Equatable {
    var kind: AIProviderKind
    var baseURL: String
    var model: String
    var apiKey: String

    static let demo = AIConfiguration(kind: .demo, baseURL: "", model: "", apiKey: "")

    var isConfigured: Bool {
        guard kind.requiresAPIKey else { return true }
        guard !apiKey.isEmpty, !model.isEmpty else { return false }
        guard let url = URL(string: baseURL), url.scheme?.hasPrefix("http") == true else { return false }
        return true
    }

    /// عنوان أساسي بدون شرطة مائلة في النهاية.
    var normalizedBaseURL: String {
        var value = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while value.hasSuffix("/") { value.removeLast() }
        return value
    }
}

/// واجهة موحّدة لأي مزوّد ذكاء اصطناعي.
/// إضافة مزوّد جديد لا تتطلب تعديل أي شاشة — فقط نوع جديد يطبّق هذا البروتوكول.
protocol AIProvider: Sendable {
    var kind: AIProviderKind { get }
    var isConfigured: Bool { get }
    /// يعيد النص الخام الذي أنتجه النموذج (يُتوقع أن يكون JSON عند `expectsJSON`).
    func complete(_ request: AICompletionRequest) async throws -> String
}

/// ينشئ المزوّد المناسب من الإعدادات.
enum AIProviderFactory {
    static func make(_ configuration: AIConfiguration) -> any AIProvider {
        guard configuration.isConfigured else { return DemoAIProvider() }
        switch configuration.kind {
        case .openAI:
            return OpenAICompatibleProvider(configuration: configuration)
        case .anthropic:
            return AnthropicProvider(configuration: configuration)
        case .gemini:
            return GeminiProvider(configuration: configuration)
        case .demo:
            return DemoAIProvider()
        }
    }
}

// MARK: - استخراج JSON من رد النموذج

enum JSONExtractor {
    /// يستخرج أول كائن JSON صالح من نص قد يحتوي على شرح أو أسوار ```json.
    static func firstJSONObject(in text: String) -> Data? {
        let cleaned = text
            .replacingOccurrences(of: "```json", with: "```")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        // إن كان النص كله JSON.
        if let data = cleaned.data(using: .utf8),
           (try? JSONSerialization.jsonObject(with: data)) != nil {
            return data
        }

        let characters = Array(cleaned)
        var depth = 0
        var start: Int?
        var insideString = false
        var escaped = false

        for (index, character) in characters.enumerated() {
            if insideString {
                if escaped {
                    escaped = false
                } else if character == "\\" {
                    escaped = true
                } else if character == "\"" {
                    insideString = false
                }
                continue
            }
            switch character {
            case "\"":
                insideString = true
            case "{":
                if depth == 0 { start = index }
                depth += 1
            case "}":
                depth -= 1
                if depth == 0, let startIndex = start {
                    let slice = String(characters[startIndex...index])
                    if let data = slice.data(using: .utf8),
                       (try? JSONSerialization.jsonObject(with: data)) != nil {
                        return data
                    }
                    start = nil
                }
            default:
                break
            }
        }
        return nil
    }

    /// يفكّ الترميز إلى نوع محدد، ويرمي `AppError.invalidResponse` عند الفشل.
    static func decode<T: Decodable>(_ type: T.Type, from text: String) throws -> T {
        guard let data = firstJSONObject(in: text) else {
            throw AppError.invalidResponse
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw AppError.invalidResponse
        }
    }
}
