import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()
    private let morningID = "tien.notification.morning"
    private let eveningID = "tien.notification.evening"

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    func refresh(settings: AppSettings) async {
        let notificationSettings = await center.notificationSettings()
        let status = notificationSettings.authorizationStatus
        let allowed = status == .authorized || status == .provisional || status == .ephemeral

        guard settings.remindersEnabled, allowed else {
            cancelAll()
            return
        }

        schedule(
            morningMinutes: settings.morningReminderMinutes,
            eveningMinutes: settings.eveningReminderMinutes
        )
    }

    func schedule(morningMinutes: Int, eveningMinutes: Int) {
        cancelAll()
        add(
            id: morningID,
            minutes: morningMinutes,
            title: "Goedemorgen",
            body: "Lees je 10 dingen van gisteren. Daarna ben je vrij."
        )
        add(
            id: eveningID,
            minutes: eveningMinutes,
            title: "Tien",
            body: "Schrijf de 10 kleine dingen van vandaag op."
        )
    }

    func cancelAll() {
        center.removePendingNotificationRequests(withIdentifiers: [morningID, eveningID])
    }

    private func add(id: String, minutes: Int, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        var components = DateComponents()
        components.hour = minutes / 60
        components.minute = minutes % 60

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request)
    }
}
