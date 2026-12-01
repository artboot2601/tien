import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var store: EntryStore
    @EnvironmentObject private var ai: AIStore

    @State private var showDeleteConfirm = false
    @State private var showPreview = false
    @State private var notificationsDenied = false

    @State private var keyDraft = ""
    @State private var showKeyField = false
    @State private var keyMessage: String?
    @State private var showRemoveKeyConfirm = false

    var body: some View {
        NavigationStack {
            Form {
                gateSection
                reminderSection
                aiSection
                blockingSection
                dataSection
                aboutSection
            }
            .navigationTitle("Instellingen")
            .fullScreenCover(isPresented: $showPreview) {
                ReadFlowView(entry: SampleData.entry, mode: .preview) {
                    showPreview = false
                }
            }
            .alert("Meldingen staan uit", isPresented: $notificationsDenied) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Zet meldingen aan via Instellingen → Tien → Meldingen.")
            }
            .confirmationDialog(
                "Weet je het zeker?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Wis alle lijsten en chat", role: .destructive) {
                    store.deleteAll()
                    ai.clearChat()
                }
                Button("Annuleer", role: .cancel) { }
            } message: {
                Text("Al je opgeschreven dagen worden verwijderd. Dit kan niet terug.")
            }
            .confirmationDialog(
                "API-key verwijderen?",
                isPresented: $showRemoveKeyConfirm,
                titleVisibility: .visible
            ) {
                Button("Verwijder key", role: .destructive) {
                    ai.removeKey()
                    keyMessage = nil
                }
                Button("Annuleer", role: .cancel) { }
            } message: {
                Text("De AI-functies stoppen. Je lijstjes blijven gewoon staan.")
            }
        }
    }

    private var gateSection: some View {
        Section {
            Toggle("Ochtendpoort", isOn: $settings.gateEnabled)

            if settings.gateEnabled {
                Picker("Vanaf", selection: Binding(
                    get: { settings.morningStartHour },
                    set: { newValue in
                        settings.morningStartHour = newValue
                        if settings.morningEndHour <= newValue {
                            settings.morningEndHour = min(newValue + 1, 24)
                        }
                    }
                )) {
                    ForEach(0..<24, id: \.self) { hour in
                        Text(String(format: "%02d:00", hour)).tag(hour)
                    }
                }

                Picker("Tot", selection: Binding(
                    get: { settings.morningEndHour },
                    set: { newValue in
                        settings.morningEndHour = newValue
                        if newValue <= settings.morningStartHour {
                            settings.morningStartHour = max(newValue - 1, 0)
                        }
                    }
                )) {
                    ForEach(1...24, id: \.self) { hour in
                        Text(String(format: "%02d:00", hour)).tag(hour)
                    }
                }

                Button {
                    showPreview = true
                } label: {
                    Label("Bekijk hoe het lezen werkt", systemImage: "play.circle")
                }
            }
        } header: {
            Text("Ochtendpoort")
        } footer: {
            Text("Tussen deze tijden opent de app met de lijst van gisteren. Je leest alle punten rustig door voordat je verdergaat. Daarna is de rest van de dag vrij.")
        }
    }

    private var reminderSection: some View {
        Section {
            Toggle("Herinneringen", isOn: Binding(
                get: { settings.remindersEnabled },
                set: { setReminders($0) }
            ))

            if settings.remindersEnabled {
                DatePicker("Ochtend", selection: Binding(
                    get: { settings.morningReminderDate },
                    set: { settings.setMorningReminder(from: $0) }
                ), displayedComponents: .hourAndMinute)

                DatePicker("Avond", selection: Binding(
                    get: { settings.eveningReminderDate },
                    set: { settings.setEveningReminder(from: $0) }
                ), displayedComponents: .hourAndMinute)
            }
        } header: {
            Text("Herinneringen")
        } footer: {
            Text("Twee lokale meldingen per dag. Ze werken zonder internet en zonder account.")
        }
        .onChange(of: settings.morningReminderMinutes) { _ in
            reschedule()
        }
        .onChange(of: settings.eveningReminderMinutes) { _ in
            reschedule()
        }
    }

    private var aiSection: some View {
        Section {
            Picker("AI-bron", selection: $ai.provider) {
                ForEach(AIProvider.allCases) { item in
                    Text(item.title).tag(item)
                }
            }

            if ai.provider == .builtin {
                HStack {
                    Label("Ingebouwde AI", systemImage: "sparkles")
                    Spacer()
                    Text("Direct actief")
                        .foregroundStyle(Theme.accent)
                }
            } else {
                if ai.hasKey {
                    HStack {
                        Label("Eigen \(ai.provider.shortTitle)-key", systemImage: "key.fill")
                        Spacer()
                        Text("Bewaard")
                            .foregroundStyle(.secondary)
                    }

                    if !ai.availableModels.isEmpty {
                        Picker("Model", selection: $ai.model) {
                            ForEach(ai.availableModels) { model in
                                Text(model.title).tag(model.id)
                            }
                        }
                    }

                    Button("Verwijder API-key", role: .destructive) {
                        showRemoveKeyConfirm = true
                    }
                } else {
                    if showKeyField {
                        SecureField("Plak hier je \(ai.provider.shortTitle) API-key", text: $keyDraft)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.system(.footnote, design: .monospaced))

                        Button("Bewaar key") {
                            saveKey()
                        }
                        .disabled(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        Button("Annuleer", role: .cancel) {
                            showKeyField = false
                            keyDraft = ""
                        }
                    } else {
                        Button {
                            showKeyField = true
                        } label: {
                            Label("Plak eigen \(ai.provider.shortTitle)-key", systemImage: "key")
                        }
                    }

                    if let keyMessage {
                        Text(keyMessage)
                            .font(.caption)
                            .foregroundStyle(keyMessage.hasPrefix("Bewaard") ? .green : .red)
                    }
                }

                if ai.provider == .groq {
                    Link(destination: URL(string: "https://console.groq.com/keys")!) {
                        Label("Gratis key via console.groq.com/keys", systemImage: "arrow.up.right.square")
                            .font(.subheadline)
                    }
                } else {
                    Link(destination: URL(string: "https://aistudio.google.com/app/apikey")!) {
                        Label("Gratis key via Google AI Studio", systemImage: "arrow.up.right.square")
                            .font(.subheadline)
                    }
                }
            }
        } header: {
            Text("AI-coach & reflectie")
        } footer: {
            Text("Standaard staat de ingebouwde AI aan zonder dat je een API-key nodig hebt. Je lijstjes en chat blijven alleen lokaal op je iPhone — er is geen account en geen database.")
        }
    }

    private var blockingSection: some View {
        Section {
            NavigationLink {
                BlockingGuideView()
            } label: {
                Label("Andere apps blokkeren", systemImage: "lock.shield")
            }
        } header: {
            Text("Blokkade")
        } footer: {
            Text("Zonder betaald Apple-account kan iOS apps niet hard blokkeren. In de gids staan drie manieren die wel werken.")
        }
    }

    private var dataSection: some View {
        Section("Gegevens") {
            HStack {
                Text("Dagen opgeslagen")
                Spacer()
                Text("\(store.entries.count)")
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("Dagen vol")
                Spacer()
                Text("\(store.stats().completedDays)")
                    .foregroundStyle(.secondary)
            }

            if !store.entries.isEmpty {
                ShareLink(item: store.exportMarkdown()) {
                    Label("Deel je lijsten als tekst", systemImage: "square.and.arrow.up")
                }
            }

            Button("Wis alle lijsten en chat", role: .destructive) {
                showDeleteConfirm = true
            }
        }
    }

    private var aboutSection: some View {
        Section("Over") {
            HStack {
                Text("Tien")
                Spacer()
                Text("Versie 1.2")
                    .foregroundStyle(.secondary)
            }

            Text("Je lijstjes en chatgesprekken staan alleen lokaal op je iPhone. Geen account, geen database, geen reclame.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func saveKey() {
        let trimmed = keyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if ai.saveKey(trimmed) {
            keyMessage = "Bewaard. Je kunt nu een reflectie vragen."
            keyDraft = ""
            showKeyField = false
        } else {
            keyMessage = "Bewaren lukte niet. Probeer het opnieuw."
        }
    }

    private func setReminders(_ enabled: Bool) {
        settings.remindersEnabled = enabled

        if enabled {
            Task {
                let granted = await NotificationManager.shared.requestAuthorization()
                if granted {
                    await NotificationManager.shared.refresh(settings: settings)
                } else {
                    settings.remindersEnabled = false
                    notificationsDenied = true
                }
            }
        } else {
            NotificationManager.shared.cancelAll()
        }
    }

    private func reschedule() {
        guard settings.remindersEnabled else { return }
        Task {
            await NotificationManager.shared.refresh(settings: settings)
        }
    }
}
