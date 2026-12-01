import SwiftUI
import UIKit

struct Celebration: Identifiable {
    let id = UUID()
    let streak: Int
    let milestone: Int?
}

/// Viering na een volle lijst of een mijlpaal.
struct CelebrationView: View {
    let celebration: Celebration
    var onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var title: String {
        if let milestone = celebration.milestone {
            return "\(milestone) dagen"
        }
        return celebration.streak > 1 ? "\(celebration.streak) dagen op rij" : "Vandaag is vol"
    }

    private var subtitle: String {
        if let milestone = celebration.milestone {
            return milestoneMessage(milestone)
        }
        return "Tien kleine dingen. Morgen lees je ze terug."
    }

    var body: some View {
        ZStack {
            Theme.hero.ignoresSafeArea()

            if !reduceMotion {
                ConfettiView()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            VStack(spacing: 0) {
                Spacer(minLength: 40)

                badge

                Text(title)
                    .font(.system(size: 54, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .padding(.top, 18)

                Text(subtitle)
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.top, 10)
                    .padding(.horizontal, 8)

                Spacer(minLength: 20)

                milestonesRow

                Spacer(minLength: 24)

                Button {
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    onClose()
                } label: {
                    Text("Verder")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Theme.ink, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .foregroundStyle(.white)
                }
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 28)
            .scaleEffect(appeared ? 1 : 0.92)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                appeared = true
            }
        }
        .interactiveDismissDisabled()
    }

    private var badge: some View {
        ZStack {
            Circle()
                .fill(.white.opacity(0.6))
                .frame(width: 132, height: 132)

            Text("\(celebration.streak)")
                .font(.system(size: 62, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
                .minimumScaleFactor(0.5)

            Image(systemName: "flame.fill")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Theme.accent)
                .offset(y: 52)
        }
        .scaleEffect(appeared ? 1 : 0.7)
    }

    private var milestonesRow: some View {
        HStack(spacing: 10) {
            ForEach(DayStats.milestones, id: \.self) { milestone in
                let reached = celebration.streak >= milestone
                VStack(spacing: 4) {
                    Image(systemName: reached ? "rosette" : "circle.dashed")
                        .font(.system(size: 16, weight: .semibold))
                    Text("\(milestone)")
                        .font(.caption2.weight(.bold))
                }
                .foregroundStyle(reached ? Theme.ink : Theme.ink.opacity(0.35))
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 4)
    }

    private func milestoneMessage(_ milestone: Int) -> String {
        switch milestone {
        case 3: return "Drie dagen. Het begin is er."
        case 7: return "Een volle week. Je doet het echt."
        case 14: return "Twee weken. Dit wordt een gewoonte."
        case 30: return "Een maand. Kijk eens hoeveel je hebt."
        case 50: return "Vijftig dagen. Bijna elke dag iets moois."
        case 100: return "Honderd dagen. Dat is niet niks."
        case 200: return "Tweehonderd. Wat een verzameling."
        case 365: return "Een heel jaar. Dit is van jou."
        default: return "Weer een dag erbij."
        }
    }
}

/// Lichte confetti-animatie, volledig in SwiftUI.
private struct ConfettiView: View {
    @State private var start = Date()
    private let pieces = Piece.makeSet(count: 80)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            Canvas { context, size in
                let elapsed = timeline.date.timeIntervalSince(start)

                for piece in pieces {
                    let local = elapsed - piece.delay
                    guard local > 0 else { continue }
                    let progress = local / piece.duration
                    guard progress < 1 else { continue }

                    let x = piece.x * size.width + sin(local * 2.2 + piece.phase) * piece.sway
                    let y = -60 + progress * (size.height + 120)

                    context.drawLayer { layer in
                        layer.opacity = 1 - progress * progress
                        layer.translateBy(x: x, y: y)
                        layer.rotate(by: .degrees(piece.spin * local))

                        let rect = CGRect(
                            x: -piece.size / 2,
                            y: -piece.size / 2,
                            width: piece.size,
                            height: piece.size * 1.7
                        )
                        layer.fill(
                            Path(roundedRect: rect, cornerRadius: piece.size * 0.35),
                            with: .color(piece.color)
                        )
                    }
                }
            }
        }
    }

    private struct Piece {
        let x: CGFloat
        let size: CGFloat
        let color: Color
        let delay: Double
        let duration: Double
        let sway: CGFloat
        let spin: Double
        let phase: Double

        static func makeSet(count: Int) -> [Piece] {
            let colors: [Color] = [
                Theme.accent,
                Color(red: 0.98, green: 0.68, blue: 0.20),
                Color(red: 0.36, green: 0.72, blue: 0.62),
                Color(red: 0.93, green: 0.49, blue: 0.55),
                Color(red: 0.45, green: 0.62, blue: 0.92),
                Color(red: 0.99, green: 0.85, blue: 0.45)
            ]

            return (0..<count).map { _ in
                Piece(
                    x: CGFloat.random(in: 0.02...0.98),
                    size: CGFloat.random(in: 5...11),
                    color: colors.randomElement() ?? Theme.accent,
                    delay: Double.random(in: 0...0.7),
                    duration: Double.random(in: 2.1...3.2),
                    sway: CGFloat.random(in: 6...22),
                    spin: Double.random(in: -140...140),
                    phase: Double.random(in: 0...(2 * .pi))
                )
            }
        }
    }
}
