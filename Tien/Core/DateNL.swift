import Foundation

enum NLDate {
    private static func makeFormatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "nl_NL")
        formatter.calendar = Calendar.current
        formatter.timeZone = .current
        formatter.dateFormat = format
        return formatter
    }

    private static let long = makeFormatter("EEEE d MMMM")
    private static let longWithYear = makeFormatter("EEEE d MMMM yyyy")

    static func longString(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.component(.year, from: date) == calendar.component(.year, from: Date()) {
            return long.string(from: date).capitalizedFirst
        }
        return longWithYear.string(from: date).capitalizedFirst
    }

    static func relativeName(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Vandaag" }
        if calendar.isDateInYesterday(date) { return "Gisteren" }
        return longString(for: date)
    }

    static func monthShort(for date: Date) -> String {
        makeFormatter("MMM").string(from: date)
    }

    static func dayNumber(for date: Date) -> String {
        "\(Calendar.current.component(.day, from: date))"
    }

    static func weekdayLetter(for date: Date) -> String {
        String(makeFormatter("EEE").string(from: date).prefix(2))
    }
}

extension String {
    var capitalizedFirst: String {
        guard let first else { return self }
        return first.uppercased() + String(dropFirst())
    }
}
