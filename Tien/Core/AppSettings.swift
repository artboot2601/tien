import Foundation
import Combine

final class AppSettings: ObservableObject {
    private enum Key {
        static let gateEnabled = "settings.gateEnabled"
        static let morningStartHour = "settings.morningStartHour"
        static let morningEndHour = "settings.morningEndHour"
        static let remindersEnabled = "settings.remindersEnabled"
        static let morningReminderMinutes = "settings.morningReminderMinutes"
        static let eveningReminderMinutes = "settings.eveningReminderMinutes"
    }

    private let defaults = UserDefaults.standard
    private var isLoading = true

    @Published var gateEnabled: Bool { didSet { persist() } }
    @Published var morningStartHour: Int { didSet { persist() } }
    @Published var morningEndHour: Int { didSet { persist() } }
    @Published var remindersEnabled: Bool { didSet { persist() } }
    @Published var morningReminderMinutes: Int { didSet { persist() } }
    @Published var eveningReminderMinutes: Int { didSet { persist() } }

    init() {
        gateEnabled = defaults.object(forKey: Key.gateEnabled) as? Bool ?? true
        morningStartHour = defaults.object(forKey: Key.morningStartHour) as? Int ?? 6
        morningEndHour = defaults.object(forKey: Key.morningEndHour) as? Int ?? 12
        remindersEnabled = defaults.object(forKey: Key.remindersEnabled) as? Bool ?? false
        morningReminderMinutes = defaults.object(forKey: Key.morningReminderMinutes) as? Int ?? 8 * 60
        eveningReminderMinutes = defaults.object(forKey: Key.eveningReminderMinutes) as? Int ?? 21 * 60
        isLoading = false
    }

    var gateWindowText: String {
        String(format: "%02d:00 – %02d:00", morningStartHour, morningEndHour)
    }

    func isMorning(_ date: Date = Date()) -> Bool {
        let hour = Calendar.current.component(.hour, from: date)
        if morningStartHour <= morningEndHour {
            return hour >= morningStartHour && hour < morningEndHour
        }
        return hour >= morningStartHour || hour < morningEndHour
    }

    var morningReminderDate: Date { date(fromMinutes: morningReminderMinutes) }
    var eveningReminderDate: Date { date(fromMinutes: eveningReminderMinutes) }

    func setMorningReminder(from date: Date) {
        morningReminderMinutes = minutes(from: date)
    }

    func setEveningReminder(from date: Date) {
        eveningReminderMinutes = minutes(from: date)
    }

    private func date(fromMinutes minutes: Int) -> Date {
        let calendar = Calendar.current
        return calendar.date(
            bySettingHour: minutes / 60,
            minute: minutes % 60,
            second: 0,
            of: Date()
        ) ?? Date()
    }

    private func minutes(from date: Date) -> Int {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

    private func persist() {
        guard !isLoading else { return }
        defaults.set(gateEnabled, forKey: Key.gateEnabled)
        defaults.set(morningStartHour, forKey: Key.morningStartHour)
        defaults.set(morningEndHour, forKey: Key.morningEndHour)
        defaults.set(remindersEnabled, forKey: Key.remindersEnabled)
        defaults.set(morningReminderMinutes, forKey: Key.morningReminderMinutes)
        defaults.set(eveningReminderMinutes, forKey: Key.eveningReminderMinutes)
    }
}
