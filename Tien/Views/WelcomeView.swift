import SwiftUI

struct WelcomeView: View {
    var onStart: () -> Void

    var body: some View {
        ZStack {
            Theme.hero.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                Spacer(minLength: 30)

                Text("Tien")
                    .font(.system(size: 78, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)

                Text("Tien kleine dingen per dag.\nDe volgende ochtend lees je ze terug.")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.72))
                    .padding(.top, 8)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 24)

                VStack(spacing: 18) {
                    step(
                        icon: "square.and.pencil",
                        title: "Schrijf",
                        text: "Elke dag 10 kleine dingen die je dag goed maakten."
                    )
                    step(
                        icon: "book.closed",
                        title: "Lees",
                        text: "De volgende ochtend lees je ze rustig terug."
                    )
                    step(
                        icon: "sun.max",
                        title: "Begin vrij",
                        text: "Pas daarna begin je aan de rest van je dag."
                    )
                }

                Spacer(minLength: 24)

                Button(action: onStart) {
                    Text("Begin")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            Theme.ink,
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                        )
                        .foregroundStyle(.white)
                }
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 28)
        }
    }

    private func step(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 19, weight: .semibold))
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.55), in: Circle())
                .foregroundStyle(Theme.ink)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink.opacity(0.68))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }
}
