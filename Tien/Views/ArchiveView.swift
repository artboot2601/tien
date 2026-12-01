import SwiftUI

struct ArchiveView: View {
    @EnvironmentObject private var store: EntryStore
    @State private var selected: DayEntry?

    var body: some View {
        NavigationStack {
            Group {
                if store.entries.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "book.closed")
                            .font(.system(size: 42))
                            .foregroundStyle(Theme.accent)

                        Text("Nog niets om te lezen")
                            .font(.title3.weight(.semibold))

                        Text("Schrijf vandaag je eerste tien dingen op.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(30)
                    .background(Color(.systemGroupedBackground))
                } else {
                    List {
                        ForEach(store.allEntriesNewestFirst) { entry in
                            Button {
                                selected = entry
                            } label: {
                                row(entry)
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(Color(.secondarySystemGroupedBackground))
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Teruglezen")
            .fullScreenCover(item: $selected) { entry in
                ReadFlowView(entry: entry, mode: .archive) {
                    selected = nil
                }
            }
        }
    }

    private func row(_ entry: DayEntry) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 2) {
                Text(NLDate.dayNumber(for: entry.date))
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.accent)
                Text(NLDate.monthShort(for: entry.date))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
            }
            .frame(width: 48)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(NLDate.relativeName(for: entry.date))
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if let mood = entry.mood, (1...5).contains(mood) {
                        Text(DayEntry.moodEmoji[mood - 1])
                            .font(.subheadline)
                    }

                    if entry.reflection?.isEmpty == false {
                        Image(systemName: "sparkles")
                            .font(.caption2)
                            .foregroundStyle(Theme.accent)
                    }
                }

                Text(entry.filledItems.first ?? "Nog leeg")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(status(entry))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(entry.readAt == nil ? Theme.accent : Color.secondary)
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.tertiary)
                .padding(.top, 4)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func status(_ entry: DayEntry) -> String {
        if Calendar.current.isDateInToday(entry.date) {
            return "\(entry.filledCount) van 10 vandaag"
        }
        if entry.readAt != nil { return "Gelezen" }
        if entry.isComplete { return "Nog niet gelezen" }
        return "\(entry.filledCount) van 10"
    }
}
