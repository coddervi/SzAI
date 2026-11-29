import SwiftUI

struct SettingsView: View {
    @State private var apiKeyInput = ""
    @State private var statusMessage = ""
    @State private var statusIsError = false
    @State private var hasKey = KeyStore.get() != nil
    @State private var coreLoading = false
    @State private var coreReady = SzAICoreService.shared.isLoaded
    @State private var coreStatus = "Модель загрузится при первом запуске."

    var body: some View {
        NavigationStack {
            Form {
                Section("OpenRouter API") {
                    HStack {
                        Label(
                            hasKey ? "API-ключ сохранён на устройстве" : "API-ключ не настроен",
                            systemImage: hasKey ? "checkmark.circle.fill" : "exclamationmark.circle.fill"
                        )
                        .foregroundStyle(hasKey ? .green : .orange)
                    }

                    SecureField("Вставьте OpenRouter API-ключ", text: $apiKeyInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textContentType(.password)

                    Button("Сохранить ключ") {
                        saveKey()
                    }
                    .disabled(apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if hasKey {
                        Button("Удалить сохранённый ключ", role: .destructive) {
                            deleteKey()
                        }
                    }

                    if !statusMessage.isEmpty {
                        Text(statusMessage)
                            .font(.footnote)
                            .foregroundStyle(statusIsError ? .red : .green)
                    }

                    Text("Ключ сохраняется в защищённом хранилище iOS Keychain и остаётся на этом iPhone после перезапуска приложения.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    Link(
                        "Получить API-ключ OpenRouter",
                        destination: URL(string: "https://openrouter.ai/settings/keys")!
                    )

                    Button("Обновить список моделей") {
                        Task {
                            do {
                                _ = try await OpenRouterClient.shared.models()
                                await MainActor.run {
                                    statusMessage = "Список моделей обновлён."
                                    statusIsError = false
                                }
                            } catch {
                                await MainActor.run {
                                    statusMessage = error.localizedDescription
                                    statusIsError = true
                                }
                            }
                        }
                    }
                }

                Section("SzAI Core · Локальная нейросеть") {
                    Label(
                        coreReady ? "Модель готова на устройстве" : "Модель ещё не загружена",
                        systemImage: coreReady ? "checkmark.circle.fill" : "cpu"
                    )
                    .foregroundStyle(coreReady ? .green : .secondary)

                    Text("SzAI Core работает на iPhone и не требует OpenRouter API. При первом запуске потребуется скачать веса модели Qwen3 0.6B в 4-bit формате.")
                        .font(.footnote).foregroundStyle(.secondary)

                    if coreLoading {
                        ProgressView("Подготовка модели…")
                    } else {
                        Button(coreReady ? "Проверить модель" : "Загрузить SzAI Core") {
                            coreLoading = true
                            coreStatus = "Подключаем модель и проверяем локальный запуск…"
                            Task {
                                do {
                                    try await SzAICoreService.shared.loadIfNeeded()
                                    coreReady = true
                                    coreStatus = "SzAI Core готова к работе офлайн."
                                } catch {
                                    coreStatus = error.localizedDescription
                                }
                                coreLoading = false
                            }
                        }
                    }

                    Text(coreStatus).font(.footnote).foregroundStyle(.secondary)
                }

                Section("SzAI") {
                    Text("Все нейросети. Одно пространство.")
                    Text("История чатов хранится локально на устройстве.")
                }
            }
            .navigationTitle("Настройки")
        }
    }

    private func saveKey() {
        do {
            try KeyStore.save(apiKeyInput)
            apiKeyInput = ""
            hasKey = true
            statusMessage = "Ключ сохранён. Теперь можно отправлять сообщения."
            statusIsError = false
        } catch {
            statusMessage = error.localizedDescription
            statusIsError = true
        }
    }

    private func deleteKey() {
        do {
            try KeyStore.delete()
            hasKey = false
            statusMessage = "Сохранённый ключ удалён."
            statusIsError = false
        } catch {
            statusMessage = error.localizedDescription
            statusIsError = true
        }
    }
}
