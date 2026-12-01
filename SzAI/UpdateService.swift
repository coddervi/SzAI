import Combine
import Foundation

struct SzAIRelease: Codable {
    let tag_name: String
    let html_url: String
    let body: String?
    let draft: Bool
    let prerelease: Bool
}

@MainActor
final class SzAIUpdateService: ObservableObject {
    static let shared = SzAIUpdateService()

    @Published private(set) var release: SzAIRelease?
    @Published private(set) var isChecking = false
    @Published private(set) var status = "Проверка обновлений ещё не выполнялась."

    private let releaseAPI = URL(string: "https://api.github.com/repos/coddervi/SzAI/releases/latest")!
    private let defaults = UserDefaults.standard
    private let skippedVersionKey = "SzAI.skippedReleaseVersion"

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0"
    }

    var hasUpdate: Bool {
        guard let release, !release.draft, !release.prerelease else { return false }
        return compareVersions(release.tag_name, currentVersion) > 0
    }

    func check(force: Bool = false) async {
        if isChecking { return }
        if !force,
           let lastCheck = defaults.object(forKey: "SzAI.lastReleaseCheck") as? Date,
           Date().timeIntervalSince(lastCheck) < 24 * 60 * 60 {
            if let cachedData = defaults.data(forKey: "SzAI.cachedRelease"),
               let cached = try? JSONDecoder().decode(SzAIRelease.self, from: cachedData) {
                release = cached
            }
            status = hasUpdate ? "Доступно обновление \(release?.tag_name ?? "")." : "SzAI установлена в актуальной версии."
            return
        }

        isChecking = true
        defer { isChecking = false }
        do {
            var request = URLRequest(url: releaseAPI)
            request.timeoutInterval = 15
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("SzAI-iOS", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            let found = try JSONDecoder().decode(SzAIRelease.self, from: data)
            guard !found.draft, !found.prerelease else {
                status = "Стабильный релиз пока не найден."
                defaults.set(Date(), forKey: "SzAI.lastReleaseCheck")
                return
            }
            release = found
            if let cachedData = try? JSONEncoder().encode(found) {
                defaults.set(cachedData, forKey: "SzAI.cachedRelease")
            }
            defaults.set(Date(), forKey: "SzAI.lastReleaseCheck")
            status = hasUpdate ? "Доступно обновление \(found.tag_name)." : "SzAI установлена в актуальной версии."
        } catch {
            status = "Не удалось проверить обновления. Проверьте подключение и повторите."
        }
    }

    func shouldShowUpdateNotice() -> Bool {
        guard hasUpdate, let release else { return false }
        return defaults.string(forKey: skippedVersionKey) != release.tag_name
    }

    func skipCurrentRelease() {
        if let release { defaults.set(release.tag_name, forKey: skippedVersionKey) }
    }

    func clearSkippedRelease() {
        defaults.removeObject(forKey: skippedVersionKey)
    }

    func releaseNotes() -> String {
        let notes = release?.body?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return notes.isEmpty ? "В релизе доступны улучшения и исправления." : notes
    }

    func releaseURL() -> URL? {
        guard let raw = release?.html_url else { return nil }
        return URL(string: raw)
    }

    private func compareVersions(_ lhs: String, _ rhs: String) -> Int {
        let left = numericParts(lhs)
        let right = numericParts(rhs)
        let count = max(left.count, right.count)
        for index in 0..<count {
            let a = index < left.count ? left[index] : 0
            let b = index < right.count ? right[index] : 0
            if a != b { return a > b ? 1 : -1 }
        }
        return 0
    }

    private func numericParts(_ value: String) -> [Int] {
        value.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            .split(separator: ".")
            .map { Int($0.prefix(while: { $0.isNumber })) ?? 0 }
    }
}
