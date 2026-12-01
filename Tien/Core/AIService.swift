import Foundation

/// Praat rechtstreeks met de Gemini API vanaf het toestel.
/// Er is geen eigen server: de key en de teksten gaan alleen naar Google.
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
                return "Er is nog geen API-key ingesteld."
            case .badKey:
                return "De API-key werkt niet. Controleer hem in Instellingen → Slimme reflectie."
            case .rateLimited:
                return "De gratis limiet is even bereikt. Probeer het over een paar minuten opnieuw."
            case .blocked:
                return "Het antwoord werd tegengehouden. Probeer het nog eens met andere woorden."
            case .server(let message):
                return message
            case .empty:
                return "Er kwam geen antwoord terug. Probeer het nog eens."
            }
        }
    }

    let apiKey: String
    let model: String

    // MARK: - Publiek

    func reflect(entry: DayEntry, streak: Int) async throws -> String {
        let items = entry.filledItems.enumerated()
            .map { "\($0.offset + 1). \($0.element)" }
            .joined(separator: "\n")
        let mood = entry.moodText.map { "Mijn stemming vandaag: \($0)." } ?? ""

        let prompt = """
        Hier zijn tien dingen die ik vandaag opschreef:

        \(items)

        \(mood)

        Schrijf een warme reflectie van 60 tot 90 woorden in het Nederlands. \
        Spreek me aan met "je". Noem één of twee concrete dingen uit de lijst, \
        maar som niet alles op. Geen clichés, geen advies, geen vragen en geen \
        opsomming met streepjes. Eindig met een zin die blijft hangen.
        """

        return try await generate(
            system: Self.reflectionSystem,
            prompt: prompt,
            maxTokens: 400
        )
    }

    func weeklyOverview(entries: [DayEntry]) async throws -> String {
        let days = entries
            .filter { !$0.filledItems.isEmpty }
            .sorted { $0.date < $1.date }
            .map { entry -> String in
                let items = entry.filledItems
                    .map { "• \(Self.clip($0, to: 120))" }
                    .joined(separator: "\n")
                let mood = entry.moodText.map { " (stemming: \($0))" } ?? ""
                return "\(NLDate.longString(for: entry.date))\(mood)\n\(items)"
            }
            .joined(separator: "\n\n")

        let prompt = """
        Dit schreef ik de afgelopen dagen op:

        \(days)

        Geef een weekoverzicht van 120 tot 160 woorden in het Nederlands. \
        Benoem welke thema's terugkwamen, wat opviel in de toon of in de \
        momenten, en geef één kleine, haalbare suggestie voor volgende week. \
        Geen opsomming per dag, geen streepjeslijst, geen vragen. Als er weinig \
        dagen zijn, zeg dat dan vriendelijk en benoem wat er wél staat.
        """

        return try await generate(
            system: Self.weeklySystem,
            prompt: prompt,
            maxTokens: 600
        )
    }

    // MARK: - Netwerk

    private func generate(system: String, prompt: String, maxTokens: Int) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingKey }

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

        let body: [String: Any] = [
            "systemInstruction": ["parts": [["text": system]]],
            "contents": [["role": "user", "parts": [["text": prompt]]]],
            "generationConfig": generation,
            "safetySettings": [
                ["category": "HARM_CATEGORY_HARASSMENT", "threshold": "BLOCK_ONLY_HIGH"],
                ["category": "HARM_CATEGORY_HATE_SPEECH", "threshold": "BLOCK_ONLY_HIGH"],
                ["category": "HARM_CATEGORY_SEXUALLY_EXPLICIT", "threshold": "BLOCK_ONLY_HIGH"],
                ["category": "HARM_CATEGORY_DANGEROUS_CONTENT", "threshold": "BLOCK_ONLY_HIGH"]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 45
        configuration.timeoutIntervalForResource = 60
        let session = URLSession(configuration: configuration)

        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0

        if status == 400 || status == 403 {
            throw AIError.badKey
        }
        if status == 429 {
            throw AIError.rateLimited
        }
        guard (200..<300).contains(status) else {
            let message = Self.errorMessage(from: data) ?? "Er ging iets mis bij de AI (\(status))."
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
}
