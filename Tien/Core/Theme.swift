import SwiftUI

enum Theme {
    static let accent = Color(red: 0.91, green: 0.42, blue: 0.24)
    static let accentSoft = Color(red: 0.98, green: 0.86, blue: 0.78)
    static let ink = Color(red: 0.16, green: 0.14, blue: 0.24)

    static let hero = LinearGradient(
        colors: [
            Color(red: 1.00, green: 0.90, blue: 0.79),
            Color(red: 0.99, green: 0.74, blue: 0.62)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let night = LinearGradient(
        colors: [
            Color(red: 0.12, green: 0.11, blue: 0.22),
            Color(red: 0.24, green: 0.19, blue: 0.35)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
