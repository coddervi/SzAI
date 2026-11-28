import Foundation

struct AIModel: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var description: String?
    var contextLength: Int?
    var pricing: Pricing?
    var architecture: Architecture?
    struct Pricing: Codable, Hashable {
        var prompt: String?
        var completion: String?
    }
    struct Architecture: Codable, Hashable {
        var modality: String?
        var inputModalities: [String]?
        var outputModalities: [String]?
    }
    var isFree: Bool {
        // OpenRouter marks many free variants with :free; also accept explicitly zero-priced models.
        if id.lowercased().hasSuffix(":free") { return true }
        guard let prompt = Double(pricing?.prompt ?? ""),
              let completion = Double(pricing?.completion ?? "") else { return false }
        return prompt == 0 && completion == 0
    }
    var isChat: Bool { (architecture?.outputModalities ?? ["text"]).contains("text") }
    var canGenerateImages: Bool { (architecture?.outputModalities ?? []).contains("image") }
}
struct ModelCatalogResponse: Decodable { var data: [AIModel] }
struct ChatMessage: Identifiable, Codable, Hashable {
    var id = UUID()
    var role: String
    var content: String
    var modelName: String?
    var imageData: Data? = nil
}
struct Conversation: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var messages: [ChatMessage] = []
    var modelID: String?
    var updatedAt = Date()
}
