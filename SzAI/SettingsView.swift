import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var updater: SzAIUpdateService
    @State private var apiKeyInput = ""
    @State private var statusMessage = ""
    @State private var statusIsError = false
    @State private var hasKey = KeyStore.get() != nil
    @State private var coreLoading = false
    @State private var coreReady = SzAICoreService.shared.isLoaded
    @State private var coreStatus = "Модель загрузится при первом запуске."
    @AppStorage(XRAYVoiceGender.storageKey) private var xrayVoiceGender = XRAYVoiceGender.female.rawValue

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

                Section("SzCore · Модель от Sz") {
                    Label(
                        coreReady ? "Модель готова на устройстве" : "Модель ещё не загружена",
                        systemImage: coreReady ? "checkmark.circle.fill" : "cpu"
                    )
                    .foregroundStyle(coreReady ? .green : .secondary)

                    Text("SzCore от Sz работает на iPhone и не требует OpenRouter API. При первом запуске потребуется скачать веса модели Qwen3 0.6B в 4-bit формате.")
                        .font(.footnote).foregroundStyle(.secondary)

                    if coreLoading {
                        ProgressView("Подготовка модели…")
                    } else {
                        Button(coreReady ? "Проверить модель" : "Загрузить SzCore") {
                            coreLoading = true
                            coreStatus = "Подключаем модель и проверяем локальный запуск…"
                            Task {
                                do {
                                    try await SzAICoreService.shared.loadIfNeeded()
                                    coreReady = true
                                    coreStatus = "SzCore готова к работе офлайн."
                                } catch {
                                    coreStatus = error.localizedDescription
                                }
                                coreLoading = false
                            }
                        }
                    }

                    Text(coreStatus).font(.footnote).foregroundStyle(.secondary)
                }

                Section("XRAY · Голосовой ассистент") {
                    Picker("Голос XRAY", selection: $xrayVoiceGender) {
                        Text("Мужской").tag(XRAYVoiceGender.male.rawValue)
                        Text("Женский").tag(XRAYVoiceGender.female.rawValue)
                    }
                    .pickerStyle(.segmented)

                    Text("Голос используется для озвучивания ответов XRAY. Его можно изменить здесь или прямо на экране XRAY.")
                        .font(.footnote).foregroundStyle(.secondary)
                }


                Section("Обновления SzAI") {
                    HStack {
                        Text("Установленная версия")
                        Spacer()
                        Text(updater.currentVersion).foregroundStyle(.secondary)
                    }
                    Text(updater.status).font(.footnote).foregroundStyle(.secondary)
                    Button {
                        Task { await updater.check(force: true) }
                    } label: {
                        if updater.isChecking {
                            ProgressView("Проверяем GitHub Releases…")
                        } else {
                            Label("Проверить обновления", systemImage: "arrow.clockwise")
                        }
                    }
                    .disabled(updater.isChecking)
                    if updater.hasUpdate, let url = updater.releaseURL() {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Новая версия: \(updater.release?.tag_name ?? "")")
                                .font(.subheadline.weight(.semibold))
                            Text(updater.releaseNotes()).font(.footnote).foregroundStyle(.secondary)
                            Link("Открыть релиз и скачать", destination: url)
                        }
                    }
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
