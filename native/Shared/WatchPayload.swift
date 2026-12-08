import Foundation

/// What the iPhone sends to the Watch: today's workout, ready to log.
struct WatchToday: Codable, Equatable {
    var dayTitle: String
    var isRest: Bool
    var unit: String          // "kg" or "lb"
    var restSeconds: Int
    var exercises: [WatchExercise]
    var updated: Date
    var color: String? = nil      // the workout's colour (hex), like the app
}

struct WatchExercise: Codable, Equatable, Identifiable, Hashable {
    var id: String { name }
    var name: String
    var setsPlanned: Int
    var setsDone: Int
    var targetKg: Double?     // always kg; the Watch converts for display
    var targetReps: Int?
    var lastSummary: String   // e.g. "60 kg × 10, 10, 9"
    var restSeconds: Int? = nil   // this exercise's own rest; falls back to the day's default
    var bestKg: Double? = nil     // heaviest before today, so the Watch can spot a PB
}

/// What the Watch sends back when you log a set on your wrist.
struct WatchLoggedSet: Codable {
    var exercise: String
    var kg: Double
    var reps: Int
    var at: Date
}

enum WatchKeys {
    static let today = "today"
    static let logSet = "logSet"
    static let requestToday = "requestToday"
}

enum Units {
    static let lbPerKg = 2.20462
    static func display(_ kg: Double, unit: String) -> Double { unit == "lb" ? kg * lbPerKg : kg }
    static func toKg(_ v: Double, unit: String) -> Double { unit == "lb" ? v / lbPerKg : v }
    /// Big totals such as weekly volume: "25,393".
    static func formatBig(_ v: Double) -> String { Int(v.rounded()).formatted(.number.grouping(.automatic)) }
    static func format(_ v: Double) -> String {
        let r = (v * 10).rounded() / 10
        return r.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(r)) : String(format: "%.1f", r)
    }
}
