import ManagedSettings

/// Doel: Shield Action-extensie (optioneel).
/// Bundel-id: com.tien.app.shieldaction
/// NSExtensionPointIdentifier: com.apple.shieldaction
///
/// Een shield-extensie kan zelf geen andere app openen. De knop sluit alleen
/// het shield; daarna opent de gebruiker Tien vanaf het beginscherm.
final class TienShieldAction: ShieldActionDelegate {
    override func handle(
        action: ShieldAction,
        for application: ApplicationToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        completionHandler(.close)
    }

    override func handle(
        action: ShieldAction,
        for webDomain: WebDomainToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        completionHandler(.close)
    }
}
