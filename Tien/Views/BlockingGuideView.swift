import SwiftUI
import UIKit

struct BlockingGuideView: View {
    @Environment(\.openURL) private var openURL
    @State private var copied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                intro
                shortcutsCard
                downtimeCard
                familyControlsCard

                Button {
                    copyGuide()
                } label: {
                    Label(copied ? "Gekopieerd" : "Kopieer alle stappen", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(
                            Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Blokkade")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Eerst lezen, dan vrij.")
                .font(.system(size: 27, weight: .bold, design: .rounded))

            Text("iOS laat een app niet zomaar andere apps sluiten. Er zijn drie manieren om toch een echte drempel te maken. Kies wat bij je past.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var shortcutsCard: some View {
        guideCard(tag: "Snel · gratis", title: "Shortcuts-automatisering") {
            steps([
                "Open de Opdrachten-app (Shortcuts).",
                "Tik op Automatisering → +.",
                "Kies App → kies de app die je wilt blokkeren.",
                "Kies “Is geopend” en tik op Volgende.",
                "Kies de actie “App openen” → Tien.",
                "Zet “Vraag voor uitvoeren” uit en tik op Gereed.",
                "Herhaal dit voor elke app die je ’s ochtends wilt blokkeren."
            ])

            Text("Dit is een drempel, geen slot: je kunt de automatisering zelf weer uitzetten. Maar elke keer dat je de app opent, word je naar Tien gestuurd.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            Button {
                openURL(URL(string: "shortcuts://")!)
            } label: {
                Label("Open Opdrachten", systemImage: "arrow.up.right.square")
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.top, 2)
        }
    }

    private var downtimeCard: some View {
        guideCard(tag: "Sterk · gratis", title: "Schermtijd Downtime") {
            steps([
                "Ga naar Instellingen → Schermtijd → Downtime.",
                "Zet een aangepast schema: bijvoorbeeld 06:00–12:00.",
                "Kies “Toegestane apps”: Tien, Telefoon en eventueel Berichten.",
                "Zet “Blokkeer tijdens downtime” aan.",
                "Stel een schermtijdcode in en laat iemand anders die code kiezen of onthouden."
            ])

            Text("Dit is de sterkste gratis methode. Zonder de code kom je niet langs de blokkade. Vraag bijvoorbeeld een huisgenoot, partner of vriend om de code.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
    }

    private var familyControlsCard: some View {
        guideCard(tag: "Volledig · betaald", title: "Family Controls (zoals Duolingo)") {
            Text("Alleen met een betaald Apple Developer-account (99 dollar per jaar) en goedkeuring van Apple kan Tien zelf een shield op andere apps zetten en dat pas weghalen als je gelezen hebt.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text("De complete code en installatiehandleiding staan klaar in de map OptionalShield van het project. Je hoeft dan alleen de entitlement aan te vragen en de twee extensies toe te voegen.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
    }

    private func guideCard<Content: View>(
        tag: String,
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tag.uppercased())
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.accent)

            Text(title)
                .font(.headline)

            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }

    private func steps(_ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, text in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1).")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 20, alignment: .leading)

                    Text(text)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func copyGuide() {
        let text = """
        TIEN — ANDERE APPS BLOKKEREN

        1. SNEL (GRATIS): SHORTCUTS
        Open Opdrachten → Automatisering → + → App → kies de app → "Is geopend" → Volgende → "App openen" → Tien → "Vraag voor uitvoeren" uit → Gereed.
        Herhaal dit voor elke app.

        2. STERK (GRATIS): SCHERMTIJD DOWNTIME
        Instellingen → Schermtijd → Downtime → aangepast schema 06:00–12:00.
        Toegestane apps: Tien, Telefoon, eventueel Berichten.
        "Blokkeer tijdens downtime" aan.
        Schermtijdcode door iemand anders laten instellen.

        3. VOLLEDIG (BETAALD): FAMILY CONTROLS
        Betaald Apple Developer-account + goedkeuring van Apple nodig.
        Zie de map OptionalShield in het project.
        """
        UIPasteboard.general.string = text

        withAnimation {
            copied = true
        }
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            withAnimation {
                copied = false
            }
        }
    }
}
