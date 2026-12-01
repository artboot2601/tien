import WidgetKit
import SwiftUI

struct TienSnapshot: TimelineEntry {
    let date: Date
    let streak: Int
    let filled: Int
    let complete: Bool
    let available: Bool
}

struct TienProvider: TimelineProvider {
    private let defaults = UserDefaults(suiteName: "group.nl.tien.app")

    func placeholder(in context: Context) -> TienSnapshot {
        TienSnapshot(date: Date(), streak: 0, filled: 0, complete: false, available: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (TienSnapshot) -> Void) {
        completion(read())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TienSnapshot>) -> Void) {
        let entry = read()
        let calendar = Calendar.current
        let midnight = calendar.nextDate(
            after: Date(),
            matching: DateComponents(hour: 0, minute: 0),
            matchingPolicy: .nextTime
        ) ?? Date().addingTimeInterval(3600)

        completion(Timeline(entries: [entry], policy: .after(midnight)))
    }

    private func read() -> TienSnapshot {
        guard
            let defaults,
            let snapshot = defaults.dictionary(forKey: "widget.snapshot")
        else {
            return TienSnapshot(
                date: Date(),
                streak: 0,
                filled: 0,
                complete: false,
                available: false
            )
        }

        return TienSnapshot(
            date: Date(),
            streak: snapshot["streak"] as? Int ?? 0,
            filled: snapshot["filled"] as? Int ?? 0,
            complete: snapshot["complete"] as? Bool ?? false,
            available: true
        )
    }
}

struct TienWidgetEntryView: View {
    var entry: TienProvider.Entry
    @Environment(\.widgetFamily) private var family

    private let accent = Color(red: 0.91, green: 0.42, blue: 0.24)
    private let ink = Color(red: 0.16, green: 0.14, blue: 0.24)

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(
                colors: [
                    Color(red: 1.00, green: 0.90, blue: 0.79),
                    Color(red: 0.99, green: 0.74, blue: 0.62)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text("TIEN")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                    Spacer(minLength: 0)
                    Image(systemName: "flame.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(accent)
                }
                .foregroundStyle(ink.opacity(0.75))

                Spacer(minLength: 2)

                if entry.available {
                    Text("\(entry.streak)")
                        .font(.system(size: family == .systemSmall ? 44 : 50, weight: .heavy, design: .rounded))
                        .foregroundStyle(ink)
                        .minimumScaleFactor(0.6)

                    Text(entry.streak == 1 ? "dag op rij" : "dagen op rij")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(ink.opacity(0.72))

                    if family != .systemSmall {
                        Spacer(minLength: 6)

                        ProgressView(value: Double(min(entry.filled, 10)), total: 10)
                            .tint(accent)

                        Text(entry.complete
                             ? "Vandaag is je lijst vol"
                             : "Vandaag \(entry.filled) van 10")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(ink.opacity(0.7))
                    }
                } else {
                    Text("Open Tien")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(ink)

                    Text("Dan zie je je reeks hier.")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(ink.opacity(0.7))
                        .minimumScaleFactor(0.8)
                }
            }
            .padding(14)
        }
    }
}

struct TienWidget: Widget {
    let kind: String = "TienWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TienProvider()) { entry in
            TienWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Tien")
        .description("Je dagen op rij en je voortgang van vandaag.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
