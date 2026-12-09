import Foundation

/// The built-in exercise library (200 exercises, how-to steps, 40 ready-made routines) plus your own exercises.
final class ExerciseLibrary {
    static let shared = ExerciseLibrary()

    private(set) var builtIn: [LibraryExercise] = []
    private(set) var routines: [LibraryRoutine] = []
    var custom: [LibraryExercise] = []

    var all: [LibraryExercise] { builtIn + custom }

    private struct File: Codable { var exercises: [LibraryExercise]; var routines: [LibraryRoutine] }

    private init() {
        if let url = Bundle.main.url(forResource: "library", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let f = try? JSONDecoder().decode(File.self, from: data) {
            builtIn = f.exercises
            routines = f.routines
        }
        builtIn += CardioKit.library.filter { c in !builtIn.contains { $0.name == c.name } }
    }

    func find(_ name: String) -> LibraryExercise? {
        let k = name.lowercased()
        return all.first { $0.name.lowercased() == k }
    }

    /// Info for any exercise name, even one typed in by hand.
    func info(_ name: String) -> LibraryExercise {
        find(name) ?? LibraryExercise(name: name, group: "other", primary: [], secondary: [], sets: 3, repLo: 8, repHi: 12, rest: 90, equipment: "other", steps: [])
    }

    static let groups: [(String, String)] = [
        ("chest", "Chest"), ("back", "Back"), ("shoulders", "Shoulders"), ("biceps", "Biceps"), ("triceps", "Triceps"),
        ("forearms", "Forearms"), ("quads", "Quads"), ("hams", "Hamstrings"), ("glutes", "Glutes"), ("calves", "Calves"), ("abs", "Abs"), ("cardio", "Cardio & Hyrox"), ("other", "Other")
    ]
    static func groupName(_ g: String) -> String { groups.first { $0.0 == g }?.1 ?? g.capitalized }

    static func muscleName(_ m: String) -> String {
        let names: [String: String] = [
            "frontDelt": "Front shoulders", "sideDelt": "Side shoulders", "rearDelt": "Rear shoulders", "upperChest": "Upper chest",
            "lowerBack": "Lower back", "hams": "Hamstrings", "rotator": "Rotator cuff", "lats": "Lats", "traps": "Traps",
            "rhomboids": "Mid back", "obliques": "Obliques", "serratus": "Serratus", "adductors": "Inner thighs", "shins": "Shins"
        ]
        return names[m] ?? m.capitalized
    }
}
