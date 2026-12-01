import Foundation
import Combine

/// Houdt bij of er een AI-key is en welk model gebruikt wordt.
/// De key zelf staat in de Keychain, niet in UserDefaults.
final class AIStore: ObservableObject {
    static let shared = AIStore()

    struct Model: Identifiable, Hashable {
        let id: String
        let title: String
        let subtitle: String
    }

    static let models: [Model] = [
        Model(id: "gemini-2.5-flash", title: "Gemini 2.5 Flash", subtitle: "Snel en warm, gratis tier"),
        Model(id: "gemini-2.5-flash-lite", title: "Gemini 2.5 Flash Lite", subtitle: "Zuininger met je gratis limiet"),
        Model(id: "gemini-2.0-flash", title: "Gemini 2.0 Flash", subtitle: "Ouder, vaak ruim beschikbaar")
    ]

    private enum Key {
        static let account = "gemini-api-key"
        static let model = "ai.model"
    }

    @Published private(set) var hasKey: Bool
    @Published var model: String {
        didSet { UserDefaults.standard.set(model, forKey: Key.model) }
    }

    init() {
        hasKey = Keychain.read(account: Key.account)?.isEmpty == false
        model = UserDefaults.standard.string(forKey: Key.model) ?? Self.models[0].id
    }

    var apiKey: String? {
        guard let key = Keychain.read(account: Key.account), !key.isEmpty else { return nil }
        return key
    }

    var modelTitle: String {
        Self.models.first(where: { $0.id == model })?.title ?? model
    }

    @discardableResult
    func saveKey(_ raw: String) -> Bool {
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            removeKey()
            return false
        }
        let success = Keychain.save(key, account: Key.account)
        hasKey = success
        return success
    }

    func removeKey() {
        Keychain.delete(account: Key.account)
        hasKey = false
    }

    func service() -> AIService? {
        guard let apiKey else { return nil }
        return AIService(apiKey: apiKey, model: model)
    }
}
