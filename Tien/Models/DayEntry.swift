import Foundation

struct DayEntry: Identifiable, Codable, Equatable {
    static let itemCount = 10

    var id: UUID
    var date: Date
    var items: [String]
    var createdAt: Date
    var readAt: Date?
    /// 1 = zwaar, 5 = heel goed. Nil = niet ingevuld.
    var mood: Int?
    /// Korte AI-reflectie over deze dag, alleen op verzoek gemaakt.
    var reflection: String?

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        items: [String] = [],
        createdAt: Date = Date(),
        readAt: Date? = nil,
        mood: Int? = nil,
        reflection: String? = nil
    ) {
        self.id = id
        self.date = Calendar.current.startOfDay(for: date)
        self.items = Self.normalized(items)
        self.createdAt = createdAt
        self.readAt = readAt
        self.mood = mood
        self.reflection = reflection
    }

    static func normalized(_ items: [String]) -> [String] {
        var result = Array(items.prefix(itemCount))
        while result.count < itemCount {
            result.append("")
        }
        return result
    }

    var filledItems: [String] {
        items
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var filledCount: Int { filledItems.count }
    var isComplete: Bool { filledCount == DayEntry.itemCount }
    var progress: Double { Double(filledCount) / Double(DayEntry.itemCount) }

    var moodText: String? {
        guard let mood else { return nil }
        return Self.moodLabels[safe: mood - 1]
    }

    static let moodEmoji = ["😔", "😕", "😐", "🙂", "😄"]
    static let moodLabels = ["zwaar", "matig", "oké", "goed", "heel goed"]
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

enum SampleData {
    static var entry: DayEntry {
        DayEntry(
            date: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date(),
            items: [
                "De eerste koffie, nog voor iedereen wakker was.",
                "Een appje van een oude vriend.",
                "De zon op de keukentafel.",
                "Een wandeling zonder doel.",
                "Iemand die mijn naam gebruikte.",
                "Een liedje dat precies klopte.",
                "De geur van regen op straat.",
                "Een grapje dat alleen wij snappen.",
                "Even niets hoeven.",
                "Het laatste stukje chocolade."
            ],
            mood: 4
        )
    }
}
