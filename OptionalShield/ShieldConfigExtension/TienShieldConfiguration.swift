import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Doel: Shield Configuration-extensie.
/// Bundel-id: com.tien.app.shieldconfig
/// NSExtensionPointIdentifier: com.apple.shieldconfiguration
final class TienShieldConfiguration: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeConfiguration()
    }

    override func configuration(
        shielding application: Application,
        in category: ActivityCategory
    ) -> ShieldConfiguration {
        makeConfiguration()
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeConfiguration()
    }

    override func configuration(
        shielding webDomain: WebDomain,
        in category: ActivityCategory
    ) -> ShieldConfiguration {
        makeConfiguration()
    }

    private func makeConfiguration() -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemMaterial,
            icon: UIImage(systemName: "book.closed.fill"),
            title: ShieldConfiguration.Label(
                text: "Eerst lezen",
                color: .label
            ),
            subtitle: ShieldConfiguration.Label(
                text: "Open Tien en lees je 10 dingen van gisteren. Daarna ben je vrij.",
                color: .secondaryLabel
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: "Sluiten",
                color: .white
            ),
            primaryButtonBackgroundColor: .systemOrange
        )
    }
}
