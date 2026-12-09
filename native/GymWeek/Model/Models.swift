import Foundation

// MARK: - Library (built in, loaded from library.json)

struct LibraryExercise: Codable, Identifiable, Hashable {
    var id: String { name }
    var name: String
    var group: String          // chest, back, shoulders, biceps, triceps, forearms, quads, hams, glutes, calves, abs
    var primary: [String]
    var secondary: [String]
    var sets: Int
    var repLo: Int
    var repHi: Int
    var rest: Int              // seconds
    var equipment: String      // machine, cable, barbell, dumbbell, smith, bodyweight, other
    var steps: [String]
    /// Set for your own exercises; built-in ones work it out from their helper muscles.
    var compound: Bool? = nil

    var isCompound: Bool { compound ?? (secondary.count >= 2) }
    var isFreeWeight: Bool { ["barbell", "dumbbell", "smith"].contains(equipment) }
    /// The smallest sensible weight jump for this kind of equipment, in kg.
    var increment: Double {
        switch equipment {
        case "barbell", "smith": return 2.5
        case "dumbbell": return 2
        case "bodyweight": return 0
        default: return 5
        }
    }
}

struct LibraryRoutine: Codable, Identifiable, Hashable {
    var id: String
    var area: String
    var title: String
    var level: String
    var about: String
    var items: [RoutineItem]
}

struct RoutineItem: Codable, Hashable {
    var name: String
    var sets: Int
}

// MARK: - Your data

struct LoggedSet: Codable, Identifiable, Hashable {
    var id = UUID()
    var kg: Double
    var reps: Int
    var at: Date = Date()
    var fromWatch: Bool = false
    var k: String? = nil          // set type: "d" drop set, "f" to failure (nil = working set)
    var c: CardioEntry? = nil     // a cardio or Hyrox entry instead of weight × reps
}

struct ExerciseLog: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var sets: [LoggedSet] = []
    var warm: [LoggedSet]? = nil  // warm-up sets: never count towards PBs, volume or the coach
}

struct Session: Codable, Identifiable, Hashable {
    var id = UUID()
    var day: Date                 // start of the calendar day
    var title: String
    var start: Date
    var end: Date?
    var exercises: [ExerciseLog] = []
    var savedToHealth = false

    var setCount: Int { exercises.reduce(0) { $0 + $1.sets.count } }
    var volumeKg: Double { exercises.reduce(0) { $0 + $1.sets.reduce(0) { $0 + $1.kg * Double($1.reps) } } }
    var isFinished: Bool { end != nil }
}

struct PlannedExercise: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var sets: Int
    var repLo: Int
    var repHi: Int
}

struct PlanDay: Codable, Identifiable, Hashable {
    var id: Int                   // 0 = Monday … 6 = Sunday
    var title: String
    var isRest: Bool
    var exercises: [PlannedExercise] = []
    var color: String? = nil      // the workout's colour, like the website's (hex)
}

struct BodyWeight: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
    var kg: Double
    var waist: Double? = nil      // cm, optional
}

enum Goal: String, Codable, CaseIterable, Identifiable {
    case muscle, strength, fatLoss, fitness
    var id: String { rawValue }
    var label: String {
        switch self {
        case .muscle: return "Build muscle"
        case .strength: return "Get stronger"
        case .fatLoss: return "Lose fat, keep muscle"
        case .fitness: return "General fitness"
        }
    }
}

enum OrderStyle: String, Codable, CaseIterable, Identifiable {
    case jointFriendly, strengthFirst
    var id: String { rawValue }
    var label: String { self == .jointFriendly ? "Joint-friendly" : "Strength first" }
    var about: String {
        self == .jointFriendly
        ? "Light isolation moves first to warm up the joints, then machines, then free weights, then small muscles."
        : "Heavy free-weight lifts first while you're fresh, then machines, then isolation work."
    }
}

struct Profile: Codable, Hashable {
    var name = ""
    var sex = "m"                 // "m" or "f"
    var heightCm: Double = 175
    var birthYear: Int = 1995
    var unit = "kg"               // "kg" or "lb"
    var goal: Goal = .muscle
    var restSeconds = 120
    var healthOn = false
    var onboarded = false
    var orderStyle: OrderStyle = .jointFriendly
    var targetWeightKg: Double? = nil
    var look: String? = nil       // the chosen look; nil means Normal
}

struct AppData: Codable {
    var version = 1
    var profile = Profile()
    var plan: [PlanDay] = Templates.plan(daysPerWeek: 4)
    var sessions: [Session] = []
    var weights: [BodyWeight] = []
    var customExercises: [LibraryExercise] = []
    var coach: CoachState? = nil
    var arena: ArenaState? = nil
    var food: [String: [Meal]]? = nil      // by day, yyyy-MM-dd
    var foodCfg: FoodCfg? = nil
    var meas: [MeasEntry]? = nil
    var today: [String: TodayMods]? = nil         // today-only swaps and extras, by day (yyyy-MM-dd)
    var supersets: [String: [[String]]]? = nil    // pairs of exercises, by workout name
    var walk: [String: WalkLog]? = nil            // incline treadmill, by day
    var walkGoal: Int? = nil                      // weekly walking goal in minutes
    var plateau: [String: PlateauPlan]? = nil     // 2-week plateau breakers, by exercise
    var gear: Gear? = nil                         // your gym's machines: real weight steps
    var exSteps: [String: Double]? = nil          // a weight step set for one machine
    var notes: [String: String]? = nil            // a note on an exercise
    var dist: String? = nil                       // "km" or "mi" (default mi, like the website)
    var journeys: [Journey]? = nil
    var jyActive: String? = nil
    var jyHideLejog: Bool? = nil
    var photos: [ProgressPhoto]? = nil            // progress photos (the pictures are files in the app's folder)
}

struct TodayMods: Codable, Hashable {
    var sw: [String: String] = [:]      // original → replacement, today only
    var add: [String] = []              // extra exercises, today only
    var pk: [String: [String]] = [:]    // add-on packs switched on today
}

struct CardioEntry: Codable, Hashable {
    var min: Double? = nil, km: Double? = nil, m: Double? = nil, cal: Double? = nil
    var lvl: Double? = nil, reps: Double? = nil, kg: Double? = nil, fl: Double? = nil
}

struct WalkLog: Codable, Hashable {
    var min: Double
    var kmh: Double? = nil
    var inc: Double? = nil
}

struct PlateauPlan: Codable, Hashable {
    var type: String        // "heavy" or "reset"
    var w: Double
    var lo: Int, hi: Int, sets: Int
    var start: Date         // week it started
    var base: Double
    var baseR: Int
}

struct Gear: Codable, Hashable {
    var brand = "matrix"
    var stack = 5.0, add = 2.5, cable = 2.5, db = 2.0, plate = 1.25
}

// MARK: - Dates

extension Calendar {
    static var gym: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2      // weeks start on Monday
        c.locale = Locale.current
        return c
    }
}

extension Date {
    var dayStart: Date { Calendar.gym.startOfDay(for: self) }
    /// 0 = Monday … 6 = Sunday
    var weekdayIndex: Int { (Calendar.gym.component(.weekday, from: self) + 5) % 7 }
    var weekStart: Date { Calendar.gym.date(byAdding: .day, value: -weekdayIndex, to: dayStart)! }
    func adding(days: Int) -> Date { Calendar.gym.date(byAdding: .day, value: days, to: self)! }
}

let dayNamesShort = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
let dayNamesLong = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
