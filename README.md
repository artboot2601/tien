# Tien — 10 kleine dingen per dag

Een echte iPhone-app (SwiftUI, geen web-app) die je elke dag 10 kleine dingen
laat opschrijven. De volgende ochtend moet je die lijst eerst rustig lezen.
Daarna is je dag vrij.

Deze map is een **zelfstandig project**. Je kunt hem als losse repository op
GitHub zetten, gratis laten bouwen door GitHub Actions en met Sideloadly op je
iPhone installeren — zonder Mac en zonder betaald Apple-account.

---

## 1. Wat de app doet

- **Schrijven** — 10 invulvelden per dag, met Nederlandse voorbeelden. Alles
  wordt direct lokaal opgeslagen.
- **Stemming** — kies per dag 1 tot 5 hoe je je voelde; in "Inzicht" zie je je
  lijn over de afgelopen maand.
- **Lezen** — de volgende ochtend opent de app met een leesmodus: kaart voor
  kaart, met een korte leestijd per kaart. Je kunt niet doorspoelen.
- **Ochtendpoort** — standaard tussen 06:00 en 12:00. Na het lezen van de lijst
  van gisteren is de poort de rest van de dag open.
- **Reeksen** — dagen op rij tellen mee, met confetti en mijlpalen bij 3, 7, 14,
  30, 50, 100, 200 en 365 dagen.
- **Inzicht** — weekoverzicht, stemminggrafiek, terugkerende woorden en
  mijlpalen.
- **Widget** — kleine widget met je reeks en je voortgang van vandaag (op de
  `widget`-tak; pas samen met de rest als hij op jouw toestel werkt).
- **Slimme reflectie (optioneel)** — met een gratis Gemini-key schrijft Tien een
  korte, warme reactie op je lijst of op je week. Zonder key werkt alles gewoon.
- **Herinneringen** — lokale meldingen in de ochtend en avond.
- **Teruglezen** — alle eerdere dagen blijven bewaard, ook je stemming en
  eventuele reflectie.
- **Delen** — exporteer al je lijsten als tekst, bijvoorbeeld als extra backup.
- **Blokkade-hulp** — uitleg en knoppen om andere apps tegen te houden.

Alles werkt offline, tenzij je zelf een AI-reflectie aanvraagt. Geen account,
geen server, geen tracking.

---

## 2. Eerlijk: wat kan wel en niet zonder Mac/abonnement?

iOS laat een app **niet** zomaar andere apps blokkeren. Daar is de Screen Time
API voor nodig, met de entitlement `com.apple.developer.family-controls`.
Apple geeft die alleen aan betaalde developer-accounts, na goedkeuring.

| Manier | Kosten | Hoe sterk? |
|---|---|---|
| **Shortcuts-automatisering** | gratis | Drempel: opent Tien zodra je een geblokkeerde app opent. Zelf uit te zetten. |
| **Schermtijd → Downtime** | gratis | Sterk: apps echt op slot tijdens je ochtend. De code kan bij iemand anders liggen. |
| **Family Controls (shield)** | $99/jaar | Volledig, zoals Duolingo. App zet zelf een shield en haalt het pas weg na lezen. |

De app is zo gebouwd dat de derde optie later kan worden aangezet. De code staat
klaar in `OptionalShield/`.

> De gratis blokkades staan **los van de app**: iOS geeft geen informatie terug
> aan Tien of je gelezen hebt. De app-poort opent direct na het lezen; een
> Downtime-blokkade loopt door tot het einde van je ingestelde ochtendvenster.

---

## 3. Wat je nodig hebt

- Een iPhone (iOS 16 of nieuwer; iOS 26 werkt ook). De app werkt ook op iPad
  (iOS 16+), met een breed scherm en twee kolommen. Op een heel oude iPad met
  iOS 12 of 15 lukt het niet.
- Een Windows-pc met een USB-kabel.
- Een **gratis** Apple ID (gebruik het liefst een aparte, niet je hoofdaccount).
- Een gratis GitHub-account.
- [Sideloadly](https://sideloadly.io/) op Windows.
- De webversies van [iTunes](https://www.apple.com/itunes/download/win64) en
  [iCloud](https://support.apple.com/en-us/106372) voor Windows.
  **Verwijder eerst de Microsoft Store-versies** als je die hebt.

Een gratis Apple ID geeft je:

- 7 dagen per installatie (daarna opnieuw ondertekenen),
- maximaal 3 gesideloade apps,
- maximaal 10 nieuwe App IDs per week.

Een betaald account geeft 1 jaar en geen app-limiet.

---

## 4. Stap 1 — project naar GitHub

De map `ios/Tien` is de root van je app-project. Kopieer hem eerst ergens anders
naar toe, bijvoorbeeld `C:\Users\art\Documents\Tien`, zodat je niet in de
CustomOS-repository zit te werken.

### Optie A: met git (snelst)

1. Maak op GitHub een **leeg** repository aan, bijvoorbeeld `tien`.
   Voeg geen README of .gitignore toe.
2. Open PowerShell in de gekopieerde map en voer uit:

```powershell
git init -b main
git add .
git commit -m "Tien app"
git remote add origin https://github.com/JOUWNAAM/tien.git
git push -u origin main
```

### Optie B: met GitHub Desktop

1. Installeer [GitHub Desktop](https://desktop.github.com/) en log in.
2. File → Add local repository → kies de gekopieerde `Tien`-map.
3. Klik op de link om er een repository van te maken.
4. Klik rechtsboven op **Publish repository**.
5. Kies **Public** als je geen Actions-minuten wilt verbruiken (mag ook private).

> Let op: de workflow staat in `.github/workflows/`. Die map moet écht in de
> root van de repository staan, niet in een submap.

### Optie C: de hele CustomOS-repo pushen

Heb je deze map nog in `CustomOS/ios/Tien` staan en wil je de hele repo pushen?
Dat kan ook. Er staat dan een tweede workflow in de root:
`.github/workflows/build-tien-ipa.yml`. Die bouwt de app vanuit `ios/Tien` en
levert hetzelfde artefact `Tien-ipa` op. Je hoeft dan niets te verplaatsen —
alleen pushen naar GitHub. De map `ios/Tien/.github/workflows/` doet in dat
geval niets, want GitHub leest alleen `/.github/workflows/` in de root.

---

## 5. Stap 2 — gratis bouwen via GitHub Actions

Zodra je pusht, start de workflow **Build Tien IPA** automatisch.

1. Open je repository op GitHub.
2. Ga naar het tabblad **Actions**.
3. Klik links op **Build Tien IPA** en daarna op de nieuwste run.
4. Wacht ongeveer 3–6 minuten.
5. Scroll naar beneden naar **Artifacts** en download **Tien-ipa**.
6. Pak de gedownloade zip uit. Daar zit `Tien.ipa` in.

De workflow gebruikt `macos-26` met Xcode 26 en bouwt een **ongesigneerde** IPA.
Sideloadly ondertekent hem daarna met jouw eigen Apple ID.

Kosten: bij een **public** repository is dit gratis. Bij private repositories
kost een macOS-run 10× de normale minuten; met 2.000 gratis minuten per maand
kun je ongeveer 200 macOS-minuten bouwen. Dat is ruim genoeg voor een paar builds.

### Zelf een nieuwe build maken

- Push een wijziging, of
- ga naar **Actions → Build Tien IPA → Run workflow**.

---

## 6. Stap 3 — op je iPhone zetten met Sideloadly

1. Installeer eerst de **webversie** van iTunes en iCloud (geen Microsoft
   Store-versie). Herstart daarna je pc.
2. Download Sideloadly van <https://sideloadly.io/> en installeer het.
3. Sluit je iPhone met een kabel aan, ontgrendel hem en tik op **Vertrouw**.
4. Sleep `Tien.ipa` in het Sideloadly-venster.
5. Vul je Apple ID in en klik op **Start**. Vul je wachtwoord en de
   2FA-code in als daarom wordt gevraagd.
6. Wacht tot het icoon **Tien** op je beginscherm staat.
7. Op de iPhone: **Instellingen → Privacy en beveiliging → Ontwikkelaarsmodus**
   → aan → herstart. (Deze optie verschijnt meistal pas nadat je één keer hebt
   geprobeerd de app te openen.)
8. Opnieuw: **Instellingen → Algemeen → VPN en apparaatbeheer** → tik op je
   Apple ID → **Vertrouw**.
9. Open Tien.

### Elke 7 dagen verlengen

Een gratis Apple ID ondertekent maar 7 dagen. Sideloadly heeft een
**auto-refresh**-functie: zolang je pc aan staat, Sideloadly draait en je iPhone
op hetzelfde Wi-Fi zit, wordt de app op tijd opnieuw ondertekend.

Lukt dat niet? Laad dezelfde `Tien.ipa` opnieuw in Sideloadly, gebruik
**dezelfde Apple ID** en **dezelfde bundle-id**, en installeer overheen.
Verwijder de app niet: dan ben je je lijsten kwijt.

---

## 7. Stap 4 — blokkade instellen

In de app: **Instellingen → Andere apps blokkeren**. Daar staan dezelfde
stappen, plus knoppen.

### Snel (gratis): Shortcuts

1. Open **Opdrachten** (Shortcuts).
2. **Automatisering → + → App**.
3. Kies bijvoorbeeld Instagram.
4. Kies **Is geopend** → **Volgende**.
5. Actie **App openen** → **Tien**.
6. Zet **Vraag voor uitvoeren** uit → **Gereed**.
7. Herhaal dit voor elke app.

Elke keer dat je die app opent, springt Tien naar voren. Het is een drempel,
geen slot — je kunt de automatisering zelf uitzetten.

### Sterk (gratis): Schermtijd Downtime

1. **Instellingen → Schermtijd → Downtime**.
2. Kies **Aangepast schema**: bijvoorbeeld 06:00–12:00.
3. **Toegestane apps**: Tien, Telefoon, eventueel Berichten.
4. Zet **Blokkeer tijdens downtime** aan.
5. Stel een schermtijdcode in en laat iemand anders die code kiezen of onthouden.

Dit is de sterkste gratis blokkade. Zonder de code kom je er niet langs.

### Volledig (betaald): Family Controls

Alleen met een betaald Apple Developer-account en goedkeuring van Apple. Zie
[`OptionalShield/README.md`](OptionalShield/README.md). Dan kan Tien zelf een
shield plaatsen en pas weghalen nadat je gelezen hebt.

---

## 8. Slimme reflectie (gratis AI)

De AI is **optioneel**. Zonder key doet de app alles hierboven ook; alleen de
warme reactie en het weekoverzicht ontbreken. Er staat geen key in de code of de
repo — je plakt hem zelf op je toestel.

1. Ga naar [Google AI Studio](https://aistudio.google.com/app/apikey) en log in
   met een Google-account.
2. Klik op **Create API key** en kopieer de key.
3. Open Tien → **Instellingen → Slimme reflectie (AI)** → **Zet een gratis
   Gemini-key**, plak de key en klik op **Bewaar key**.
4. Kies eventueel een model: **Gemini 2.5 Flash** (snel) of **Flash Lite**
   (zuiniger met je gratis limiet).

Daarna staat er onder je volledige lijst een knop **Schrijf iets terug**. In
**Inzicht** staat **Maak weekoverzicht**. Alleen als je op zo'n knop drukt,
verstuurt de app tekst naar Google:

- Reflectie: alleen de tien dingen van die ene dag.
- Weekoverzicht: de lijstjes van de afgelopen 7 dagen.
- De key zelf gaat mee als header in het verzoek en wordt nergens opgeslagen
  behalve in de Keychain van je toestel (`ThisDeviceOnly`, dus niet in iCloud).

De gratis tier is ruim voldoende voor een paar verzoeken per dag. Krijg je een
melding over de limiet, wacht dan een paar minuten. Je kunt de key op elk moment
verwijderen via **Instellingen → Verwijder API-key**; je lijstjes blijven dan
gewoon staan.

> Schrijf geen wachtwoorden of andere gevoelige dingen in je lijstjes als je de
> AI gebruikt. Google verwerkt de tekst van je verzoek volgens eigen voorwaarden.

---

## 9. Hoe de app werkt

- **Vandaag** — schrijf 10 dingen. De voortgangsring telt mee. Je hoeft niet
  meteen alle tien in te vullen; de tekst wordt bij elke toets opgeslagen.
- **Ochtendpoort** — tussen de ingestelde uren opent de app automatisch met de
  nieuwste ongelezen lijst van vóór vandaag. Je tikt kaart voor kaart verder;
  per kaart moet je ongeveer 1,6 seconde lezen voordat **Volgende** actief wordt.
- **Na de laatste kaart** — tik op **Ik heb het gelezen**. De poort gaat open en
  blijft vandaag dicht. Morgenochtend begint het opnieuw.
- **Teruglezen** — alle eerdere dagen, ook dagen die je hebt overgeslagen.
- **Instellingen** — venster, herinneringen, voorbeeld van de leesmodus, alles
  wissen.

Standaard: poort 06:00–12:00, ochtendmelding 08:00, avondmelding 21:00.

---

## 10. Aanpassen

| Wat | Waar |
|---|---|
| App-naam op het beginscherm | `project.yml` → `CFBundleDisplayName` |
| Bundle-id (aanbevolen: maak hem uniek) | `project.yml` → `PRODUCT_BUNDLE_IDENTIFIER` |
| Poorttijden | in de app, of standaard in `Tien/Core/AppSettings.swift` |
| Nederlandse teksten | in `Tien/Views/` |
| Icoon | `Tien/Assets.xcassets/AppIcon.appiconset/AppIcon.png` (1024×1024) |
| Icoon opnieuw maken | `powershell -ExecutionPolicy Bypass -File tools/make-icon.ps1` |

Als je de bundle-id wijzigt: gebruik bij het opnieuw installeren dezelfde nieuwe
id, anders ziet iOS het als een andere app en ben je je gegevens kwijt.

---

## 11. Op een Mac (als je er later een hebt)

```bash
brew install xcodegen
cd Tien
xcodegen generate
open Tien.xcodeproj
```

Kies in Xcode je eigen team bij **Signing & Capabilities**, sluit je iPhone aan
en druk op Run. Met een gratis Apple ID werkt dat ook (7 dagen), met een betaald
account 1 jaar.

---

## 12. Problemen oplossen

**De app opent niet / “Untrusted Developer”.**
Vertrouw je Apple ID bij Instellingen → Algemeen → VPN en apparaatbeheer. Zet
Ontwikkelaarsmodus aan en herstart.

**“Unable to install” of ondertekenen mislukt.**
Meestal is de bundle-id al in gebruik of heb je deze week te veel App IDs
gebruikt. Maak de bundle-id unieker in `project.yml`, push opnieuw en download
een nieuwe IPA.

**Na 7 dagen stopt de app.**
Opnieuw ondertekenen met dezelfde Apple ID en bundle-id. Niet verwijderen.

**GitHub Actions faalt.**
Open de run en bekijk de log. Controleer of `project.yml` en de map `Tien/` in
de root van de repository staan. Push je de hele CustomOS-repo, gebruik dan de
workflow in de root (`.github/workflows/build-tien-ipa.yml`); die zet zelf
`ios/Tien` als werkmap. De workflow heeft `macos-26` nodig; die is sinds 2026
algemeen beschikbaar.

**Geen zin in GitHub.**
Je kunt het project ook op een gehuurde cloud-Mac openen (bijvoorbeeld
MacinCloud) en daar met Xcode bouwen. Je hebt dan alsnog Sideloadly of Xcode
nodig om de app op je toestel te zetten.

---

## 13. Bestanden

```
Tien/
├── project.yml                 XcodeGen-projectdefinitie
├── .github/workflows/
│   └── build-ipa.yml           gratis macOS-build → Tien.ipa
├── Tien/
│   ├── TienApp.swift
│   ├── Models/DayEntry.swift
│   ├── Core/
│   │   ├── AppSettings.swift
│   │   ├── EntryStore.swift
│   │   ├── NotificationManager.swift
│   │   ├── Theme.swift
│   │   └── DateNL.swift
│   ├── Views/
│   │   ├── RootView.swift
│   │   ├── WelcomeView.swift
│   │   ├── TodayView.swift
│   │   ├── ArchiveView.swift
│   │   ├── ReadFlowView.swift
│   │   ├── SettingsView.swift
│   │   └── BlockingGuideView.swift
│   └── Assets.xcassets/
├── OptionalShield/             latere, echte blokkade (betaald account)
└── tools/make-icon.ps1
```

## 14. Widget

Deze tak voegt een WidgetKit-widget toe (klein en middelgroot). De app schrijft
een snapshot met je reeks en je voortgang naar een gedeelde opslag
(`group.nl.tien.app`). De widget leest alleen daaruit en start geen netwerk.

Zo werkt het:

1. Installeer de IPA van de `widget`-tak met Sideloadly.
2. Open Tien één keer (widgets verschijnen pas na het openen van de app).
3. Houd op je beginscherm lang ergens een lege plek aan → **Bewerken** →
   **Widget toevoegen** → **Tien** → kies klein of middelgroot.
4. Tik op de widget om Tien te openen.

> Let op: een widget is een tweede app-onderdeel met een eigen App ID en de
> gedeelde opslag heeft een App Group-recht. Bij gratis signing kan Sideloadly
> dat recht soms niet meenemen. Lukt de installatie niet, of blijft de widget
> "Open Tien" tonen, gebruik dan de gewone `main`-IPA. Je lijstjes blijven
> bewaard zolang je dezelfde bundle-id gebruikt.

---

## 15. Privacy

De app schrijft alleen naar `Application Support/Tien/entries.json` op je eigen
iPhone. Er is geen netwerkverbinding, geen account en geen analytics. Als je de
app verwijdert, verdwijnen je lijsten.
