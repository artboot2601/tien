import SwiftUI
import Charts

struct InsightsView: View {
    @EnvironmentObject private var store: EntryStore
    @EnvironmentObject private var ai: AIStore

    @State private var weeklyText: String?
    @State private var isGenerating = false
    @State private var errorText: String?

    private var stats: DayStats { store.stats() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    streakCard
                    weekCard
                    moodSection
                    wordsSection
                    weeklyAISection
                    milestonesSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 36)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Inzicht")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Reeks

    private var streakCard: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Theme.accent.opacity(0.12))
                    .frame(width: 74, height: 74)

                Image(systemName: "flame.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Theme.accent)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(streakTitle)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Text(streakSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    private var streakTitle: String {
        if stats.currentStreak == 0 {
            return stats.completedDays == 0 ? "Nog geen reeks" : "Reeks gestart"
        }
        return "\(stats.currentStreak) \(stats.currentStreak == 1 ? "dag" : "dagen")"
    }

    private var streakSubtitle: String {
        if stats.currentStreak == 0 {
            return "Vul vandaag alle tien in en je reeks begint."
        }
        if store.todayIsComplete {
            return "Vandaag is binnen. Beste reeks: \(stats.bestStreak) dagen."
        }
        return "Nog niet klaar vandaag. Beste reeks: \(stats.bestStreak) dagen."
    }

    // MARK: - Weekstrip

    private var weekCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Deze week")
                .font(.headline)

            HStack(spacing: 8) {
                ForEach(stats.last7) { day in
                    VStack(spacing: 6) {
                        Text(NLDate.weekdayLetter(for: day.date))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)

                        ZStack {
                            Circle()
                                .fill(day.complete ? Theme.accent : Theme.accent.opacity(0.10))

                            Circle()
                                .trim(from: 0, to: Double(day.filled) / Double(DayEntry.itemCount))
                                .stroke(
                                    day.complete ? Color.clear : Theme.accent.opacity(0.55),
                                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))

                            if day.complete {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(.white)
                            } else if let mood = day.mood {
                                Text(DayEntry.moodEmoji[max(0, min(mood - 1, 4))])
                                    .font(.system(size: 13))
                            }
                        }
                        .frame(width: 34, height: 34)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(18)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    // MARK: - Stemming

    private var moodEntries: [DayEntry] {
        let calendar = Calendar.current
        guard let from = calendar.date(byAdding: .day, value: -30, to: Date()) else { return [] }
        return store.entries
            .filter { $0.date >= from && ($0.mood ?? 0) > 0 }
            .sorted { $0.date < $1.date }
    }

    @ViewBuilder
    private var moodSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Stemming")
                    .font(.headline)
                Spacer()
                if let average = stats.averageMood {
                    Text(String(format: "gem. %.1f", average))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            if moodEntries.count < 2 {
                Text("Kies elke dag hoe je je voelt. Na een paar dagen zie je hier je lijn.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                Chart(moodEntries) { entry in
                    LineMark(
                        x: .value("Dag", entry.date),
                        y: .value("Stemming", entry.mood ?? 0)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Theme.accent)

                    PointMark(
                        x: .value("Dag", entry.date),
                        y: .value("Stemming", entry.mood ?? 0)
                    )
                    .foregroundStyle(Theme.accent)
                }
                .chartYScale(domain: 0.5...5.5)
                .chartYAxis {
                    AxisMarks(values: [1, 3, 5]) { value in
                        AxisValueLabel {
                            if let number = value.as(Int.self) {
                                Text(DayEntry.moodEmoji[max(0, min(number - 1, 4))])
                            }
                        }
                        AxisGridLine()
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                        AxisGridLine()
                    }
                }
                .frame(height: 180)
            }
        }
        .padding(18)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    // MARK: - Woorden

    @ViewBuilder
    private var wordsSection: some View {
        let words = store.topWords(days: 30, limit: 12)
        if !words.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Wat je vaak opschreef")
                    .font(.headline)

                FlowLayout(spacing: 8) {
                    ForEach(words, id: \.word) { item in
                        Text("\(item.word) · \(item.count)")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Theme.accent.opacity(0.10), in: Capsule())
                            .foregroundStyle(Theme.ink)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
        }
    }

    // MARK: - AI

    @ViewBuilder
    private var weeklyAISection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.accent)
                Text("Weekoverzicht")
                    .font(.headline)
                Spacer()
                if isGenerating {
                    ProgressView()
                }
            }

            if let weeklyText {
                Text(weeklyText)
                    .font(.body)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let errorText {
                Text(errorText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if !ai.isReady {
                Text("Kies een AI-provider in Instellingen om hier een warm overzicht van je week te vragen.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Laat de AI je week samenvatten: thema's, wat opviel, en één kleine tip.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if ai.isReady {
                Button {
                    Task { await generateWeekly() }
                } label: {
                    Label(weeklyText == nil ? "Maak weekoverzicht" : "Nieuw weekoverzicht", systemImage: "wand.and.stars")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(Theme.accent)
                }
                .disabled(isGenerating || store.entries.isEmpty)
                .opacity(isGenerating || store.entries.isEmpty ? 0.5 : 1)

                Text("Alleen de lijstjes van de afgelopen 7 dagen worden gebruikt voor de samenvatting. Er is geen database.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    @MainActor
    private func generateWeekly() async {
        guard let service = ai.service() else { return }
        isGenerating = true
        errorText = nil
        do {
            let calendar = Calendar.current
            let from = calendar.date(byAdding: .day, value: -7, to: Date()) ?? Date()
            let recent = store.entries.filter { $0.date >= from }
            weeklyText = try await service.weeklyOverview(entries: recent)
        } catch {
            errorText = error.localizedDescription
        }
        isGenerating = false
    }

    // MARK: - Mijlpalen

    private var milestonesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Mijlpalen")
                .font(.headline)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 14) {
                ForEach(DayStats.milestones, id: \.self) { milestone in
                    let reached = stats.currentStreak >= milestone || stats.bestStreak >= milestone
                    VStack(spacing: 6) {
                        Image(systemName: reached ? "rosette" : "circle.dashed")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(reached ? Theme.accent : Color.secondary.opacity(0.4))

                        Text("\(milestone)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(reached ? Color.primary : Color.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(18)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }
}

/// Eenvoudige wrap-layout voor de woordenlijst.
private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
