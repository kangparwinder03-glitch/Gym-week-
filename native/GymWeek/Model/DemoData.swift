import Foundation

/// Sample data used only for automated screenshots (launch with -demoData YES).
enum DemoData {
    static var requested: Bool { UserDefaults.standard.bool(forKey: "demoData") }

    static func make() -> AppData {
        var d = AppData()
        d.profile.name = UserDefaults.standard.string(forKey: "sex") == "f" ? "Priya" : "Sam"
        d.profile.sex = UserDefaults.standard.string(forKey: "sex") ?? "m"
        d.profile.onboarded = true
        d.profile.heightCm = 180
        d.plan = Templates.plan(daysPerWeek: 4)
        let today = Date().dayStart
        var weights: [BodyWeight] = []
        for k in 0..<8 { weights.append(BodyWeight(date: today.adding(days: -7 * (7 - k)), kg: 92 - Double(k) * 0.6)) }
        d.weights = weights
        d.foodCfg = FoodCfg(h: 180, age: 32, act: 1.55, goal: "cut")
        let k = Food.iso(today)
        d.food = [k: [
            Meal(type: "Breakfast", txt: "3 eggs, 2 slices of toast and a banana", items: Food.parse("3 eggs, 2 slices of toast and a banana").items),
            Meal(type: "Lunch", txt: "chicken breast 200g with rice and broccoli", items: Food.parse("chicken breast 200g with rice and broccoli").items)
        ]]
        d.meas = (0..<6).map { i in
            MeasEntry(d: Food.iso(today.adding(days: -14 * (5 - i))), v: ["waist": 94 - Double(i) * 0.8, "arms": 37 + Double(i) * 0.3, "chest": 104 + Double(i) * 0.4, "bodyfat": 22 - Double(i) * 0.5])
        }
        d.profile.targetWeightKg = 85
        // Four weeks of training on the plan's days, getting a little stronger each week.
        let start = today.weekStart.adding(days: -21)
        for w in 0..<4 {
            for day in d.plan where !day.isRest {
                let date = start.adding(days: 7 * w + day.id)
                if date >= today { continue }
                var s = Session(day: date, title: day.title, start: date.addingTimeInterval(18 * 3600))
                for (i, p) in day.exercises.enumerated() {
                    let base = 20.0 + Double(i * 7) + Double(w) * 2.5
                    var log = ExerciseLog(name: p.name)
                    for k in 0..<p.sets {
                        log.sets.append(LoggedSet(kg: base, reps: max(p.repLo, p.repHi - k - (3 - w)), at: s.start.addingTimeInterval(Double(i * 600 + k * 150))))
                    }
                    s.exercises.append(log)
                }
                s.end = s.start.addingTimeInterval(3600)
                s.savedToHealth = true
                d.sessions.append(s)
            }
        }
        return d
    }
}
