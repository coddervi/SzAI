import SwiftUI

struct SettingsView: View {
    @State private var key = KeyStore.get() ?? ""
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Section("OpenRouter") {
                    SecureField("API key (sk-or-...)", text: $key)
                    Text("Ключ хранится локально в Keychain и не включается в сборку. Используйте свой ключ OpenRouter.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Link("Создать API-ключ", destination: URL(string: "https://openrouter.ai/settings/keys")!)
                }
                Section { Button("Сохранить ключ") { KeyStore.set(key.trimmingCharacters(in: .whitespacesAndNewlines)); dismiss() } }
            }.navigationTitle("Настройки")
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Готово") { dismiss() } } }
        }
    }
}
