import Foundation

/// مزوّد يعمل مع OpenAI وأي خادم متوافق مع مسار `/v1/chat/completions`
/// (مثل Together أو Groq أو خادم محلي).
struct OpenAICompatibleProvider: AIProvider {
    let kind: AIProviderKind = .openAI
    private let configuration: AIConfiguration
    private let client: HTTPClient

    init(configuration: AIConfiguration, client: HTTPClient = HTTPClient()) {
        self.configuration = configuration
        self.client = client
    }

    var isConfigured: Bool { configuration.isConfigured }

    func complete(_ request: AICompletionRequest) async throws -> String {
        guard isConfigured else { throw AppError.aiNotConfigured }
        guard let url = URL(string: configuration.normalizedBaseURL + "/v1/chat/completions") else {
            throw AppError.aiNotConfigured
        }

        var messages: [[String: String]] = [["role": "system", "content": request.system]]
        messages += request.messages.map { message in
            ["role": message.role == .assistant ? "assistant" : "user", "content": message.content]
        }

        var payload: [String: Any] = [
            "model": configuration.model,
            "messages": messages,
            "temperature": request.temperature,
            "max_tokens": request.maxTokens
        ]
        if request.expectsJSON {
            payload["response_format"] = ["type": "json_object"]
        }

        let body = try JSONSerialization.data(withJSONObject: payload)
        let data = try await client.postJSON(
            url: url,
            headers: ["Authorization": "Bearer \(configuration.apiKey)"],
            body: body
        )

        guard
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let choices = object["choices"] as? [[String: Any]],
            let message = choices.first?["message"] as? [String: Any],
            let content = message["content"] as? String
        else {
            throw AppError.invalidResponse
        }
        return content
    }
}
