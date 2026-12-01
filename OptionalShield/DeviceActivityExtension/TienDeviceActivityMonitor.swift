import DeviceActivity
import FamilyControls
import ManagedSettings

/// Doel: Device Activity Monitor-extensie.
/// Bundel-id: com.tien.app.deviceactivity
/// NSExtensionPointIdentifier: com.apple.deviceactivity.monitor-extension
final class TienDeviceActivityMonitor: DeviceActivityMonitor {
    private let store = ManagedSettingsStore()

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        applyShieldFromStoredSelection()
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        clearShield()
    }

    private func applyShieldFromStoredSelection() {
        guard
            let data = UserDefaults(suiteName: "group.com.tien.app")?
                .data(forKey: "familyActivitySelection"),
            let selection = try? PropertyListDecoder()
                .decode(FamilyActivitySelection.self, from: data)
        else { return }

        store.shield.applications = selection.applicationTokens.isEmpty
            ? nil
            : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil
            : .specific(selection.categoryTokens)
    }

    private func clearShield() {
        store.shield.applications = nil
        store.shield.applicationCategories = nil
    }
}
