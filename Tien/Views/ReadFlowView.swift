import SwiftUI
import UIKit

struct ReadFlowView: View {
    enum Mode: Equatable {
        case gate
        case archive
        case preview
    }

    let entry: DayEntry
    let mode: Mode
    var onFinish: () -> Void

    @State private var index = 0
    @State private var canAdvance = false
    @Environment(\.horizontalSizeClass) private var sizeClass

    private var items: [String] { entry.filledItems }
    private var isLast: Bool { index >= items.count - 1 }
    private var isRegular: Bool { sizeClass == .regular }

    var body: some View {
        ZStack {
            backgroundView.ignoresSafeArea()

            if items.isEmpty {
                emptyState
            } else {
                content
            }
        }
        .interactiveDismissDisabled(mode == .gate)
        .task(id: index) {
            canAdvance = false
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            if Task.isCancelled { return }
            withAnimation(.easeOut(duration: 0.2)) {
                canAdvance = true
            }
        }
    }

    @ViewBuilder
    private var backgroundView: some View {
        if mode == .gate {
            Theme.hero
        } else {
            Color(.systemGroupedBackground)
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            topBar

            Spacer(minLength: 16)

            card

            Spacer(minLength: 22)

            controls
        }
        .frame(maxWidth: isRegular ? 680 : .infinity)
        .padding(.horizontal, 24)
        .padding(.top, 10)
        .padding(.bottom, 26)
    }

    private var topBar: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(mode == .gate ? "Goedemorgen" : mode == .archive ? "Teruglezen" : "Voorbeeld")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(mode == .gate ? Theme.ink.opacity(0.62) : Color.secondary)

                HStack(spacing: 6) {
                    Text(NLDate.relativeName(for: entry.date))
                        .font(.headline)
                        .foregroundStyle(mode == .gate ? Theme.ink : Color.primary)

                    if let mood = entry.mood, (1...5).contains(mood) {
                        Text(DayEntry.moodEmoji[mood - 1])
                            .font(.subheadline)
                    }
                }
            }

            Spacer()

            if mode != .gate {
                Button {
                    onFinish()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .frame(width: 34, height: 34)
                        .background(.thinMaterial, in: Circle())
                }
                .accessibilityLabel("Sluiten")
            }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("\(index + 1) / \(items.count)")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.accent)
                .monospacedDigit()

            Text(items[index])
                .font(.system(size: isRegular ? 36 : 30, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
                .lineSpacing(5)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .animation(.easeInOut(duration: 0.2), value: index)

            if isLast, let reflection = entry.reflection, !reflection.isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 6) {
                    Label("Wat Tien terugschreef", systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.accent)

                    Text(reflection)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity)
            }

            Spacer(minLength: 0)

            if !canAdvance {
                Text("Lees rustig…")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .transition(.opacity)
            }
        }
        .padding(26)
        .frame(maxWidth: .infinity, minHeight: isRegular ? 400 : 330, alignment: .topLeading)
        .background(
            Color(.systemBackground),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous)
        )
        .shadow(color: .black.opacity(0.08), radius: 24, y: 12)
    }

    private var controls: some View {
        VStack(spacing: 12) {
            ProgressView(value: Double(index + 1), total: Double(max(items.count, 1)))
                .tint(Theme.accent)

            Button {
                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                if isLast {
                    onFinish()
                } else {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        index += 1
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Text(isLast ? (mode == .gate ? "Ik heb het gelezen" : "Klaar") : "Volgende")
                    Image(systemName: isLast ? "checkmark" : "arrow.right")
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    Theme.accent,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .foregroundStyle(.white)
                .opacity(canAdvance ? 1 : 0.45)
            }
            .disabled(!canAdvance)

            if mode == .gate && isLast {
                Text("Dit is je eigen lijst. Je hoeft niets te doen, alleen lezen.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink.opacity(0.62))
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "book.closed")
                .font(.system(size: 44))
                .foregroundStyle(Theme.accent)

            Text("Deze dag heeft nog geen woorden.")
                .font(.title3.weight(.semibold))

            Text("Schrijf vandaag je eerste tien dingen op.")
                .foregroundStyle(.secondary)

            Button("Sluiten") {
                onFinish()
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
        }
        .padding(30)
    }
}
