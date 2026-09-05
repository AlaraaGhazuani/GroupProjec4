import Foundation

/// مزوّد Anthropic Messages API.
struct AnthropicProvider: AIProvider {
    let kind: AIProviderKind = .anthropic
    private let configuration: AIConfiguration
    private let client: HTTPClient

    init(configuration: AIConfiguration, client: HTTPClient = HTTPClient()) {
        self.configuration = configuration
        self.client = client
    }

    var isConfigured: Bool { configuration.isConfigured }

    func complete(_ request: AICompletionRequest) async throws -> String {
        guard isConfigured else { throw AppError.aiNotConfigured }
        guard let url = URL(string: configuration.normalizedBaseURL + "/v1/messages") else {
            throw AppError.aiNotConfigured
        }

        // Anthropic لا يقبل رسائل بدور system داخل المصفوفة — تُمرَّر في حقل مستقل.
        var messages: [[String: Any]] = request.messages.map { message in
            [
                "role": message.role == .assistant ? "assistant" : "user",
                "content": [["type": "text", "text": message.content]]
            ]
        }
        if messages.isEmpty {
            messages = [["role": "user", "content": [["type": "text", "text": " "]]]]
        }

        let payload: [String: Any] = [
            "model": configuration.model,
            "system": request.system,
            "messages": messages,
            "max_tokens": request.maxTokens,
            "temperature": request.temperature
        ]

        let body = try JSONSerialization.data(withJSONObject: payload)
        let data = try await client.postJSON(
            url: url,
            headers: [
                "x-api-key": configuration.apiKey,
                "anthropic-version": "2023-06-01"
            ],
            body: body
        )

        guard
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let content = object["content"] as? [[String: Any]]
        else {
            throw AppError.invalidResponse
        }
        let text = content
            .compactMap { $0["text"] as? String }
            .joined()
        guard !text.isEmpty else { throw AppError.invalidResponse }
        return text
    }
}
