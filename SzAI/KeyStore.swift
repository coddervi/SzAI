import Foundation

/// API key is injected at build time and compiled into the app's Info.plist.
/// Set OPENROUTER_API_KEY in the build environment (GitHub Actions secret).
enum KeyStore {
    static func get() -> String? {
        let value = Bundle.main.object(forInfoDictionaryKey: "OPENROUTER_API_KEY") as? String
        let key = value?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let key, !key.isEmpty, key != "$(OPENROUTER_API_KEY)" else { return nil }
        return key
    }
}
