import Foundation

/// عميل HTTP بسيط يُستخدم في طبقة الذكاء الاصطناعي.
/// كل الطلبات غير متزامنة وتعمل خارج الـ Main Thread.
struct HTTPClient: Sendable {
    let session: URLSession

    init(timeout: TimeInterval = 60) {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = timeout
        configuration.timeoutIntervalForResource = timeout * 2
        configuration.waitsForConnectivity = false
        self.session = URLSession(configuration: configuration)
    }

    /// يرسل طلب POST بجسم JSON ويعيد البيانات الخام.
    func postJSON(
        url: URL,
        headers: [String: String],
        body: Data
    ) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        request.httpBody = body

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw AppError.wrap(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw AppError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw AppError.apiError(
                status: http.statusCode,
                message: Self.extractErrorMessage(from: data)
            )
        }
        return data
    }

    /// يستخرج رسالة الخطأ من ردود المزوّدين الشائعة دون تسريب أي بيانات حساسة.
    private static func extractErrorMessage(from data: Data) -> String {
        guard
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return ""
        }
        if let error = object["error"] as? [String: Any],
           let message = error["message"] as? String {
            return String(message.prefix(300))
        }
        if let message = object["message"] as? String {
            return String(message.prefix(300))
        }
        return ""
    }
}
