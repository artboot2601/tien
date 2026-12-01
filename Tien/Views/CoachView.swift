import SwiftUI

struct CoachView: View {
    @EnvironmentObject private var store: EntryStore
    @EnvironmentObject private var ai: AIStore

    @State private var draft = ""
    @State private var isSending = false
    @State private var errorText: String?
    @FocusState private var inputFocused: Bool

    private let starters: [(title: String, prompt: String)] = [
        ("Help me kleine dingen vinden", "Ik weet even niet wat ik moet opschrijven. Help me 3 kleine goede dingen van vandaag te vinden."),
        ("Reflecteer op mijn dag", "Wil je rustig met me reflecteren op mijn dag en wat ik heb opgeschreven?"),
        ("Ik had een zware dag", "Ik had best een zware dag vandaag en vind het lastig om iets positiefs te zien."),
        ("Avondvraag", "Stel me één fijne vraag om mijn dag rustig af te sluiten.")
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                contextBar

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            if ai.messages.isEmpty {
                                welcomeCard
                                starterChips
                            } else {
                                ForEach(ai.messages) { message in
                                    messageBubble(message)
                                }
                            }

                            if isSending {
                                HStack(spacing: 8) {
                                    ProgressView()
                                    Text("Tien-coach denkt even mee…")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 6)
                            }

                            if let errorText {
                                Text(errorText)
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }

                            Color.clear
                                .frame(height: 4)
                                .id("bottom")
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: ai.messages.count) { _ in
                        withAnimation {
                            proxy.scrollTo("bottom", anchor: .bottom)
                        }
                    }
                    .onChange(of: isSending) { _ in
                        withAnimation {
                            proxy.scrollTo("bottom", anchor: .bottom)
                        }
                    }
                }

                composerBar
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Coach")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !ai.messages.isEmpty {
                        Button("Nieuw") {
                            ai.clearChat()
                            errorText = nil
                        }
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Klaar") { inputFocused = false }
                }
            }
        }
    }

    private var contextBar: some View {
        HStack {
            Toggle(isOn: $ai.useTodayContext) {
                Label("Gebruik lijstje van vandaag", systemImage: "sparkles")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .tint(Theme.accent)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
    }

    private var welcomeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.accent)
                Text("Tien-coach")
                    .font(.headline)
            }

            Text(welcomeText)
                .font(.body)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Theme.accent.opacity(0.10),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }

    private var welcomeText: String {
        let count = store.todayFilledCount
        if count > 0 {
            return "Hoi! Ik zie dat je vandaag al \(count) \(count == 1 ? "ding hebt" : "dingen hebt") opgeschreven. Waar wil je het even over hebben?"
        }
        return "Hoi! Vertel gerust hoe je dag ging. Als je moeite hebt om kleine goede dingen te vinden, help ik je rustig op weg."
    }

    private var starterChips: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(starters, id: \.title) { starter in
                Button {
                    Task { await send(starter.prompt) }
                } label: {
                    HStack {
                        Text(starter.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.ink)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.accent)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .disabled(isSending)
            }
        }
    }

    private func messageBubble(_ message: CoachMessage) -> some View {
        HStack {
            if message.role == .user { Spacer(minLength: 44) }

            Text(message.text)
                .font(.body)
                .lineSpacing(3)
                .foregroundStyle(message.role == .user ? Color.white : Color.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(
                    message.role == .user
                        ? AnyShapeStyle(Theme.accent)
                        : AnyShapeStyle(Color(.secondarySystemGroupedBackground)),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )

            if message.role == .assistant { Spacer(minLength: 44) }
        }
    }

    private var composerBar: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Vertel iets over je dag…", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .focused($inputFocused)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )

            Button {
                let text = draft
                Task { await send(text) }
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(canSend ? Theme.accent : Color.secondary.opacity(0.35))
            }
            .disabled(!canSend)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private var canSend: Bool {
        !isSending && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @MainActor
    private func send(_ rawText: String) async {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }
        guard let service = ai.service() else {
            errorText = "Stel eerst je AI-provider in bij Instellingen → AI."
            return
        }

        draft = ""
        errorText = nil
        isSending = true
        ai.appendMessage(CoachMessage(role: .user, text: text))

        do {
            let reply = try await service.chat(
                messages: ai.messages,
                todayEntry: store.entry(for: Date()),
                streak: store.stats().currentStreak,
                includeContext: ai.useTodayContext
            )
            ai.appendMessage(CoachMessage(role: .assistant, text: reply))
        } catch {
            ai.removeLastMessage()
            draft = text
            errorText = error.localizedDescription
        }

        isSending = false
    }
}
