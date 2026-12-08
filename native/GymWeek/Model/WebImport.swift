import Foundation

/// Reads a backup file from the Gym Week website (Settings › Backup data) and turns it into the app's data:
/// your name, look, units, weekly plan with your own workouts and their colours, every logged set, and weigh-ins.
enum WebImport {
    // The website's built-in workouts and default sets/rep ranges (same tables as its code).
    static let groups: [String: (String, [String])] = [
        "chest": ("Chest & Triceps", ["Chest press", "Incline press", "Chest flies", "Tricep pushdown (rope)", "Overhead tricep extension"]),
        "back": ("Back & Biceps", ["Close-grip lat pulldown", "Wide-grip lat pulldown", "Seated row", "Rack pulls", "Standing curl", "Hammer curl"]),
        "legs": ("Legs", ["Leg press", "Machine squat", "Leg curl", "Hamstring curl", "Calf raises"]),
        "shoulders": ("Shoulders", ["Shoulder press machine", "Lateral raises", "Front raises", "Face pulls"]),
        "arms": ("Arms", ["Standing curl", "Preacher curl", "Hammer curl", "Tricep pushdown (rope)", "Tricep pushdown (bar)", "Overhead tricep extension"]),
        "push": ("Push", ["Chest press", "Incline press", "Shoulder press machine", "Lateral raises", "Tricep pushdown (rope)", "Overhead tricep extension"]),
        "pull": ("Pull", ["Wide-grip lat pulldown", "Seated row", "Close-grip lat pulldown", "Face pulls", "Standing curl", "Hammer curl"]),
        "abs": ("Abs & Core", ["Ab crunch machine", "Cable crunch", "Hanging knee raise", "Rotary torso machine"])
    ]
    static let groupColors: [String: String] = ["chest": "#e5484d", "back": "#5b87e6", "legs": "#e8a33d", "shoulders": "#9bc53d", "arms": "#d965b8",
                                                "push": "#ef7d3c", "pull": "#3fb8a8", "abs": "#3fb8a8"]
    static let planDefaults: [String: [Int]] = [
        "Chest press": [3, 6, 10], "Incline press": [2, 8, 12], "Chest flies": [2, 12, 15], "Close-grip lat pulldown": [3, 8, 12],
        "Wide-grip lat pulldown": [3, 8, 12], "Seated row": [3, 8, 12], "Rack pulls": [2, 5, 8], "Leg press": [4, 8, 12], "Machine squat": [3, 6, 10],
        "Leg curl": [2, 10, 15], "Hamstring curl": [2, 10, 15], "Calf raises": [3, 12, 20], "Shoulder press machine": [3, 6, 10], "Lateral raises": [3, 12, 20],
        "Front raises": [2, 10, 15], "Face pulls": [3, 12, 20], "Standing curl": [3, 8, 12], "Preacher curl": [2, 10, 15], "Hammer curl": [2, 10, 15],
        "Tricep pushdown (rope)": [2, 10, 15], "Tricep pushdown (bar)": [2, 8, 12], "Overhead tricep extension": [2, 10, 15],
        "Ab crunch machine": [3, 10, 15], "Cable crunch": [3, 10, 15], "Hanging knee raise": [3, 10, 15], "Rotary torso machine": [2, 12, 15]
    ]
    static let groupSets: [String: [String: Int]] = [
        "pull": ["Close-grip lat pulldown": 2, "Standing curl": 2, "Hammer curl": 2],
        "back": ["Standing curl": 2, "Hammer curl": 2],
        "chest": ["Tricep pushdown (rope)": 2, "Tricep pushdown (bar)": 2, "Overhead tricep extension": 2]
    ]

    enum Failure: Error { case notGymWeek }

    /// True if the file looks like a website backup (or the website's raw saved state).
    static func looksLikeWebsite(_ raw: Data) -> Bool {
        guard let o = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] else { return false }
        if o["app"] as? String == "gymweek" { return true }
        return o["week"] is [String: Any] && (o["history"] != nil || o["unit"] != nil)
    }

    static func convert(_ raw: Data, keeping current: AppData) throws -> AppData {
        guard let root = try JSONSerialization.jsonObject(with: raw) as? [String: Any] else { throw Failure.notGymWeek }
        guard let S = (root["data"] as? [String: Any]) ?? (root["week"] != nil ? root : nil) else { throw Failure.notGymWeek }

        var out = current
        let unit = (S["unit"] as? String) == "lb" ? "lb" : "kg"
        let toKg: (Double) -> Double = { unit == "lb" ? $0 / 2.20462 : $0 }
        let custom = S["custom"] as? [String: Any] ?? [:]
        let my = custom["my"] as? [String: [String: Any]] ?? [:]
        let cGroups = custom["groups"] as? [String: [String: Any]] ?? [:]
        let cSets = custom["sets"] as? [String: Any] ?? [:]
        let cEx = custom["ex"] as? [String: [String: Any]] ?? [:]

        // Profile
        if let n = S["displayName"] as? String, !n.isEmpty { out.profile.name = n }
        if let sx = S["sex"] as? String, ["m", "f"].contains(sx) { out.profile.sex = sx }
        out.profile.unit = unit
        if let l = S["look"] as? String, Skin.order.contains(l) { out.profile.look = l }

        // Workouts
        func name(of g: String) -> String { (my[g]?["name"] as? String) ?? groups[g]?.0 ?? g.capitalized }
        func color(of g: String) -> String? { (my[g]?["color"] as? String) ?? groupColors[g] }
        func exList(_ g: String) -> [String] {
            let base = (my[g]?["ex"] as? [String]) ?? groups[g]?.1 ?? []
            let c = cGroups[g] ?? [:]
            let remove = c["remove"] as? [String] ?? []
            return base.filter { !remove.contains($0) } + (c["add"] as? [String] ?? [])
        }
        func num(_ v: Any?) -> Int? {
            if let n = v as? NSNumber { return n.intValue }
            if let t = v as? String { return Int(t) }
            return nil
        }
        func dbl(_ v: Any?) -> Double {
            if let n = v as? NSNumber { return n.doubleValue }
            if let t = v as? String { return Double(t) ?? 0 }
            return 0
        }
        func planned(_ e: String, in g: String) -> PlannedExercise {
            let lib = ExerciseLibrary.shared.find(e)
            let d = planDefaults[e] ?? [lib?.sets ?? 3, lib?.repLo ?? 8, lib?.repHi ?? 12]
            let sets = num(cSets["\(g)|\(e)"]) ?? groupSets[g]?[e] ?? num(cEx[e]?["sets"]) ?? d[0]
            let lo = num(cEx[e]?["lo"]) ?? d[1]
            let hi = max(lo, num(cEx[e]?["hi"]) ?? d[2])
            return PlannedExercise(name: e, sets: max(1, min(10, sets)), repLo: lo, repHi: hi)
        }

        let cal = Calendar.gym
        let fmt = DateFormatter()
        fmt.calendar = cal; fmt.locale = Locale(identifier: "en_GB"); fmt.timeZone = .current; fmt.dateFormat = "yyyy-MM-dd"

        // Plan: this week's plan on the website
        if let week = S["week"] as? [String: Any], let plan = week["plan"] as? [String], plan.count == 7 {
            out.plan = plan.enumerated().map { i, g in
                if g == "rest" || exList(g).isEmpty { return PlanDay(id: i, title: "Rest", isRest: true) }
                var d = PlanDay(id: i, title: name(of: g), isRest: false, exercises: exList(g).map { planned($0, in: g) })
                d.color = color(of: g)
                return d
            }
        }

        // Every logged set, from this week and all archived weeks
        var weeks: [[String: Any]] = []
        if let w = S["week"] as? [String: Any] { weeks.append(w) }
        for h in S["history"] as? [[String: Any]] ?? [] { if let w = h["week"] as? [String: Any] { weeks.append(w) } }
        var byDay: [Date: Session] = [:]
        var seenWeeks = Set<String>()
        var names = Set<String>()
        for w in weeks {
            guard let startS = w["start"] as? String, !seenWeeks.contains(startS), let start = fmt.date(from: startS) else { continue }
            seenWeeks.insert(startS)
            let plan = w["plan"] as? [String] ?? []
            for (k, v) in w["log"] as? [String: Any] ?? [:] {
                guard let bar = k.firstIndex(of: "|"), let di = Int(k[..<bar]), let arr = v as? [[String: Any]], !arr.isEmpty else { continue }
                let ex = String(k[k.index(after: bar)...])
                let day = cal.date(byAdding: .day, value: di, to: start)!.dayStart
                var sets: [LoggedSet] = []
                for x in arr where x["c"] == nil {
                    let wv = dbl(x["w"])
                    let r = num(x["r"]) ?? 0
                    guard r > 0 else { continue }
                    let t = dbl(x["t"])
                    let at = t > 1e12 ? Date(timeIntervalSince1970: t / 1000) : day.addingTimeInterval(18 * 3600 + Double(sets.count) * 120)
                    sets.append(LoggedSet(kg: toKg(wv), reps: r, at: at))
                }
                guard !sets.isEmpty else { continue }
                names.insert(ex)
                let title = di < plan.count && plan[di] != "rest" ? name(of: plan[di]) : "Workout"
                var s = byDay[day] ?? Session(day: day, title: title, start: sets.map(\.at).min()!, end: nil)
                s.exercises.append(ExerciseLog(name: ex, sets: sets.sorted { $0.at < $1.at }))
                s.start = min(s.start, sets.map(\.at).min()!)
                byDay[day] = s
            }
        }
        let today = Date().dayStart
        for (d, var s) in byDay {
            if d < today { s.end = s.exercises.flatMap(\.sets).map(\.at).max() }
            byDay[d] = s
        }
        // keep any app sessions on days the website has nothing for
        let appOnly = current.sessions.filter { byDay[$0.day] == nil && !DemoData.requested }
        out.sessions = (Array(byDay.values) + appOnly).sorted { $0.day < $1.day }

        // Weigh-ins
        var weights: [BodyWeight] = []
        for e in S["weights"] as? [[String: Any]] ?? [] {
            guard let ds = e["date"] as? String, let d = fmt.date(from: ds) else { continue }
            let v = dbl(e["w"])
            if v > 0 { weights.append(BodyWeight(date: d, kg: toKg(v))) }
        }
        if !weights.isEmpty { out.weights = weights.sorted { $0.date < $1.date } }
        if dbl(S["goal"]) > 0 { out.profile.targetWeightKg = toKg(dbl(S["goal"])) }

        // Exercises the app doesn't know become your own exercises
        for p in out.plan { for e in p.exercises { names.insert(e.name) } }
        for n in names where ExerciseLibrary.shared.find(n) == nil && !out.customExercises.contains(where: { $0.name == n }) {
            let d = planDefaults[n] ?? [3, 8, 12]
            out.customExercises.append(LibraryExercise(name: n, group: guessGroup(n), primary: [], secondary: [], sets: d[0], repLo: d[1], repHi: d[2],
                                                       rest: 90, equipment: n.lowercased().contains("cable") ? "cable" : "machine", steps: []))
        }
        out.profile.onboarded = true
        // Food log, food targets and body measurements
        let num = { (x: Any?) -> Double in (x as? NSNumber)?.doubleValue ?? Double(x as? String ?? "") ?? 0 }
        if let F = S["food"] as? [String: Any] {
            var food: [String: [Meal]] = [:]
            for (d, v) in F {
                let meals = (v as? [[String: Any]] ?? []).map { m in
                    Meal(type: m["type"] as? String ?? "Snack", txt: m["txt"] as? String ?? "",
                         items: (m["items"] as? [[String: Any]] ?? []).map { i in
                            FoodItem(n: i["n"] as? String ?? "food", g: num(i["g"]), k: num(i["k"]), p: num(i["p"]), c: num(i["c"]), f: num(i["f"]), fi: num(i["fi"]), s: num(i["s"]))
                         },
                         at: (m["t"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) } ?? Food.date(d) ?? Date())
                }.filter { !$0.items.isEmpty }
                if !meals.isEmpty { food[d] = meals }
            }
            if !food.isEmpty { out.food = food }
        }
        if let c = S["foodCfg"] as? [String: Any] {
            out.foodCfg = FoodCfg(h: num(c["h"]) > 0 ? num(c["h"]) : out.profile.heightCm, age: num(c["age"]) > 0 ? Int(num(c["age"])) : 30,
                                  act: num(c["act"]) > 0 ? num(c["act"]) : 1.55, goal: c["goal"] as? String ?? "cut")
        }
        if let M = S["meas"] as? [[String: Any]] {
            let ms = M.compactMap { m -> MeasEntry? in
                guard let d = m["d"] as? String, let v = m["v"] as? [String: Any] else { return nil }
                var vv: [String: Double] = [:]
                for (k, x) in v where num(x) > 0 { vv[k] = num(x) }
                return vv.isEmpty ? nil : MeasEntry(d: d, v: vv)
            }
            if !ms.isEmpty { out.meas = ms.sorted { $0.d < $1.d } }
        }
        out.arena = nil   // badges you already earned on the website are counted quietly, not shown as new
        return out
    }

    static func guessGroup(_ n: String) -> String {
        let s = n.lowercased()
        let table: [(String, [String])] = [
            ("chest", ["chest", "bench", "fly", "flies", "pec", "incline", "dip"]), ("back", ["row", "pulldown", "pull-up", "pullup", "lat ", "deadlift", "rack pull"]),
            ("shoulders", ["shoulder", "lateral", "front raise", "face pull", "overhead press", "delt"]), ("biceps", ["curl"]),
            ("triceps", ["tricep", "pushdown", "skull"]), ("quads", ["squat", "leg press", "extension", "lunge"]), ("hams", ["leg curl", "hamstring", "romanian"]),
            ("glutes", ["glute", "hip thrust", "abduct"]), ("calves", ["calf"]), ("abs", ["ab ", "crunch", "core", "plank", "knee raise", "torso"])
        ]
        for (g, keys) in table where keys.contains(where: { s.contains($0) }) { return g }
        return "other"
    }
}
