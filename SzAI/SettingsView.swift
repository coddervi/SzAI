import SwiftUI

struct SettingsView: View {
    private var hasKey: Bool { KeyStore.get()?.isEmpty == false }
    var body: some View {
        NavigationStack {
            Form {
                Section("OpenRouter") {
                    HStack {
                        Label(hasKey ? "API-ключ встроен" : "API-ключ не настроен",
                             systemImage: hasKey ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                            .foregroundStyle(hasKey ? .green : .orange)
                    }
                    Text("Ключ задаётся при сборке приложения. Он встроен в IPA и может быть извлечён из приложения, поэтому используйте тестовый ключ и лимиты.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Link("OpenRouter: управление ключами", destination: URL(string: "https://openrouter.ai/settings/keys")!)
                    Button("Обновить список моделей") { Task { _ = try? await OpenRouterClient.shared.models() } }
                }
                Section("SzAI") {
                    Text("Все нейросети. Одно пространство.")
                    Text("История чатов хранится локально на устройстве.")
                }
            }
            .navigationTitle("Настройки")
        }
    }
}
