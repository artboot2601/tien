import Foundation

struct DayStatus: Identifiable {
    var id: Date { date }
    let date: Date
    let filled: Int
    let complete: Bool
    let mood: Int?
}

struct DayStats {
    var currentStreak: Int = 0
    var bestStreak: Int = 0
    var completedDays: Int = 0
    var partialDays: Int = 0
    var averageMood: Double?
    var last7: [DayStatus] = []
    var hasAnyData: Bool = false

    static let milestones = [3, 7, 14, 30, 50, 100, 200, 365]
}
