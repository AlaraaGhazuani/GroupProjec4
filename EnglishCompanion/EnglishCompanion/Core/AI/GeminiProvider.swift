import Foundation

/// مزوّد Google Gemini عبر مسار generateContent.
struct GeminiProvider: AIProvider {
    let kind: AIProviderKind = .gemini
    private let configuration: AIConfiguration
    private let client: HTTPClient

    init(configuration: AIConfiguration, client: HTTPClient = HTTPClient()) {
        self.configuration = configuration
        self.client = client
    }

    var isConfigured: Bool { configuration.isConfigured }

    func complete(_ request: AICompletionRequest) async throws -> String {
        guard isConfigured else { throw AppError.aiNotConfigured }
        let path = "/v1beta/models/\(configuration.model):generateContent"
        guard var components = URLComponents(string: configuration.normalizedBaseURL + path) else {
            throw AppError.aiNotConfigured
        }
        components.queryItems = [URLQueryItem(name: "key", value: configuration.apiKey)]
        guard let url = components.url else { throw AppError.aiNotConfigured }

        let contents: [[String: Any]] = request.messages.map { message in
            [
                "role": message.role == .assistant ? "model" : "user",
                "parts": [["text": message.content]]
            ]
        }

        var generationConfig: [String: Any] = [
            "temperature": request.temperature,
            "maxOutputTokens": request.maxTokens
        ]
        if request.expectsJSON {
            generationConfig["responseMimeType"] = "application/json"
        }

        let payload: [String: Any] = [
            "systemInstruction": ["parts": [["text": request.system]]],
            "contents": contents.isEmpty ? [["role": "user", "parts": [["text": " "]]]] : contents,
            "generationConfig": generationConfig
        ]

        let body = try JSONSerialization.data(withJSONObject: payload)
        let data = try await client.postJSON(url: url, headers: [:], body: body)

        guard
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let candidates = object["candidates"] as? [[String: Any]],
            let content = candidates.first?["content"] as? [String: Any],
            let parts = content["parts"] as? [[String: Any]]
        else {
            throw AppError.invalidResponse
        }
        let text = parts.compactMap { $0["text"] as? String }.joined()
        guard !text.isEmpty else { throw AppError.invalidResponse }
        return text
    }
}
