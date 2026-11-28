import Foundation

enum OpenRouterError: LocalizedError {
    case missingKey, badResponse, api(String)
    var errorDescription: String? {
        switch self {
        case .missingKey: return "Добавьте API-ключ OpenRouter в Настройки."
        case .badResponse: return "Некорректный ответ сервера."
        case .api(let text): return text
        }
    }
}

final class OpenRouterClient {
    static let shared = OpenRouterClient()
    private let base = URL(string: "https://openrouter.ai/api/v1")!
    private var key: String { KeyStore.get() ?? "" }

    func models() async throws -> [AIModel] {
        var request = URLRequest(url: base.appendingPathComponent("models"))
        if !key.isEmpty { request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw OpenRouterError.api("Не удалось загрузить каталог моделей (\(http.statusCode)).")
        }
        let decoded = try JSONDecoder().decode(ModelCatalogResponse.self, from: data)
        // Keep every model whose published prompt and completion prices are both zero.
        // Include image-output models even when they are not listed as ordinary chat models.
        return decoded.data.filter { $0.isFree && ($0.isChat || $0.canGenerateImages) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func reply(model: String, messages: [ChatMessage], imageMode: Bool = false) async throws -> (text: String, imageData: Data?) {
        guard !key.isEmpty else { throw OpenRouterError.missingKey }
        let url = base.appendingPathComponent("chat/completions")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var body: [String: Any] = [
            "model": model,
            "messages": messages.map { ["role": $0.role, "content": $0.content] },
            "stream": false
        ]
        if imageMode { body["modalities"] = ["text", "image"] }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            let text = String(data: data, encoding: .utf8) ?? "Request failed (\(http.statusCode))"
            throw OpenRouterError.api(text)
        }
        struct Response: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable {
                    struct ImageItem: Decodable { struct ImageURL: Decodable { var url: String }; var image_url: ImageURL }
                    var content: String?
                    var images: [ImageItem]?
                }
                var message: Message
            }
            var choices: [Choice]
        }
        guard let message = try JSONDecoder().decode(Response.self, from: data).choices.first?.message else { throw OpenRouterError.badResponse }
        var imageData: Data?
        if let raw = message.images?.first?.image_url.url {
            if raw.contains("base64,"), let encoded = raw.components(separatedBy: "base64,").last {
                imageData = Data(base64Encoded: encoded)
            } else if let url = URL(string: raw), let (download, _) = try? await URLSession.shared.data(from: url) {
                imageData = download
            }
        }
        return (message.content ?? "", imageData)
    }
}
