import Foundation

/// The coaching rules: next targets, personal bests, weekly volume and workout order. Everything runs on the phone.
enum Coach {

    /// Estimated one-rep max (Epley).
    static func e1rm(_ kg: Double, _ reps: Int) -> Double { reps <= 1 ? kg : kg * (1 + Double(reps) / 30) }

    /// The most recent finished or earlier session that has this exercise, before the given day.
    static func lastLog(_ exercise: String, before day: Date, sessions: [Session]) -> (Session, ExerciseLog)? {
        sessions
            .filter { $0.day < day.dayStart }
            .sorted { $0.day > $1.day }
            .lazy
            .compactMap { s in s.exercises.first(where: { $0.name == exercise && !$0.sets.isEmpty }).map { (s, $0) } }
            .first
    }

    struct Target: Equatable {
        var kg: Double
        var reps: Int
        var why: String
    }

    /// Double progression: hit the top of the rep range on every set, then add weight.
    static func nextTarget(_ exercise: String, plannedSets: Int, repLo: Int, repHi: Int, on day: Date, sessions: [Session], unit: String) -> Target? {
        guard let log = lastLog(exercise, before: day, sessions: sessions)?.1 else { return nil }
        let info = ExerciseLibrary.shared.info(exercise)
        let work = log.sets
        let topKg = work.map(\.kg).max() ?? 0
        let atTop = work.filter { $0.kg == topKg }
        let bestReps = atTop.map(\.reps).max() ?? 0
        let allHitTop = atTop.count >= min(plannedSets, max(1, work.count)) && atTop.allSatisfy { $0.reps >= repHi }
        let fmt = { (kg: Double) in "\(Units.format(Units.display(kg, unit: unit))) \(unit)" }

        if isDeload(day) {
            let inc = max(info.increment, 1)
            let kg = topKg > 0 ? max(inc, ((topKg * 0.9) / inc).rounded() * inc) : 0
            return Target(kg: kg, reps: max(1, repLo - 2), why: "Deload week: half the sets, about 10% lighter, and stop 3–4 reps short of failure.")
        }
        if info.increment == 0 {
            let r = bestReps + 1
            return Target(kg: topKg, reps: r, why: "Last time your best set was \(bestReps) reps. Go for \(r).")
        }
        if allHitTop {
            let inc = unit == "lb" ? (info.increment >= 5 ? 10 / Units.lbPerKg : 5 / Units.lbPerKg) : info.increment
            let next = topKg + inc
            return Target(kg: next, reps: repLo, why: "You hit \(repHi) reps on every set at \(fmt(topKg)). Time to go up.")
        }
        let r = min(repHi, max(repLo, bestReps + 1))
        return Target(kg: topKg, reps: r, why: "Stay at \(fmt(topKg)) and beat \(bestReps) reps. Add weight once every set hits \(repHi).")
    }

    /// Heaviest weight ever, and best estimated max, for an exercise.
    static func bests(_ exercise: String, sessions: [Session], excludingDay: Date? = nil) -> (kg: Double, e1rm: Double, reps: Int)? {
        let sets = sessions
            .filter { excludingDay == nil || $0.day != excludingDay!.dayStart }
            .flatMap { $0.exercises.filter { $0.name == exercise }.flatMap(\.sets) }
        guard !sets.isEmpty else { return nil }
        let kg = sets.map(\.kg).max() ?? 0
        let repsAtMax = sets.filter { $0.kg == kg }.map(\.reps).max() ?? 0
        let e = sets.map { e1rm($0.kg, $0.reps) }.max() ?? 0
        return (kg, e, repsAtMax)
    }

    static func checkPB(exercise: String, kg: Double, reps: Int, sessions: [Session], unit: String) -> Celebration? {
        guard kg > 0, reps > 0, let b = bests(exercise, sessions: sessions) else { return nil }
        let fmt = { (v: Double) in "\(Units.format(Units.display(v, unit: unit))) \(unit)" }
        if kg > b.kg {
            return Celebration(exercise: exercise, headline: "New heaviest weight", detail: "\(fmt(kg)) × \(reps), beating \(fmt(b.kg))")
        }
        if kg == b.kg && reps > b.reps {
            return Celebration(exercise: exercise, headline: "Rep record", detail: "\(fmt(kg)) for \(reps) reps, beating \(b.reps)")
        }
        let e = e1rm(kg, reps)
        if e > b.e1rm * 1.01 {
            return Celebration(exercise: exercise, headline: "New strength best", detail: "Estimated max \(fmt(e)), up from \(fmt(b.e1rm))")
        }
        return nil
    }

    // MARK: Weekly volume

    /// Which muscle group each helper muscle belongs to.
    static let muscleGroup: [String: String] = [
        "chest": "chest", "upperChest": "chest", "serratus": "chest",
        "lats": "back", "traps": "back", "rhomboids": "back", "lowerBack": "back",
        "frontDelt": "shoulders", "sideDelt": "shoulders", "rearDelt": "shoulders", "rotator": "shoulders",
        "biceps": "biceps", "triceps": "triceps", "forearms": "forearms",
        "quads": "quads", "hams": "hams", "glutes": "glutes", "adductors": "glutes",
        "calves": "calves", "shins": "calves", "abs": "abs", "obliques": "abs"
    ]

    /// Hard sets per muscle group this week: the exercise's own group counts 1 per set,
    /// each other group it uses as a helper counts half.
    static func weeklySets(sessions: [Session], weekOf date: Date = Date()) -> [(group: String, sets: Double)] {
        let start = date.weekStart, end = start.adding(days: 7)
        var totals: [String: Double] = [:]
        for s in sessions where s.day >= start && s.day < end {
            for e in s.exercises {
                let info = ExerciseLibrary.shared.info(e.name)
                let n = Double(e.sets.count)
                totals[info.group, default: 0] += n
                var helperGroups = Set<String>()
                for m in info.secondary {
                    if let g = muscleGroup[m] { helperGroups.insert(g) }
                    else if ExerciseLibrary.groups.contains(where: { $0.0 == m }) { helperGroups.insert(m) }
                }
                helperGroups.remove(info.group)
                for g in helperGroups { totals[g, default: 0] += n * 0.5 }
            }
        }
        var out: [(group: String, sets: Double)] = []
        for g in ExerciseLibrary.groups where g.0 != "other" && g.0 != "cardio" { out.append((group: g.0, sets: totals[g.0] ?? 0)) }
        return out
    }

    static func volumeAdvice(_ sets: Double) -> String {
        switch sets {
        case 0: return "Not trained yet"
        case ..<6: return "Light"
        case ..<10: return "Maintaining"
        case ...20: return "Growth zone"
        default: return "A lot. Watch recovery"
        }
    }

    // MARK: Streak

    /// Weeks in a row with at least one workout, counting this week if it has one.
    static func weekStreak(sessions: [Session]) -> Int {
        let weeks = Set(sessions.filter { $0.setCount > 0 }.map { $0.day.weekStart })
        var w = Date().weekStart
        if !weeks.contains(w) { w = w.adding(days: -7) }
        var n = 0
        while weeks.contains(w) { n += 1; w = w.adding(days: -7) }
        return n
    }

    // MARK: Smart order

    struct OrderedItem: Identifiable {
        var id: UUID { exercise.id }
        var exercise: PlannedExercise
        var reason: String
    }

    private static let warmUps: [String: [String]] = [
        "knees": ["Leg extension", "Single-leg extension"],
        "hams": ["Leg curl", "Hamstring curl", "Standing leg curl"],
        "shoulders": ["Face pulls", "Reverse pec deck", "Cable rear delt fly", "External rotation", "Rear delt dumbbell fly"],
        "chest": ["Pec deck", "Cable crossover", "Chest flies"],
        "back": ["Straight-arm pulldown"],
        "glutes": ["Glute bridge", "Hip abductor", "Banded glute bridge"]
    ]
    private static let finishers: Set<String> = ["calves", "abs", "forearms"]

    /// Puts a day's exercises in a sensible order and says why each one sits where it does.
    static func smartOrder(_ list: [PlannedExercise], style: OrderStyle) -> [OrderedItem] {
        var warm: [OrderedItem] = [], machines: [OrderedItem] = [], free: [OrderedItem] = [], iso: [OrderedItem] = [], last: [OrderedItem] = []
        var warmedRegions = Set<String>()
        let compoundCount = list.filter { ExerciseLibrary.shared.info($0.name).isCompound }.count

        for p in list {
            let e = ExerciseLibrary.shared.info(p.name)
            if finishers.contains(e.group) {
                last.append(.init(exercise: p, reason: "Small muscles last, so they don't tire you out for the big lifts."))
                continue
            }
            if e.isCompound {
                if e.isFreeWeight || e.equipment == "bodyweight" {
                    free.append(.init(exercise: p, reason: style == .jointFriendly
                        ? "Free-weight lift once your joints and muscles are warm."
                        : "Hardest lift first, while you're freshest."))
                } else {
                    machines.append(.init(exercise: p, reason: style == .jointFriendly
                        ? "Stable machine press or pull: the first heavy work."
                        : "Machine compound after the free weights, still fresh enough to push hard."))
                }
                continue
            }
            if style == .jointFriendly, compoundCount > 0,
               let region = warmUps.first(where: { $0.value.contains(e.name) })?.key, !warmedRegions.contains(region) {
                warmedRegions.insert(region)
                let what = ["knees": "knees", "hams": "hamstrings and knees", "shoulders": "shoulders", "chest": "chest and shoulders", "back": "lats and shoulders", "glutes": "hips and glutes"][region] ?? region
                warm.append(.init(exercise: p, reason: "Go light: warms up your \(what) before the heavy lifts."))
                continue
            }
            iso.append(.init(exercise: p, reason: "Isolation work after the big lifts, when the muscle is already warm."))
        }
        let bySize: (OrderedItem, OrderedItem) -> Bool = {
            ExerciseLibrary.shared.info($0.exercise.name).secondary.count > ExerciseLibrary.shared.info($1.exercise.name).secondary.count
        }
        machines.sort(by: bySize); free.sort(by: bySize)
        return style == .jointFriendly ? warm + machines + free + iso + last : free + machines + iso + last
    }
}
