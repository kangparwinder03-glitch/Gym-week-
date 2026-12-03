import Foundation

/// Ready-made weekly plans, picked during setup and editable any time.
enum Templates {
    static let push = ["Chest press", "Incline dumbbell press", "Shoulder press machine", "Pec deck", "Lateral raises", "Tricep pushdown (rope)", "Overhead cable extension"]
    static let pull = ["Lat pulldown machine", "Seated row", "Chest-supported row machine", "Face pulls", "Reverse pec deck", "Dumbbell curl", "Hammer curl"]
    static let legs = ["Leg extension", "Leg curl", "Leg press", "Barbell squat", "Romanian deadlift", "Hip thrust", "Calf raises"]
    static let upper = ["Chest press", "Lat pulldown machine", "Shoulder press machine", "Seated row", "Lateral raises", "Tricep pushdown (rope)", "Dumbbell curl"]
    static let lower = ["Leg extension", "Leg curl", "Leg press", "Romanian deadlift", "Hip thrust", "Calf raises", "Cable crunch"]
    static let fullA = ["Leg press", "Chest press", "Lat pulldown machine", "Shoulder press machine", "Leg curl", "Seated row", "Ab crunch machine"]
    static let fullB = ["Machine squat", "Incline dumbbell press", "Chest-supported row machine", "Lateral raises", "Romanian deadlift", "Tricep pushdown (rope)", "Dumbbell curl"]
    static let glutes = ["Hip thrust", "Romanian deadlift", "Bulgarian split squat", "Hip abductor", "Cable kickback", "Leg curl", "Calf raises"]

    static func day(_ i: Int, _ title: String, _ names: [String]) -> PlanDay {
        PlanDay(id: i, title: title, isRest: false, exercises: names.compactMap { planned($0) })
    }
    static func rest(_ i: Int) -> PlanDay { PlanDay(id: i, title: "Rest", isRest: true, exercises: []) }

    static func planned(_ name: String) -> PlannedExercise? {
        guard let e = ExerciseLibrary.shared.find(name) else { return nil }
        return PlannedExercise(name: e.name, sets: e.sets, repLo: e.repLo, repHi: e.repHi)
    }

    static func plan(daysPerWeek n: Int, sex: String = "m") -> [PlanDay] {
        let lowerB = sex == "f" ? glutes : lower
        switch n {
        case ...2:
            return [day(0, "Full body A", fullA), rest(1), rest(2), day(3, "Full body B", fullB), rest(4), rest(5), rest(6)]
        case 3:
            return [day(0, "Full body A", fullA), rest(1), day(2, "Full body B", fullB), rest(3), day(4, "Full body A", fullA), rest(5), rest(6)]
        case 4:
            return [day(0, "Upper A", upper), day(1, "Lower A", lower), rest(2), day(3, "Upper B", upper), day(4, sex == "f" ? "Glutes & hams" : "Lower B", lowerB), rest(5), rest(6)]
        case 5:
            return [day(0, "Push", push), day(1, "Pull", pull), day(2, "Legs", legs), rest(3), day(4, "Upper", upper), day(5, sex == "f" ? "Glutes & hams" : "Lower", lowerB), rest(6)]
        default:
            return [day(0, "Push A", push), day(1, "Pull A", pull), day(2, "Legs A", legs), day(3, "Push B", push), day(4, "Pull B", pull), day(5, sex == "f" ? "Glutes & hams" : "Legs B", sex == "f" ? glutes : legs), rest(6)]
        }
    }
}
