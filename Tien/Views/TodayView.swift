import SwiftUI
import UIKit

struct TodayView: View {
    @EnvironmentObject private var store: EntryStore
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var ai: AIStore
    @Environment(\.horizontalSizeClass) private var sizeClass

    @FocusState private var focusedIndex: Int?

    @State private var isGenerating = false
    @State private var aiError: String?

    private var isRegular: Bool { sizeClass == .regular }
    private var todayEntry: DayEntry? { store.entry(for: Date()) }

    private let prompts = [
        "Iets kleins dat je liet lachen…",
        "Een moment van rust…",
        "Iemand die je hielp…",
        "Iets lekkers dat je at…",
        "Een plek waar je graag was…",
        "Iets dat je vandaag leerde…",
        "Een geluid of geur die je blij maakte…",
        "Iets dat je zelf goed deed…",
        "Een klein avontuur…",
        "Iets waar je naar uitkijkt…"
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    progressCard
                    moodCard
                    fields
                    footer
                    if store.todayFilledCount >= 3 || (todayEntry?.reflection?.isEmpty == false) {
                        reflectionCard
                    }
                }
                .frame(maxWidth: isRegular ? 760 : .infinity)
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 40)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Vandaag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Klaar") { focusedIndex = nil }
                }
            }
            .onAppear {
                _ = store.ensureEntry(for: Date())
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(NLDate.longString(for: Date()))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(store.todayIsComplete ? "Mooi, je lijst is vol." : "Wat maakte vandaag goed?")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Text("Klein is genoeg. Een kop koffie, een appje, een streep zon.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var progressCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Theme.accent.opacity(0.14), lineWidth: 8)

                Circle()
                    .trim(from: 0, to: todayEntry?.progress ?? 0)
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.25), value: store.todayFilledCount)

                Text("\(store.todayFilledCount)")
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
            }
            .frame(width: 64, height: 64)

            VStack(alignment: .leading, spacing: 3) {
                Text(store.todayIsComplete ? "Klaar voor vandaag" : "\(store.todayFilledCount) van 10")
                    .font(.headline)

                Text(store.todayIsComplete
                     ? "Morgenochtend lees je dit terug."
                     : "Vul alle tien in. Ook de kleine dingen tellen.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }

    private var moodCard: some View {
        let current = todayEntry?.mood
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Hoe voelde vandaag?")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if let current, let label = DayEntry.moodLabels[safe: current - 1] {
                    Text(label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { value in
                    Button {
                        let newValue = current == value ? nil : value
                        store.setMood(newValue)
                        UISelectionFeedbackGenerator().selectionChanged()
                    } label: {
                        Text(DayEntry.moodEmoji[value - 1])
                            .font(.system(size: isRegular ? 30 : 26))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                (current == value ? Theme.accent.opacity(0.16) : Color.clear),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(
                                        current == value ? Theme.accent.opacity(0.55) : Color.clear,
                                        lineWidth: 1.5
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(DayEntry.moodLabels[value - 1])
                    .accessibilityValue(current == value ? "Gekozen" : "Niet gekozen")
                }
            }
        }
        .padding(14)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }

    @ViewBuilder
    private var fields: some View {
        if isRegular {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(0..<DayEntry.itemCount, id: \.self) { index in
                    field(index)
                }
            }
        } else {
            VStack(spacing: 10) {
                ForEach(0..<DayEntry.itemCount, id: \.self) { index in
                    field(index)
                }
            }
        }
    }

    private func field(_ index: Int) -> some View {
        let value = store.item(at: index)
        let filled = !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return HStack(alignment: .top, spacing: 12) {
            Text("\(index + 1)")
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(filled ? Color.white : Theme.accent)
                .frame(width: 28, height: 28)
                .background(
                    Circle().fill(filled ? Theme.accent : Theme.accent.opacity(0.12))
                )

            TextField(prompts[index], text: binding(for: index), axis: .vertical)
                .font(.body)
                .focused($focusedIndex, equals: index)
                .lineLimit(1...3)
                .submitLabel(index == DayEntry.itemCount - 1 ? .done : .next)
                .onSubmit {
                    focusedIndex = index == DayEntry.itemCount - 1 ? nil : index + 1
                }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 9) {
            if store.todayIsComplete {
                Label("Mooi gedaan. Morgen lees je deze lijst terug.", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            } else {
                Text("Tip: schrijf op wat je nu voelt, niet wat indrukwekkend klinkt.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if settings.gateEnabled {
                Text("Morgenochtend tussen \(settings.gateWindowText) moet je eerst lezen voordat je verder gaat.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.top, 4)
    }

    @ViewBuilder
    private var reflectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.accent)
                Text("Een woord terug")
                    .font(.headline)
                Spacer()
                if isGenerating { ProgressView() }
            }

            if let reflection = todayEntry?.reflection, !reflection.isEmpty {
                Text(reflection)
                    .font(.body)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let aiError {
                Text(aiError)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if ai.isReady {
                Text("Laat Tien kort en warm reageren op wat je vandaag opschreef.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Kies een AI-provider of plak een gratis key in Instellingen voor een warme reactie op je lijst.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if ai.isReady {
                Button {
                    Task { await generateReflection() }
                } label: {
                    Label(
                        (todayEntry?.reflection?.isEmpty == false) ? "Nieuwe reflectie" : "Schrijf iets terug",
                        systemImage: "wand.and.stars"
                    )
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(Theme.accent)
                }
                .disabled(isGenerating)
                .opacity(isGenerating ? 0.5 : 1)
            }
        }
        .padding(18)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }

    @MainActor
    private func generateReflection() async {
        guard let service = ai.service() else { return }
        guard let entry = store.entry(for: Date()) else { return }
        isGenerating = true
        aiError = nil
        do {
            let text = try await service.reflect(entry: entry, streak: store.stats().currentStreak)
            store.storeReflection(text, for: entry)
        } catch {
            aiError = error.localizedDescription
        }
        isGenerating = false
    }

    private func binding(for index: Int) -> Binding<String> {
        Binding(
            get: { store.item(at: index) },
            set: { store.setItem(at: index, text: $0) }
        )
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
