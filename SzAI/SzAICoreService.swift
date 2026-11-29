import Foundation
import MLX
import MLXHuggingFace
import MLXLLM
import MLXLMCommon
import HuggingFace
import Tokenizers

@MainActor
final class SzAICoreService {
    static let shared = SzAICoreService()
    static let modelID = "szai-core-local"
    static let displayName = "SzCore"
    static let creatorName = "Sz"
    static let modelVersion = "0.1"
    static let modelDescription = "Создатель: Sz · локальная модель"
    private var container: ModelContainer?
    private(set) var isLoaded = false
    private(set) var downloadProgress: Double = 0

    private init() {}

    func loadIfNeeded() async throws {
        guard container == nil else { return }
        downloadProgress = 0
        Memory.cacheLimit = 20 * 1024 * 1024
        let loaded = try await #huggingFaceLoadModelContainer(
            configuration: LLMRegistry.qwen3_0_6b_4bit
        )
        container = loaded
        isLoaded = true
        downloadProgress = 1
    }

    func reply(messages: [ChatMessage]) async throws -> String {
        try await loadIfNeeded()
        guard let container else {
            throw NSError(domain: "SzAICore", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Не удалось загрузить SzCore."
            ])
        }

        let chatMessages: [Chat.Message] = messages.compactMap { message in
            let role: Chat.Message.Role
            switch message.role {
            case "system": role = .system
            case "assistant": role = .assistant
            case "user": role = .user
            default: return nil
            }
            return Chat.Message(role: role, content: message.content)
        }

        let input = UserInput(chat: chatMessages)
        let stream = try await container.perform { context in
            let lmInput = try await context.processor.prepare(input: input)
            return try MLXLMCommon.generate(
                input: lmInput,
                parameters: GenerateParameters(temperature: 0.7, topP: 0.9),
                context: context
            )
        }

        var answer = ""
        for await event in stream {
            if case .chunk(let text) = event {
                answer += text
            }
        }
        guard !answer.isEmpty else {
            throw NSError(domain: "SzAICore", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "SzCore не вернула ответ. Попробуйте ещё раз."
            ])
        }
        return answer
    }
}
