import Foundation

/// Praat met de ingebouwde AI-proxy, Groq of Google Gemini.
/// Er worden geen lijstjes of gesprekken in een database opgeslagen.
struct AIService {
    enum AIError: LocalizedError {
        case missingKey
        case badKey
        case rateLimited
        case blocked
        case server(String)
        case empty

        var errorDescription: String? {
            switch self {
            case .missingKey:
                return "Er is nog geen API-key ingesteld in Instellingen."
            case .badKey:
                return "De API-key werkt niet. Controleer hem in Instellingen → AI."
            case .rateLimited:
                return "De AI heeft het even druk. Probeer het over een minuutje opnieuw."
            case .blocked:
                return "Het antwoord werd tegengehouden. Probeer het nog eens met andere woorden."
            case .server(let message):
                return message
            case .empty:
                return "Er kwam geen antwoord terug. Probeer het nog eens."
            }
        }
    }

    let provider: AIProvider
    let apiKey: String
    let model: String
    let builtinEndpoint: String

    // MARK: - Publiek

    func reflect(entry: DayEntry, streak: Int) async throws -> String {
        let items = entry.filledItems
        guard !items.isEmpty else {
            throw AIError.server("Schrijf eerst een paar dingen op.")
        }

        if provider == .builtin {
            let payload: [String: Any] = [
                "mode": "reflection",
                "items": items,
                "moodLabel": entry.moodText ?? "",
                "streak": streak
            ]
            return try await callBuiltin(payload: payload)
        }

        let numbered = items.enumerated()
            .map { "\($0.offset + 1). \($0.element)" }
            .joined(separator: "\n")
        let mood = entry.moodText.map { "Mijn stemming vandaag: \($0)." } ?? ""

        let prompt = """
        Hier zijn dingen die ik vandaag opschreef:

        \(numbered)

        \(mood)

        Schrijf een warme reflectie van 60 tot 90 woorden in het Nederlands. \
        Spreek me aan met "je". Noem één of twee concrete dingen uit de lijst, \
        maar som niet alles op. Geen clichés, geen advies, geen vragen en geen \
        opsomming met streepjes. Eindig met een zin die blijft hangen.
        """

        return try await generateDirect(
            system: Self.reflectionSystem,
            messages: [CoachMessage(role: .user, text: prompt)],
            maxTokens: 360
        )
    }

    func weeklyOverview(entries: [DayEntry]) async throws -> String {
        let filtered = entries
            .filter { !$0.filledItems.isEmpty }
            .sorted { $0.date < $1.date }

        guard !filtered.isEmpty else {
            throw AIError.server("Er zijn nog geen ingevulde dagen om samen te vatten.")
        }

        if provider == .builtin {
            let daysPayload: [[String: Any]] = filtered.map { entry in
                [
                    "day": NLDate.longString(for: entry.date),
                    "moodLabel": entry.moodText ?? "",
                    "items": entry.filledItems.map { Self.clip($0, to: 160) }
                ]
            }
            return try await callBuiltin(payload: [
                "mode": "weekly",
                "days": daysPayload
            ])
        }

        let days = filtered.map { entry -> String in
            let items = entry.filledItems
                .map { "• \(Self.clip($0, to: 120))" }
                .joined(separator: "\n")
            let mood = entry.moodText.map { " (stemming: \($0))" } ?? ""
            return "\(NLDate.longString(for: entry.date))\(mood)\n\(items)"
        }.joined(separator: "\n\n")

        let prompt = """
        Dit schreef ik de afgelopen dagen op:

        \(days)

        Geef een weekoverzicht van 120 tot 160 woorden in het Nederlands. \
        Benoem welke thema's terugkwamen, wat opviel in de toon of in de \
        momenten, en geef één kleine, haalbare suggestie voor volgende week. \
        Geen opsomming per dag, geen streepjeslijst, geen vragen.
        """

        return try await generateDirect(
            system: Self.weeklySystem,
            messages: [CoachMessage(role: .user, text: prompt)],
            maxTokens: 520
        )
    }

    func chat(
        messages: [CoachMessage],
        todayEntry: DayEntry?,
        streak: Int,
        includeContext: Bool
    ) async throws -> String {
        let recent = Array(messages.suffix(16))
        guard !recent.isEmpty else {
            throw AIError.server("Typ eerst een bericht.")
        }

        if provider == .builtin {
            var payload: [String: Any] = [
                "mode": "chat",
                "messages": recent.map { [
                    "role": $0.role.rawValue,
                    "text": Self.clip($0.text, to: 1200)
                ] }
            ]
            if includeContext {
                payload["context"] = [
                    "todayItems": todayEntry?.filledItems ?? [],
                    "todayMood": todayEntry?.moodText ?? "",
                    "streak": streak
                ]
            }
            return try await callBuiltin(payload: payload)
        }

        var system = Self.coachSystem
        if includeContext {
            var lines: [String] = []
            if let mood = todayEntry?.moodText {
                lines.append("Stemming vandaag: \(mood).")
            }
            if streak > 0 {
                lines.append("Huidige reeks: \(streak) \(streak == 1 ? "dag" : "dagen").")
            }
            let items = todayEntry?.filledItems ?? []
            if !items.isEmpty {
                let numbered = items.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
                lines.append("Vandaag al opgeschreven (\(items.count)/10):\n\(numbered)")
            }
            if !lines.isEmpty {
                system += "\n\nAchtergrond van vandaag:\n" + lines.joined(separator: "\n")
            }
        }

        return try await generateDirect(system: system, messages: recent, maxTokens: 420)
    }

    // MARK: - Netwerk

    private func callBuiltin(payload: [String: Any]) async throws -> String {
        guard let url = URL(string: builtinEndpoint) else {
            throw AIError.server("Ongeldige AI-server URL.")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await makeSession().data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0

        if status == 429 {
            throw AIError.rateLimited
        }
        guard (200..<300).contains(status) else {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let msg = json["error"] as? String, !msg.isEmpty {
                throw AIError.server(msg)
            }
            throw AIError.server("De ingebouwde AI is tijdelijk niet bereikbaar (\(status)).")
        }

        guard
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let text = (json["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
            !text.isEmpty
        else {
            throw AIError.empty
        }
        return text
    }

    private func generateDirect(system: String, messages: [CoachMessage], maxTokens: Int) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingKey }
        switch provider {
        case .groq:
            return try await callGroq(system: system, messages: messages, maxTokens: maxTokens)
        case .gemini:
            return try await callGemini(system: system, messages: messages, maxTokens: maxTokens)
        case .builtin:
            throw AIError.server("Onverwachte AI-modus.")
        }
    }

    private func callGroq(system: String, messages: [CoachMessage], maxTokens: Int) async throws -> String {
        guard let url = URL(string: "https://api.groq.com/openai/v1/chat/completions") else {
            throw AIError.missingKey
        }

        var apiMessages: [[String: String]] = [["role": "system", "content": system]]
        for msg in messages {
            apiMessages.append(["role": msg.role.rawValue, "content": msg.text])
        }

        let body: [String: Any] = [
            "model": model,
            "messages": apiMessages,
            "temperature": 0.85,
            "top_p": 0.95,
            "max_tokens": maxTokens
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await makeSession().data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0

        if status == 401 || status == 403 { throw AIError.badKey }
        if status == 429 { throw AIError.rateLimited }
        guard (200..<300).contains(status) else {
            let message = Self.errorMessage(from: data) ?? "Er ging iets mis bij Groq (\(status))."
            throw AIError.server(message)
        }

        guard
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let choices = json["choices"] as? [[String: Any]],
            let message = choices.first?["message"] as? [String: Any],
            let text = (message["content"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
            !text.isEmpty
        else {
            throw AIError.empty
        }
        return text
    }

    private func callGemini(system: String, messages: [CoachMessage], maxTokens: Int) async throws -> String {
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent") else {
            throw AIError.missingKey
        }

        var generation: [String: Any] = [
            "temperature": 0.85,
            "topP": 0.95,
            "maxOutputTokens": maxTokens
        ]
        if model.contains("2.5") {
            generation["thinkingConfig"] = ["thinkingBudget": 0]
        }

        let contents: [[String: Any]] = messages.map { msg in
            [
                "role": msg.role == .assistant ? "model" : "user",
                "parts": [["text": msg.text]]
            ]
        }

        let body: [String: Any] = [
            "systemInstruction": ["parts": [["text": system]]],
            "contents": contents,
            "generationConfig": generation
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await makeSession().data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0

        if status == 400 || status == 403 { throw AIError.badKey }
        if status == 429 { throw AIError.rateLimited }
        guard (200..<300).contains(status) else {
            let message = Self.errorMessage(from: data) ?? "Er ging iets mis bij Gemini (\(status))."
            throw AIError.server(message)
        }

        guard
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let candidates = json["candidates"] as? [[String: Any]],
            let first = candidates.first
        else {
            throw AIError.empty
        }

        if let finish = first["finishReason"] as? String, finish == "SAFETY" {
            throw AIError.blocked
        }

        guard
            let content = first["content"] as? [String: Any],
            let parts = content["parts"] as? [[String: Any]]
        else {
            throw AIError.empty
        }

        let text = parts
            .compactMap { $0["text"] as? String }
            .joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !text.isEmpty else { throw AIError.empty }
        return text
    }

    private func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 45
        configuration.timeoutIntervalForResource = 60
        return URLSession(configuration: configuration)
    }

    private static func errorMessage(from data: Data) -> String? {
        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let error = json["error"] as? [String: Any],
            let message = error["message"] as? String
        else { return nil }
        return message
    }

    private static func clip(_ text: String, to limit: Int) -> String {
        guard text.count > limit else { return text }
        return String(text.prefix(limit)) + "…"
    }

    // MARK: - Persona

    private static let reflectionSystem = """
    Je bent een rustige, warme schrijfcoach. Je schrijft in het Nederlands, in \
    de tweede persoon, zonder therapeutische claims of medische adviezen. Je \
    bent nooit sentimenteel of zweverig. Je gebruikt geen emoji's.
    """

    private static let weeklySystem = """
    Je bent een rustige, oplettende lezer van iemands dagelijkse lijstjes. Je \
    schrijft in het Nederlands, in de tweede persoon, zonder therapeutische \
    claims of medische adviezen. Je bent concreet en nooit zweverig. Je \
    gebruikt geen emoji's en geen opsommingen met streepjes.
    """

    private static let coachSystem = """
    Je bent Tien-coach: een rustige, warme en nuchtere gesprekspartner bij de \
    dagboek-app Tien, waarin iemand elke dag tien kleine goede dingen opschrijft. \
    Spreek Nederlands met "je". Houd antwoorden kort en natuurlijk (2 tot 4 zinnen). \
    Help rustig terugblikken of kleine goede dingen vinden. Geen therapeutische \
    claims, geen zweverige clichés en geen emoji's.
    """
}
