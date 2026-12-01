# Optioneel: echte app-blokkade (Family Controls)

Deze map wordt **niet** meegebouwd in de gratis versie. Hij is bedoeld voor later,
als je een betaald Apple Developer-account hebt ($99/jaar) en Apple de
**Family Controls**-entitlement heeft goedgekeurd.

Dan kan Tien zelf een shield op andere apps zetten en dat pas weghalen nadat je
de lijst van gisteren hebt gelezen. Dat is dezelfde techniek die Duolingo-achtige
apps gebruiken.

## Waarom dit niet gratis kan

De Screen Time API werkt alleen met de entitlement
`com.apple.developer.family-controls`. Apple geeft die alleen uit aan leden van
het betaalde Apple Developer Program, na een aanvraag. Een gratis Apple ID kan
deze entitlement niet gebruiken. Zonder entitlement blijft de app werken, maar
kan hij geen andere apps blokkeren.

Aanvragen:

1. Word lid van het Apple Developer Program.
2. Vraag de entitlement aan via
   <https://developer.apple.com/contact/request/family-controls-distribution>.
3. Vraag hem in dezelfde aanvraag aan voor de app **en** voor elke extensie.
4. Na goedkeuring: voeg de capability **Family Controls** toe aan alle targets.

## Wat je moet toevoegen

- App Group `group.com.tien.app` op de app en alle extensies.
- Capability **Family Controls** op de app en alle extensies.
- Drie extensies:
  - Shield Configuration (`com.apple.shieldconfiguration`)
  - Device Activity Monitor (`com.apple.deviceactivity.monitor-extension`)
  - Shield Action (`com.apple.shieldaction`) — optioneel

## project.yml-aanvulling

Voeg dit toe aan `project.yml` (onder `targets:`), pas daarna
`xcodegen generate` opnieuw uit:

```yaml
  ShieldConfigExtension:
    type: app-extension
    platform: iOS
    sources:
      - path: OptionalShield/ShieldConfigExtension
    info:
      path: Support/ShieldConfigExtension-Info.plist
      properties:
        CFBundleDisplayName: Tien Shield
        NSExtension:
          NSExtensionPointIdentifier: com.apple.shieldconfiguration
          NSExtensionPrincipalClass: $(PRODUCT_MODULE_NAME).TienShieldConfiguration
    entitlements:
      path: Support/ShieldConfigExtension.entitlements
      properties:
        com.apple.developer.family-controls: true
        com.apple.security.application-groups:
          - group.com.tien.app
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.tien.app.shieldconfig

  DeviceActivityExtension:
    type: app-extension
    platform: iOS
    sources:
      - path: OptionalShield/DeviceActivityExtension
    info:
      path: Support/DeviceActivityExtension-Info.plist
      properties:
        CFBundleDisplayName: Tien Monitor
        NSExtension:
          NSExtensionPointIdentifier: com.apple.deviceactivity.monitor-extension
          NSExtensionPrincipalClass: $(PRODUCT_MODULE_NAME).TienDeviceActivityMonitor
    entitlements:
      path: Support/DeviceActivityExtension.entitlements
      properties:
        com.apple.developer.family-controls: true
        com.apple.security.application-groups:
          - group.com.tien.app
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.tien.app.deviceactivity

  ShieldActionExtension:
    type: app-extension
    platform: iOS
    sources:
      - path: OptionalShield/ShieldActionExtension
    info:
      path: Support/ShieldActionExtension-Info.plist
      properties:
        CFBundleDisplayName: Tien Shield Action
        NSExtension:
          NSExtensionPointIdentifier: com.apple.shieldaction
          NSExtensionPrincipalClass: $(PRODUCT_MODULE_NAME).TienShieldAction
    entitlements:
      path: Support/ShieldActionExtension.entitlements
      properties:
        com.apple.developer.family-controls: true
        com.apple.security.application-groups:
          - group.com.tien.app
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.tien.app.shieldaction
```

Voeg de extensies als dependency toe aan de app-target:

```yaml
    dependencies:
      - target: ShieldConfigExtension
      - target: DeviceActivityExtension
      - target: ShieldActionExtension
```

En voeg de entitlements + App Group ook toe aan de app-target:

```yaml
    entitlements:
      path: Support/Tien.entitlements
      properties:
        com.apple.developer.family-controls: true
        com.apple.security.application-groups:
          - group.com.tien.app
```

## In de app gebruiken

1. `ShieldManager.swift` toevoegen aan de app-target.
2. Een knop maken die `FamilyActivityPicker` opent:

```swift
import FamilyControls
import SwiftUI

struct AppPickerView: View {
    @StateObject private var shield = ShieldManager.shared
    @State private var isPresented = false

    var body: some View {
        Button("Kies apps") { isPresented = true }
            .familyActivityPicker(
                isPresented: $isPresented,
                selection: Binding(
                    get: { shield.selection },
                    set: { shield.saveSelection($0) }
                )
            )
    }
}
```

3. Eenmalig autorisatie vragen:

```swift
try await ShieldManager.shared.requestAuthorization()
```

4. De ochtendblokkade plannen:

```swift
import DeviceActivity

let schedule = DeviceActivitySchedule(
    intervalStart: DateComponents(hour: 6, minute: 0),
    intervalEnd: DateComponents(hour: 12, minute: 0),
    repeats: true
)
try DeviceActivityCenter().startMonitoring(
    DeviceActivityName("tien.morning"),
    during: schedule
)
```

5. Na het lezen van de lijst:

```swift
ShieldManager.shared.clearShield()
```

De Device Activity Monitor zet het shield om 06:00 aan en om 12:00 weer uit.
Leest de gebruiker eerder, dan haalt de app het shield direct weg.

## Beperkingen

- Alleen op een echt apparaat te testen, niet in de simulator.
- De Shield-knop kan zelf geen app openen. De gebruiker opent Tien vanaf het
  beginscherm; daarna verdwijnt het shield.
- Apple kan de entitlement intrekken of afwijzen. Zonder goedkeuring compileert
  de code wel, maar werkt de blokkade niet.
- Deze code is een startpunt. Test hem op je eigen toestel voordat je erop
  vertrouwt.
