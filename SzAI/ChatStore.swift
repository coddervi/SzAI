import Foundation
import Combine

@MainActor
final class ChatStore: ObservableObject {
    @Published var conversations: [Conversation] = []
    @Published var selectedID: UUID?
    @Published var models: [AIModel] = []
    @Published var selectedModelID: String?
    @Published var isLoading = false
    @Published var errorMessage: String?
    private let storageKey = "szai.chats.v1"

    var selectedConversation: Conversation? { conversations.first { $0.id == selectedID } }

    init() { load() }

    func newChat() {
        let c = Conversation(title: "Новый чат")
        conversations.insert(c, at: 0)
        selectedID = c.id
        selectedModelID = nil
        save()
    }

    func select(_ id: UUID) {
        selectedID = id
        selectedModelID = conversations.first(where: { $0.id == id })?.modelID
    }

    func setModel(_ modelID: String, for chatID: UUID) {
        guard let index = conversations.firstIndex(where: { $0.id == chatID }) else { return }
        conversations[index].modelID = modelID
        if selectedID == chatID { selectedModelID = modelID }
        save()
    }

    func rename(_ id: UUID, to title: String) {
        guard let i = conversations.firstIndex(where: { $0.id == id }) else { return }
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        conversations[i].title = cleaned
        save()
    }

    func delete(_ id: UUID) {
        conversations.removeAll { $0.id == id }
        if selectedID == id {
            selectedID = conversations.first?.id
            selectedModelID = conversations.first?.modelID
        }
        save()
    }

    func deleteMessage(_ messageID: UUID, from chatID: UUID) {
        guard let index = conversations.firstIndex(where: { $0.id == chatID }) else { return }
        conversations[index].messages.removeAll { $0.id == messageID }
        conversations[index].updatedAt = Date()
        if conversations[index].messages.isEmpty {
            conversations[index].title = "Новый чат"
        }
        save()
    }

    func clearChat(_ chatID: UUID) {
        guard let index = conversations.firstIndex(where: { $0.id == chatID }) else { return }
        conversations[index].messages.removeAll()
        conversations[index].title = "Новый чат"
        conversations[index].updatedAt = Date()
        save()
    }

    func refreshModels() async {
        do { models = try await OpenRouterClient.shared.models() }
        catch { errorMessage = error.localizedDescription }
    }

    func send(_ text: String) async {
        guard let id = selectedID,
              let modelID = selectedModelID,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let index = conversations.firstIndex(where: { $0.id == id }) else { return }

        conversations[index].messages.append(ChatMessage(role: "user", content: text))
        if conversations[index].title == "Новый чат" {
            conversations[index].title = String(text.prefix(42))
        }
        conversations[index].modelID = modelID
        conversations[index].updatedAt = Date()
        save()

        isLoading = true
        defer { isLoading = false }
        do {
            let response: String
            let modelName: String
            if modelID == SzAICoreService.modelID {
                response = try await SzAICoreService.shared.reply(messages: conversations[index].messages)
                modelName = SzAICoreService.displayName
            } else {
                response = try await OpenRouterClient.shared.reply(
                    model: modelID,
                    messages: conversations[index].messages
                )
                modelName = models.first(where: { $0.id == modelID })?.name ?? modelID
            }
            guard let currentIndex = conversations.firstIndex(where: { $0.id == id }) else { return }
            conversations[currentIndex].messages.append(
                ChatMessage(role: "assistant", content: response, modelName: modelName)
            )
            conversations[currentIndex].updatedAt = Date()
        } catch {
            errorMessage = error.localizedDescription
        }
        save()
    }

    func regenerateLastResponse(in chatID: UUID) async {
        guard !isLoading,
              let index = conversations.firstIndex(where: { $0.id == chatID }),
              let modelID = conversations[index].modelID,
              conversations[index].messages.last?.role == "assistant" else { return }

        conversations[index].messages.removeLast()
        conversations[index].updatedAt = Date()
        save()

        isLoading = true
        defer { isLoading = false }
        do {
            let response: String
            let modelName: String
            if modelID == SzAICoreService.modelID {
                response = try await SzAICoreService.shared.reply(messages: conversations[index].messages)
                modelName = SzAICoreService.displayName
            } else {
                response = try await OpenRouterClient.shared.reply(
                    model: modelID,
                    messages: conversations[index].messages
                )
                modelName = models.first(where: { $0.id == modelID })?.name ?? modelID
            }
            guard let currentIndex = conversations.firstIndex(where: { $0.id == chatID }) else { return }
            conversations[currentIndex].messages.append(
                ChatMessage(role: "assistant", content: response, modelName: modelName)
            )
            conversations[currentIndex].updatedAt = Date()
        } catch {
            errorMessage = error.localizedDescription
        }
        save()
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([Conversation].self, from: data) {
            conversations = decoded.sorted { $0.updatedAt > $1.updatedAt }
        }
        selectedID = conversations.first?.id
        selectedModelID = conversations.first?.modelID
    }

    private func save() {
        if let data = try? JSONEncoder().encode(conversations) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
