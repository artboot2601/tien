import Foundation
import FamilyControls
import ManagedSettings

/// Alleen gebruiken als je een betaald Apple Developer-account hebt en de
/// Family Controls-entitlement door Apple is goedgekeurd.
///
/// Deze klasse hoort bij de app-target (Tien), niet bij een extensie.
@MainActor
final class ShieldManager: ObservableObject {
    static let shared = ShieldManager()

    private let store = ManagedSettingsStore()
    private let defaults = UserDefaults(suiteName: "group.com.tien.app")
    private let selectionKey = "familyActivitySelection"

    @Published var selection = FamilyActivitySelection()

    private init() {
        loadSelection()
    }

    func requestAuthorization() async throws {
        try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    }

    func saveSelection(_ newValue: FamilyActivitySelection) {
        selection = newValue
        if let data = try? PropertyListEncoder().encode(newValue) {
            defaults?.set(data, forKey: selectionKey)
        }
        applyShield()
    }

    func applyShield() {
        store.shield.applications = selection.applicationTokens.isEmpty
            ? nil
            : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil
            : .specific(selection.categoryTokens)
    }

    func clearShield() {
        store.shield.applications = nil
        store.shield.applicationCategories = nil
    }

    private func loadSelection() {
        guard
            let data = defaults?.data(forKey: selectionKey),
            let decoded = try? PropertyListDecoder().decode(FamilyActivitySelection.self, from: data)
        else { return }
        selection = decoded
    }
}
