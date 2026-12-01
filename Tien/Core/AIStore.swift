import Foundation
import Combine

struct CoachMessage: Identifiable, Codable, Equatable {
    enum Role: String, Codable {
        case user
        case assistant
    }

    var id: UUID
    var role: Role
    var text: String
    var createdAt: Date

    init(id: UUID = UUID(), role: Role, text: String, createdAt: Date = Date()) {
        self.id = id
        self.role = role
        self.text = text
        self.createdAt = createdAt
    }
}

enum AIProvider: String, CaseIterable, Identifiable {
    case builtin
    case groq
    case gemini

    var id: String { rawValue }

    var title: String {
        switch self {
        case .builtin: return "Ingebouwde AI (gratis, geen key)"
        case .groq: return "Eigen Groq API-key"
        case .gemini: return "Eigen Google Gemini-key"
        }
    }

    var shortTitle: String {
        switch self {
        case .builtin: return "Ingebouwde AI"
        case .groq: return "Groq"
        case .gemini: return "Gemini"
        }
    }
}

/// Beheert AI-instellingen en lokale chatgeschiedenis (geen externe database).
final class AIStore: ObservableObject {
    static let shared = AIStore()

    /// Standaard gratis Cloudflare Workers AI-proxy (geen API-key nodig).
    static let defaultBuiltinEndpoint = "https://tien-ai.art-wolff2000.workers.dev/api/ai"

    struct Model: Identifiable, Hashable {
        let id: String
        let title: String
        let subtitle: String
    }

    static let groqModels: [Model] = [
        Model(id: "llama-3.3-70b-versatile", title: "Llama 3.3 70B", subtitle: "Mooiste Nederlandse teksten"),
        Model(id: "llama-3.1-8b-instant", title: "Llama 3.1 8B", subtitle: "Extra snel")
    ]

    static let geminiModels: [Model] = [
        Model(id: "gemini-2.5-flash", title: "Gemini 2.5 Flash", subtitle: "Snel en warm"),
        Model(id: "gemini-2.5-flash-lite", title: "Gemini 2.5 Flash Lite", subtitle: "Zuinig met je limiet")
    ]

    private enum Key {
        static let account = "gemini-api-key"
        static let provider = "ai.provider"
        static let model = "ai.model"
        static let useTodayContext = "ai.useTodayContext"
    }

    @Published private(set) var hasKey: Bool
    @Published var provider: AIProvider {
        didSet {
            UserDefaults.standard.set(provider.rawValue, forKey: Key.provider)
            ensureValidModel()
        }
    }
    @Published var model: String {
        didSet { UserDefaults.standard.set(model, forKey: Key.model) }
    }
    @Published var useTodayContext: Bool {
        didSet { UserDefaults.standard.set(useTodayContext, forKey: Key.useTodayContext) }
    }
    @Published private(set) var messages: [CoachMessage] = []

    private let chatURL: URL

    init() {
        let fileManager = FileManager.default
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let directory = base.appendingPathComponent("Tien", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        chatURL = directory.appendingPathComponent("chat.json")

        let keyExists = Keychain.read(account: Key.account)?.isEmpty == false
        hasKey = keyExists

        if let raw = UserDefaults.standard.string(forKey: Key.provider),
           let parsed = AIProvider(rawValue: raw) {
            provider = parsed
        } else {
            provider = .builtin
        }

        model = UserDefaults.standard.string(forKey: Key.model) ?? Self.groqModels[0].id
        if UserDefaults.standard.object(forKey: Key.useTodayContext) == nil {
            useTodayContext = true
        } else {
            useTodayContext = UserDefaults.standard.bool(forKey: Key.useTodayContext)
        }

        ensureValidModel()
        loadChat()
    }

    var availableModels: [Model] {
        switch provider {
        case .builtin: return []
        case .groq: return Self.groqModels
        case .gemini: return Self.geminiModels
        }
    }

    var isReady: Bool {
        switch provider {
        case .builtin: return true
        case .groq, .gemini: return hasKey
        }
    }

    var apiKey: String? {
        guard let key = Keychain.read(account: Key.account), !key.isEmpty else { return nil }
        return key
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
        switch provider {
        case .builtin:
            return AIService(provider: .builtin, apiKey: "", model: "", builtinEndpoint: Self.defaultBuiltinEndpoint)
        case .groq, .gemini:
            guard let apiKey else { return nil }
            return AIService(provider: provider, apiKey: apiKey, model: model, builtinEndpoint: Self.defaultBuiltinEndpoint)
        }
    }

    // MARK: - Lokale chatopslag

    func appendMessage(_ message: CoachMessage) {
        messages.append(message)
        if messages.count > 40 {
            messages = Array(messages.suffix(40))
        }
        saveChat()
    }

    func removeLastMessage() {
        guard !messages.isEmpty else { return }
        messages.removeLast()
        saveChat()
    }

    func clearChat() {
        messages = []
        saveChat()
    }

    private func ensureValidModel() {
        let list = availableModels
        guard !list.isEmpty else { return }
        if !list.contains(where: { $0.id == model }) {
            model = list[0].id
        }
    }

    private func loadChat() {
        guard let data = try? Data(contentsOf: chatURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let loaded = try? decoder.decode([CoachMessage].self, from: data) {
            messages = Array(loaded.suffix(40))
        }
    }

    private func saveChat() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(messages) else { return }
        try? data.write(to: chatURL, options: .atomic)
    }
}
