import Foundation
import Combine

final class EntryStore: ObservableObject {
    @Published private(set) var entries: [DayEntry] = []
    @Published private(set) var lastGateCompletedAt: Date?
    @Published private(set) var celebratedMilestones: Set<Int> = []
    @Published private(set) var lastCelebratedDay: Date?

    private struct StoreFile: Codable {
        var entries: [DayEntry]
        var lastGateCompletedAt: Date?
        var celebratedMilestones: [Int]?
        var lastCelebratedDay: Date?
    }

    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let sharedDefaults = UserDefaults(suiteName: "group.nl.tien.app")

    init() {
        let fileManager = FileManager.default
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let directory = base.appendingPathComponent("Tien", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("entries.json")

        encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        load()
    }

    // MARK: - Entries

    func entry(for date: Date) -> DayEntry? {
        let day = Calendar.current.startOfDay(for: date)
        return entries.first { Calendar.current.isDate($0.date, inSameDayAs: day) }
    }

    @discardableResult
    func ensureEntry(for date: Date) -> DayEntry {
        if let existing = entry(for: date) { return existing }
        let newEntry = DayEntry(date: date)
        entries.append(newEntry)
        entries.sort { $0.date < $1.date }
        save()
        return newEntry
    }

    func item(at index: Int, in date: Date = Date()) -> String {
        guard let entry = entry(for: date), entry.items.indices.contains(index) else { return "" }
        return entry.items[index]
    }

    func setItem(at index: Int, text: String, in date: Date = Date()) {
        guard (0..<DayEntry.itemCount).contains(index) else { return }
        let day = Calendar.current.startOfDay(for: date)

        if let existingIndex = entries.firstIndex(where: {
            Calendar.current.isDate($0.date, inSameDayAs: day)
        }) {
            entries[existingIndex].items[index] = text
        } else {
            var newEntry = DayEntry(date: day)
            newEntry.items[index] = text
            entries.append(newEntry)
            entries.sort { $0.date < $1.date }
        }
        save()
    }

    func setMood(_ mood: Int?, in date: Date = Date()) {
        let day = Calendar.current.startOfDay(for: date)
        guard let index = entries.firstIndex(where: {
            Calendar.current.isDate($0.date, inSameDayAs: day)
        }) else {
            guard let mood else { return }
            var newEntry = DayEntry(date: day)
            newEntry.mood = mood
            entries.append(newEntry)
            entries.sort { $0.date < $1.date }
            save()
            return
        }
        entries[index].mood = mood
        save()
    }

    func storeReflection(_ text: String, for entry: DayEntry) {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        entries[index].reflection = text
        save()
    }

    var todayFilledCount: Int {
        entry(for: Date())?.filledCount ?? 0
    }

    var todayIsComplete: Bool {
        entry(for: Date())?.isComplete ?? false
    }

    var allEntriesNewestFirst: [DayEntry] {
        entries.sorted { $0.date > $1.date }
    }

    // MARK: - Morning gate

    func gateEntry(settings: AppSettings, now: Date = Date()) -> DayEntry? {
        guard settings.gateEnabled, settings.isMorning(now) else { return nil }

        if let last = lastGateCompletedAt, Calendar.current.isDate(last, inSameDayAs: now) {
            return nil
        }

        let startOfToday = Calendar.current.startOfDay(for: now)
        let candidates = entries.filter {
            $0.date < startOfToday && $0.readAt == nil && !$0.filledItems.isEmpty
        }
        return candidates.max { $0.date < $1.date }
    }

    func completeGate(for entry: DayEntry, now: Date = Date()) {
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[index].readAt = now
        }
        lastGateCompletedAt = now
        save()
    }

    func deleteAll() {
        entries = []
        lastGateCompletedAt = nil
        celebratedMilestones = []
        lastCelebratedDay = nil
        save()
    }

    // MARK: - Stats

    func stats(now: Date = Date()) -> DayStats {
        let calendar = Calendar.current
        var result = DayStats()

        let completed = entries.filter { $0.isComplete }
        result.completedDays = completed.count
        result.partialDays = entries.filter { !$0.isComplete && $0.filledCount > 0 }.count
        result.hasAnyData = !entries.isEmpty

        let completedDays = Set(completed.map { calendar.startOfDay(for: $0.date) })

        // Huidige reeks: vandaag telt als hij af is, anders begint de reeks gisteren.
        var cursor = calendar.startOfDay(for: now)
        if !completedDays.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor),
                  completedDays.contains(yesterday) else {
                result.currentStreak = 0
                result.bestStreak = bestStreak(in: completedDays, calendar: calendar)
                result.averageMood = averageMood()
                result.last7 = lastSevenDays(now: now)
                return result
            }
            cursor = yesterday
        }
        while completedDays.contains(cursor) {
            result.currentStreak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }

        result.bestStreak = max(result.currentStreak, bestStreak(in: completedDays, calendar: calendar))
        result.averageMood = averageMood()
        result.last7 = lastSevenDays(now: now)
        return result
    }

    private func bestStreak(in days: Set<Date>, calendar: Calendar) -> Int {
        guard !days.isEmpty else { return 0 }
        let sorted = days.sorted()
        var best = 1
        var run = 1
        for index in 1..<sorted.count {
            let previous = sorted[index - 1]
            let current = sorted[index]
            if let expected = calendar.date(byAdding: .day, value: 1, to: previous),
               calendar.isDate(expected, inSameDayAs: current) {
                run += 1
                best = max(best, run)
            } else {
                run = 1
            }
        }
        return best
    }

    private func averageMood() -> Double? {
        let moods = entries.compactMap { $0.mood }.filter { $0 > 0 }
        guard !moods.isEmpty else { return nil }
        return Double(moods.reduce(0, +)) / Double(moods.count)
    }

    func lastSevenDays(now: Date = Date()) -> [DayStatus] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        return (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let entry = entry(for: day)
            return DayStatus(
                date: day,
                filled: entry?.filledCount ?? 0,
                complete: entry?.isComplete ?? false,
                mood: entry?.mood
            )
        }
    }

    func uncelebratedMilestone(streak: Int) -> Int? {
        guard streak > 0, !celebratedMilestones.contains(streak) else { return nil }
        return DayStats.milestones.first(where: { $0 == streak })
    }

    func markMilestoneCelebrated(_ milestone: Int) {
        celebratedMilestones.insert(milestone)
        save()
    }

    func shouldCelebrateToday(now: Date = Date()) -> Bool {
        guard todayIsComplete else { return false }
        guard let last = lastCelebratedDay else { return true }
        return !Calendar.current.isDate(last, inSameDayAs: now)
    }

    func markTodayCelebrated(now: Date = Date()) {
        lastCelebratedDay = now
        save()
    }

    // MARK: - Words

    func topWords(days: Int = 30, limit: Int = 10, now: Date = Date()) -> [(word: String, count: Int)] {
        let calendar = Calendar.current
        guard let from = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: now)) else {
            return []
        }

        var counts: [String: Int] = [:]
        for entry in entries where entry.date >= from {
            for item in entry.filledItems {
                for raw in item.lowercased().components(separatedBy: CharacterSet.letters.inverted) {
                    let word = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard word.count >= 3, !Self.stopWords.contains(word) else { continue }
                    counts[word, default: 0] += 1
                }
            }
        }

        return counts
            .filter { $0.value >= 2 }
            .sorted { lhs, rhs in
                lhs.value == rhs.value ? lhs.key < rhs.key : lhs.value > rhs.value
            }
            .prefix(limit)
            .map { (word: $0.key, count: $0.value) }
    }

    private static let stopWords: Set<String> = [
        "dat", "die", "het", "een", "en", "van", "ik", "te", "met", "voor",
        "maar", "niet", "zijn", "er", "op", "aan", "ook", "als", "dan", "nog",
        "bij", "om", "dit", "uit", "naar", "wel", "wat", "zo", "kan", "was",
        "werd", "wordt", "hij", "zij", "wij", "jij", "je", "me", "mijn", "we",
        "had", "heb", "heeft", "hebben", "waren", "ben", "bent", "is", "veel",
        "meer", "weer", "hoe", "waar", "wie", "want", "dus", "of", "in", "de",
        "door", "toen", "nu", "al", "iets", "even", "heel", "echt", "super",
        "gewoon", "keer", "dag", "vandaag", "gisteren", "morgen", "omdat",
        "niets", "geen", "wel", "kon", "kunnen", "moet", "moest", "zou",
        "haar", "hem", "hun", "ons", "onze", "deze", "dat", "die", "mij",
        "iets", "anders", "weer", "toch", "wel", "eens", "veel", "lekker"
    ]

    // MARK: - Export

    func exportMarkdown() -> String {
        var lines: [String] = ["# Tien", ""]
        for entry in allEntriesNewestFirst where !entry.filledItems.isEmpty {
            lines.append("## \(NLDate.longString(for: entry.date))")
            if let mood = entry.mood, let label = entry.moodText {
                lines.append("*Stemming: \(label) \(DayEntry.moodEmoji[max(0, min(mood - 1, 4))])*")
                lines.append("")
            }
            for (index, item) in entry.filledItems.enumerated() {
                lines.append("\(index + 1). \(item)")
            }
            lines.append("")
            if let reflection = entry.reflection, !reflection.isEmpty {
                lines.append("> \(reflection)")
                lines.append("")
            }
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Persistence

    private func load() {
        defer { publishWidgetSnapshot() }
        guard let data = try? Data(contentsOf: fileURL) else { return }
        guard let file = try? decoder.decode(StoreFile.self, from: data) else { return }
        entries = file.entries.sorted { $0.date < $1.date }
        lastGateCompletedAt = file.lastGateCompletedAt
        celebratedMilestones = Set(file.celebratedMilestones ?? [])
        lastCelebratedDay = file.lastCelebratedDay
    }

    private func save() {
        let file = StoreFile(
            entries: entries,
            lastGateCompletedAt: lastGateCompletedAt,
            celebratedMilestones: Array(celebratedMilestones).sorted(),
            lastCelebratedDay: lastCelebratedDay
        )
        guard let data = try? encoder.encode(file) else { return }
        try? data.write(to: fileURL, options: .atomic)
        publishWidgetSnapshot()
    }

    /// Kleine snapshot voor de widget. Zonder App Group (bijvoorbeeld bij een
    /// signing-profiel dat die rechten niet meeneemt) blijft dit een no-op en
    /// toont de widget "Open Tien".
    private func publishWidgetSnapshot() {
        let snapshot = stats()
        let payload: [String: Any] = [
            "streak": snapshot.currentStreak,
            "filled": todayFilledCount,
            "complete": todayIsComplete,
            "day": Calendar.current.startOfDay(for: Date())
        ]
        sharedDefaults?.set(payload, forKey: "widget.snapshot")
    }
}
