import Foundation
import SwiftUI

// MARK: - Workout-tab features from the website: today-only swaps and extras, supersets, set types, undo,
// finish early, session timing, cardio & Hyrox, walking, plateau breaker, smart rep ranges, your gym's machines, add-on packs.

// MARK: Cardio & Hyrox machines (same list as the website)

enum CardioKit {
    struct Machine { let name: String; let main: [String]; let help: [String]; let kit: String; let fields: [String]; let icon: String; let tip: String; let def: CardioEntry }
    static let all: [Machine] = [
        Machine(name: "Rowing machine", main: ["lats", "quads"], help: ["glutes", "hams", "biceps"], kit: "cardio", fields: ["min", "m", "cal"], icon: "figure.rower", tip: "Push with the legs, then lean back and pull. Watch the pace per 500 m.", def: CardioEntry()),
        Machine(name: "Exercise bike", main: ["quads", "glutes"], help: ["hams", "calves"], kit: "cardio", fields: ["min", "km", "cal", "lvl"], icon: "figure.indoor.cycle", tip: "Steady ride or intervals. Low impact on the knees.", def: CardioEntry()),
        Machine(name: "Spin bike", main: ["quads", "glutes"], help: ["hams", "calves"], kit: "cardio", fields: ["min", "km", "cal"], icon: "figure.indoor.cycle", tip: "Higher cadence and standing climbs.", def: CardioEntry()),
        Machine(name: "Assault bike", main: ["quads", "glutes"], help: ["triceps", "lats", "frontDelt"], kit: "cardio", fields: ["min", "cal", "km"], icon: "figure.indoor.cycle", tip: "Air bike: arms and legs together. Brutal for intervals.", def: CardioEntry()),
        Machine(name: "Cross trainer", main: ["quads", "glutes"], help: ["hams", "frontDelt", "triceps"], kit: "cardio", fields: ["min", "km", "cal", "lvl"], icon: "figure.elliptical", tip: "Also called the elliptical. Full body, easy on the joints.", def: CardioEntry()),
        Machine(name: "Treadmill run", main: ["quads", "calves"], help: ["hams", "glutes"], kit: "cardio", fields: ["min", "km", "cal"], icon: "figure.run", tip: "Steady run or speed intervals.", def: CardioEntry()),
        Machine(name: "Curved treadmill", main: ["hams", "glutes"], help: ["quads", "calves"], kit: "cardio", fields: ["min", "km", "cal"], icon: "figure.run", tip: "Self-powered. The faster you run, the faster it goes.", def: CardioEntry()),
        Machine(name: "SkiErg", main: ["lats", "triceps"], help: ["abs", "quads", "frontDelt"], kit: "cardio", fields: ["min", "m", "cal"], icon: "figure.skiing.crosscountry", tip: "Pull down hard and hinge at the hips. Hyrox station 1.", def: CardioEntry()),
        Machine(name: "Stair climber", main: ["glutes", "quads"], help: ["calves", "hams"], kit: "cardio", fields: ["min", "fl", "cal", "lvl"], icon: "figure.stair.stepper", tip: "Stand tall and don't lean on the rails.", def: CardioEntry()),
        Machine(name: "Arm bike", main: ["frontDelt", "triceps"], help: ["biceps", "lats"], kit: "cardio", fields: ["min", "cal", "lvl"], icon: "figure.hand.cycling", tip: "Upper-body ergometer. Good for leg-day rest or injuries.", def: CardioEntry()),
        Machine(name: "VersaClimber", main: ["quads", "lats"], help: ["glutes", "frontDelt", "calves"], kit: "cardio", fields: ["min", "cal"], icon: "figure.climbing", tip: "Climbing machine. Short, hard efforts.", def: CardioEntry()),
        Machine(name: "Sled push", main: ["quads", "glutes"], help: ["calves", "triceps", "chest"], kit: "hyrox", fields: ["m", "kg", "min"], icon: "figure.strengthtraining.functional", tip: "Low hips, arms locked, short fast steps.", def: CardioEntry(m: 50)),
        Machine(name: "Sled pull", main: ["hams", "lats"], help: ["glutes", "biceps", "forearms"], kit: "hyrox", fields: ["m", "kg", "min"], icon: "figure.strengthtraining.functional", tip: "Sit back and pull hand over hand.", def: CardioEntry(m: 50)),
        Machine(name: "Burpee broad jumps", main: ["quads", "chest"], help: ["glutes", "triceps", "abs"], kit: "hyrox", fields: ["m", "min"], icon: "figure.jumprope", tip: "Burpee, then jump forward as far as you can.", def: CardioEntry(m: 80)),
        Machine(name: "Hyrox farmers carry", main: ["forearms", "traps"], help: ["glutes", "abs", "quads"], kit: "hyrox", fields: ["m", "kg", "min"], icon: "figure.walk", tip: "Tall chest, quick steps, don't set them down.", def: CardioEntry(m: 200)),
        Machine(name: "Sandbag lunges", main: ["quads", "glutes"], help: ["hams", "abs"], kit: "hyrox", fields: ["m", "kg", "min"], icon: "figure.lunges", tip: "Bag on your shoulders, back knee touches down every rep.", def: CardioEntry(m: 100)),
        Machine(name: "Wall balls", main: ["quads", "frontDelt"], help: ["glutes", "triceps", "abs"], kit: "hyrox", fields: ["reps", "kg", "min"], icon: "basketball.fill", tip: "Squat deep, drive up and throw to the target.", def: CardioEntry(reps: 100)),
        Machine(name: "Hyrox run", main: ["quads", "calves"], help: ["hams", "glutes"], kit: "hyrox", fields: ["km", "min"], icon: "figure.run", tip: "1 km run between each Hyrox station.", def: CardioEntry(km: 1)),
        Machine(name: "Outdoor run", main: ["quads", "calves"], help: ["hams", "glutes"], kit: "other", fields: ["min", "km", "cal"], icon: "figure.run", tip: "Road, park or track.", def: CardioEntry()),
        Machine(name: "Outdoor cycle", main: ["quads", "glutes"], help: ["calves", "hams"], kit: "other", fields: ["min", "km", "cal"], icon: "figure.outdoor.cycle", tip: "Road or mountain bike.", def: CardioEntry()),
        Machine(name: "Walk / hike", main: ["glutes", "calves"], help: ["quads", "hams"], kit: "other", fields: ["min", "km", "cal"], icon: "figure.hiking", tip: "Brisk walks count. Hills count double in your legs.", def: CardioEntry()),
        Machine(name: "Swimming", main: ["lats", "frontDelt"], help: ["triceps", "quads", "abs"], kit: "other", fields: ["min", "m", "cal"], icon: "figure.pool.swim", tip: "Lengths, laps or open water.", def: CardioEntry()),
        Machine(name: "Jump rope", main: ["calves"], help: ["quads", "forearms", "frontDelt"], kit: "bodyweight", fields: ["min", "reps", "cal"], icon: "figure.jumprope", tip: "Light on the balls of your feet.", def: CardioEntry()),
        Machine(name: "Battle ropes", main: ["frontDelt", "forearms"], help: ["abs", "biceps", "quads"], kit: "other", fields: ["min", "cal"], icon: "figure.mixed.cardio", tip: "Waves, slams or circles in short bursts.", def: CardioEntry()),
        Machine(name: "Burpees", main: ["chest", "quads"], help: ["triceps", "abs", "glutes"], kit: "bodyweight", fields: ["reps", "min"], icon: "figure.cross.training", tip: "Chest to floor, jump at the top.", def: CardioEntry()),
        Machine(name: "Box jumps", main: ["quads", "glutes"], help: ["calves", "hams"], kit: "other", fields: ["reps", "min"], icon: "figure.jumprope", tip: "Land soft, step down.", def: CardioEntry()),
        Machine(name: "HIIT circuit", main: ["quads", "abs"], help: ["glutes", "chest", "calves"], kit: "other", fields: ["min", "cal"], icon: "figure.highintensity.intervaltraining", tip: "Any timed circuit or class.", def: CardioEntry())
    ]
    static func machine(_ name: String) -> Machine? { all.first { $0.name == name } }
    static func isCardio(_ name: String) -> Bool { machine(name) != nil }

    static var library: [LibraryExercise] {
        all.map { LibraryExercise(name: $0.name, group: "cardio", primary: $0.main, secondary: $0.help, sets: 1, repLo: 1, repHi: 1, rest: 60, equipment: $0.kit == "hyrox" ? "hyrox" : "cardio", steps: [$0.tip]) }
    }

    static let fieldLabel: [String: String] = ["min": "Time", "km": "Distance", "m": "Distance", "cal": "Calories", "lvl": "Level", "reps": "Reps", "kg": "Weight", "fl": "Floors"]
    @MainActor static func unit(_ f: String, store: Store) -> String {
        switch f { case "min": return "min"; case "km": return "km"; case "m": return "m"; case "cal": return "kcal"; case "kg": return store.unit; default: return "" }
    }
    static func get(_ c: CardioEntry, _ f: String) -> Double? {
        switch f { case "min": return c.min; case "km": return c.km; case "m": return c.m; case "cal": return c.cal; case "lvl": return c.lvl; case "reps": return c.reps; case "kg": return c.kg; default: return c.fl }
    }
    static func set(_ c: inout CardioEntry, _ f: String, _ v: Double?) {
        switch f { case "min": c.min = v; case "km": c.km = v; case "m": c.m = v; case "cal": c.cal = v; case "lvl": c.lvl = v; case "reps": c.reps = v; case "kg": c.kg = v; default: c.fl = v }
    }
    static func line(_ c: CardioEntry, unit: String) -> String {
        var p: [String] = []
        let n1 = { (v: Double) in Units.format((v * 100).rounded() / 100) }
        if let v = c.min, v > 0 { p.append("\(n1(v)) min") }
        if let v = c.km, v > 0 { p.append("\(n1(v)) km") }
        if let v = c.m, v > 0 { p.append("\(Int(v.rounded())) m") }
        if let v = c.reps, v > 0 { p.append("\(Int(v.rounded())) reps") }
        if let v = c.kg, v > 0 { p.append("\(n1(v)) \(unit)") }
        if let v = c.fl, v > 0 { p.append("\(Int(v.rounded())) floors") }
        if let v = c.cal, v > 0 { p.append("\(Int(v.rounded())) kcal") }
        if let v = c.lvl, v > 0 { p.append("L\(Int(v.rounded()))") }
        return p.joined(separator: " · ")
    }
    static func pace(_ c: CardioEntry) -> String {
        guard let min = c.min, min > 0 else { return "" }
        let f = { (s: Double) -> String in let t = Int(s.rounded()); return "\(t / 60):" + String(format: "%02d", t % 60) }
        if let m = c.m, m > 0 { return f(min * 60 / (m / 500)) + " /500m" }
        if let k = c.km, k > 0 { return f(min * 60 / k) + " /km" }
        return ""
    }
}

// MARK: Add-on packs (ready-made sets of extra exercises, added to today in one tap)

enum Packs {
    struct Pack: Identifiable { let id, cat, name, why: String; let items: [(String, Int)] }
    static let cats: [(String, String)] = [("push", "Push"), ("pull", "Pull"), ("chest", "Chest"), ("shoulders", "Shoulders"), ("back", "Back"), ("arms", "Arms"), ("legs", "Legs"), ("core", "Core")]
    static let all: [Pack] = [
        Pack(id: "push", cat: "push", name: "Extra push", why: "Chest, shoulders and triceps top-up for any day.", items: [("Incline dumbbell press", 3), ("Dumbbell shoulder press", 3), ("Cable crossover", 2), ("Tricep pushdown (rope)", 3)]),
        Pack(id: "pull", cat: "pull", name: "Extra pull", why: "Lats, mid-back, rear delts and biceps.", items: [("Wide-grip lat pulldown", 3), ("Chest-supported row machine", 3), ("Face pulls", 3), ("Hammer curl", 3)]),
        Pack(id: "chest-upper", cat: "chest", name: "Upper chest", why: "Builds the top shelf of the chest.", items: [("Incline barbell press", 3), ("Low-to-high cable fly", 3), ("Incline dumbbell flyes", 2)]),
        Pack(id: "chest-squeeze", cat: "chest", name: "Inner chest squeeze", why: "Slow, hard squeezes for the middle of the chest.", items: [("Pec deck", 3), ("Cable crossover", 3), ("Svend press", 2)]),
        Pack(id: "chest-db", cat: "chest", name: "Dumbbell chest", why: "Free-weight variation: deeper stretch, each side works alone.", items: [("Dumbbell bench press", 3), ("Dumbbell flyes", 3), ("Dumbbell pullover", 2)]),
        Pack(id: "chest-burn", cat: "chest", name: "Chest burnout", why: "Bodyweight finisher. Go close to failure on each set.", items: [("Chest dips", 3), ("Decline push-ups", 2), ("Push-ups", 2)]),
        Pack(id: "sh-width", cat: "shoulders", name: "Side delt width", why: "Wider shoulders from three angles of lateral raise.", items: [("Cable lateral raise", 3), ("Lateral raise machine", 3), ("Leaning lateral raise", 2)]),
        Pack(id: "sh-rear", cat: "shoulders", name: "Rear delts & posture", why: "Back of the shoulder and rotator cuff.", items: [("Reverse pec deck", 3), ("Cable rear delt fly", 3), ("External rotation", 2)]),
        Pack(id: "sh-press", cat: "shoulders", name: "Shoulder press power", why: "Heavy pressing variations for strength.", items: [("Overhead press", 3), ("Arnold press", 3), ("Landmine press", 2)]),
        Pack(id: "sh-pump", cat: "shoulders", name: "3D shoulder pump", why: "Front, side and traps in one quick circuit.", items: [("Cable upright row", 3), ("Cable front raise", 2), ("Lateral raises", 3)]),
        Pack(id: "back-width", cat: "back", name: "Lat width", why: "The V-taper: wide lats.", items: [("Pull-ups", 3), ("Single-arm lat pulldown", 3), ("Straight-arm pulldown", 2)]),
        Pack(id: "back-thick", cat: "back", name: "Back thickness", why: "Rows and shrugs for a dense upper back.", items: [("T-bar row", 3), ("Single-arm dumbbell row", 3), ("Barbell shrugs", 3)]),
        Pack(id: "biceps", cat: "arms", name: "Biceps peak", why: "Stretch, squeeze and peak contraction.", items: [("Incline dumbbell curl", 3), ("Bayesian cable curl", 3), ("Concentration curl", 2)]),
        Pack(id: "triceps", cat: "arms", name: "Triceps horseshoe", why: "Long head and lateral head of the triceps.", items: [("Overhead cable extension", 3), ("Skull crushers", 3), ("Single-arm pushdown", 2)]),
        Pack(id: "quads", cat: "legs", name: "Quad burner", why: "High-rep quad finisher.", items: [("Leg extension", 3), ("Bulgarian split squat", 3), ("Sissy squat", 2)])
    ]
}

// MARK: Smart rep ranges: a suggested range for every exercise

enum RepRec {
    struct Rec { let kind: String; let sets, lo, hi, rest: Int; let why: String }
    private static let table: [String: Rec] = [
        "heavy": Rec(kind: "heavy", sets: 3, lo: 6, hi: 10, rest: 150, why: "heavy barbell lift: lower reps, longer rest"),
        "compound": Rec(kind: "compound", sets: 3, lo: 8, hi: 12, rest: 120, why: "compound lift: the classic muscle-building range"),
        "iso": Rec(kind: "iso", sets: 3, lo: 10, hi: 15, rest: 75, why: "isolation move: moderate weight, more reps"),
        "small": Rec(kind: "small", sets: 3, lo: 12, hi: 20, rest: 60, why: "small muscle: light weight, high reps, strict form"),
        "calves": Rec(kind: "calves", sets: 4, lo: 12, hi: 20, rest: 60, why: "calves recover fast and like high reps"),
        "core": Rec(kind: "core", sets: 3, lo: 10, hi: 20, rest: 45, why: "core: controlled reps"),
        "hold": Rec(kind: "hold", sets: 3, lo: 30, hi: 60, rest: 60, why: "timed hold, in seconds")
    ]
    private static func has(_ p: String, _ n: String) -> Bool { n.range(of: p, options: .regularExpression) != nil }
    static func isHold(_ e: String) -> Bool { has(#"plank|wall sit|dead hang|hollow|l-sit|isometric|\bhold\b"#, e.lowercased()) }
    static func kind(_ e: String) -> String {
        let L = ExerciseLibrary.shared.find(e), n = e.lowercased(), eq = L?.equipment ?? "", area = L?.group ?? ""
        let musc = (L?.primary.count ?? 0) + (L?.secondary.count ?? 0)
        if isHold(e) { return "hold" }
        if area == "calves" || has("calf|tibialis", n) { return "calves" }
        if area == "abs" || has(#"crunch|plank|sit-up|situp|leg raise|knee raise|twist|woodchop|pallof|dead bug|mountain climb|ab wheel|rollout|v-up|oblique|\bcore\b|\babs?\b"#, n) { return "core" }
        if area == "forearms" || has("wrist|farmer|forearm", n) { return "small" }
        if has("lateral raise|rear delt|reverse pec|face pull|external rotation|front raise|y.raise|abduct|adduct|kickback|clamshell|fire hydrant|frog pump|lateral walk|donkey", n) { return "small" }
        if has("curl|extension|fly|flye|crossover|pec deck|pushdown|skull|pullover|straight-arm|svend|shrug|raise|hyperextension|good morning|glute ham", n) && !has("leg press", n) { return "iso" }
        if (eq == "barbell" || (L == nil && has("barbell", n))) && has("^(barbell )?squat|front squat|deadlift|bench press|overhead press|military|seated barbell press|barbell row|pendlay|rack pull", n) && !has("romanian|stiff|single|kettlebell|dumbbell|close-grip", n) { return "heavy" }
        if has("press|row|pulldown|pull-up|chin-up|pull up|chin up|dip|lunge|squat|leg press|step-up|thrust|bridge|push-up|inverted|deadlift|swing|pull-through", n) || musc >= 3 { return "compound" }
        return "iso"
    }
    static func rec(_ e: String) -> Rec { table[kind(e)]! }

    /// A nudge when your last two sessions' top sets drifted out of the range.
    static func nudge(_ e: String, lo: Int, hi: Int, sessions: [Session]) -> String? {
        let past = sessions.filter { s in s.exercises.contains { $0.name == e && !$0.sets.isEmpty } }.sorted { $0.day > $1.day }.prefix(2)
        guard past.count == 2 else { return nil }
        let tops = past.compactMap { s -> LoggedSet? in
            let sets = s.exercises.first { $0.name == e }?.sets ?? []
            let w = sets.map(\.kg).max() ?? 0
            return sets.filter { $0.kg == w }.max { $0.reps < $1.reps }
        }
        guard tops.count == 2 else { return nil }
        if tops.allSatisfy({ $0.reps > hi + 2 }) { return "Your sets keep going past \(hi) reps. Add weight so you land in \(lo)–\(hi)." }
        if tops.allSatisfy({ $0.reps < lo - 1 }) { return "Your sets are below \(lo) reps. Drop the weight a little to land in \(lo)–\(hi)." }
        return nil
    }
}

// MARK: Your gym's machines: real weight steps

enum GearKit {
    static let brands: [(String, String, Double, Double)] = [("matrix", "Matrix", 5, 2.5), ("technogym", "Technogym", 5, 2.5), ("lifefitness", "Life Fitness", 5, 2.5), ("precor", "Precor", 5, 2.5),
                                                             ("pulse", "Pulse", 5, 0), ("cybex", "Cybex", 5, 2.5), ("hammer", "Hammer Strength", 5, 2.5), ("other", "Other / not sure", 5, 0)]
    static let stackOpts: [Double] = [2.5, 4.5, 5, 7, 10], addOpts: [Double] = [0, 1, 1.25, 2.5], cableOpts: [Double] = [1.25, 2.5, 5], dbOpts: [Double] = [1, 2, 2.5], plateOpts: [Double] = [0.5, 1.25, 2.5]

    static func kind(_ e: String) -> String {
        let L = ExerciseLibrary.shared.find(e), eq = L?.equipment ?? "", n = e.lowercased()
        func has(_ p: String) -> Bool { n.range(of: p, options: .regularExpression) != nil }
        if eq == "dumbbell" || has(#"dumbbell|\bdb\b|goblet|arnold"#) { return "db" }
        if eq == "barbell" || eq == "smith" || has("barbell|smith|ez.bar|deadlift|rack pull") { return "bar" }
        if has("leg press|hack squat|pendulum|t-bar|landmine|plate.loaded|belt squat|hammer strength|iso.lateral") { return "plate" }
        if eq == "cable" || (has("cable|rope|pushdown|face pull|crossover|pulldown") && eq != "machine") { return "cable" }
        if eq == "bodyweight" { return "bw" }
        return "stack"
    }

    // Real weight-stack numbers. Matrix builds stacks in pounds and prints whole kg (5, 11, 18, 25 …);
    // Technogym, Life Fitness, Hammer, Precor and Cybex use 5 kg plates, most with a 2.5 kg add-on; Pulse and others 5 kg plates.
    private static let m10 = #"shoulder press|lateral raise machine|ab crunch|abdominal|rotary torso|triceps press|tricep dip machine|hamstring curl|seated leg curl|back extension machine|hip abductor|hip adductor|calf|bicep curl machine|preacher"#
    private static let cableRe = #"pushdown|face pull|crossover|cable (lateral|front|curl|crunch|kickback|fly|woodchop|rear|upright|hip|squat|pull)|overhead cable|single-arm (pushdown|cable)|pallof|rope|straight-arm|external rotation"#
    enum Fam: String, CaseIterable { case m15, m10, k5, k5a }

    static func ladder(_ f: Fam, lb: Bool, add: Double) -> [Double] {
        var out = Set<Double>()
        let maxV: Double = lb ? 500 : 230
        switch f {
        case .m15, .m10:
            let stepLb: Double = f == .m15 ? 15 : 10
            for i in 0..<80 {
                let p = 10 + Double(i) * stepLb
                let v = lb ? p : (p * 0.45359237).rounded()
                if v > maxV { break }
                out.insert(v)
            }
        case .k5, .k5a:
            let st: Double = lb ? 10 : 5, ad: Double = f == .k5a ? (lb ? 5 : add) : 0
            for i in 0..<120 {
                let b = st + Double(i) * st
                if b > maxV { break }
                out.insert(b); if ad > 0 { out.insert(b + ad) }
            }
            out.insert(st)
        }
        return out.sorted()
    }

    /// This machine's stack in the display unit, or nil for plain steps (free weights, or logs that fit no known stack).
    static func ladder(_ e: String, data: AppData) -> [Double]? {
        if CardioKit.isCardio(e) { return nil }
        let k = kind(e)
        guard k == "stack" || k == "cable" else { return nil }
        if data.exSteps?[e] != nil { return nil }
        let lb = data.profile.unit == "lb"
        let g = data.gear ?? Gear()
        let brand = g.brand
        let n = e.lowercased()
        let def: Fam = brand == "matrix" ? (n.range(of: m10, options: .regularExpression) != nil ? .m10 : .m15) : (["technogym", "lifefitness", "hammer", "precor", "cybex"].contains(brand) ? (g.add > 0 ? .k5a : .k5) : .k5)
        // learn the stack from what you've logged on it
        let ws = Set(data.sessions.flatMap { $0.exercises.filter { $0.name == e }.flatMap(\.sets) }.map { lb ? ($0.kg * Units.lbPerKg).rounded() : $0.kg }.filter { $0 > 0 })
        if ws.count >= 2 {
            let fits = { (f: Fam) -> Int in let L = ladder(f, lb: lb, add: g.add); return ws.filter { w in L.contains { abs($0 - w) < 0.01 } }.count }
            if fits(def) >= 2 { return ladder(def, lb: lb, add: g.add) }
            let best = Fam.allCases.map { ($0, fits($0)) }.max { $0.1 < $1.1 }!
            if best.1 >= 2 && Double(best.1) >= Double(ws.count) * 0.6 { return ladder(best.0, lb: lb, add: g.add) }
            return nil
        }
        if n.range(of: cableRe, options: .regularExpression) != nil && brand == "matrix" { return nil }
        return ladder(def, lb: lb, add: g.add)
    }

    /// The next step up for this exercise, in kg, in the weights you can actually set.
    static func step(_ e: String, data: AppData) -> Double {
        if let s = data.exSteps?[e], s > 0 { return s }
        let g = data.gear ?? Gear()
        switch kind(e) {
        case "stack": return g.add > 0 ? min(g.stack, g.add) : g.stack
        case "cable": return g.cable
        case "db": return g.db
        case "bar", "plate": return g.plate * 2
        default: return 2.5
        }
    }
}

extension UUID {
    /// The same UUID every time for the same text, so today-only rows keep their place on screen.
    static func stable(_ s: String) -> UUID {
        var h1: UInt64 = 1469598103934665603, h2: UInt64 = 1099511628211
        for b in s.utf8 { h1 = (h1 ^ UInt64(b)) &* 1099511628211; h2 = (h2 &+ UInt64(b)) &* 6364136223846793005 }
        var bytes = [UInt8](repeating: 0, count: 16)
        for i in 0..<8 { bytes[i] = UInt8((h1 >> (8 * UInt64(i))) & 0xff); bytes[i + 8] = UInt8((h2 >> (8 * UInt64(i))) & 0xff) }
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7], bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }
}

// MARK: Store: everything the Workout tab needs

struct UndoItem: Identifiable { let id = UUID(); let label: String; let before: AppData }

extension Store {
    static func iso(_ d: Date) -> String { Food.iso(d) }

    func mods(_ date: Date) -> TodayMods? { data.today?[Store.iso(date)] }
    func editMods(_ date: Date, _ f: (inout TodayMods) -> Void) {
        var all = data.today ?? [:]
        var m = all[Store.iso(date)] ?? TodayMods()
        f(&m)
        all[Store.iso(date)] = (m.sw.isEmpty && m.add.isEmpty && m.pk.isEmpty) ? nil : m
        let cut = Store.iso(Date().adding(days: -14))
        data.today = all.filter { $0.key >= cut }
    }

    /// Supersets for a workout, keeping only pairs that are both in it.
    func supersetPairs(_ day: PlanDay) -> [[String]] {
        let names = Set(day.exercises.map(\.name))
        return (data.supersets?[day.title] ?? []).filter { $0.count == 2 && names.contains($0[0]) && names.contains($0[1]) }
    }
    func supersetInfo(_ e: String, day: PlanDay) -> (letter: String, n: Int, partner: String)? {
        let ps = supersetPairs(day)
        guard let i = ps.firstIndex(where: { $0.contains(e) }) else { return nil }
        let letters = Array("ABCDEFG")
        let first = ps[i][0] == e
        return (String(letters[min(i, letters.count - 1)]), first ? 1 : 2, first ? ps[i][1] : ps[i][0])
    }
    func setSuperset(_ e: String, with p: String?, title: String) {
        var all = data.supersets ?? [:]
        var ps = (all[title] ?? []).filter { !$0.contains(e) && (p == nil || !$0.contains(p!)) }
        if let p, p != e { ps.append([e, p]) }
        all[title] = ps
        data.supersets = all
    }

    /// The exercises shown for a day: your plan with today's swaps and extras, superset pairs side by side, then anything else you logged.
    func dayRows(_ date: Date) -> [PlannedExercise] {
        let day = planDay(date.weekdayIndex)
        var r = day.exercises
        // superset partners next to each other
        let ps = supersetPairs(day)
        if !ps.isEmpty {
            var out: [PlannedExercise] = []
            for p in r where !out.contains(where: { $0.name == p.name }) {
                if let pair = ps.first(where: { $0.contains(p.name) }) {
                    for n in pair { if let x = r.first(where: { $0.name == n }), !out.contains(where: { $0.name == n }) { out.append(x) } }
                } else { out.append(p) }
            }
            r = out
        }
        if let m = mods(date) {
            for (o, a) in m.sw where sets(for: o, on: date).isEmpty {
                guard let i = r.firstIndex(where: { $0.name == o }) else { continue }
                if r.contains(where: { $0.name == a }) { r.remove(at: i) } else {
                    let info = ExerciseLibrary.shared.info(a)
                    r[i] = PlannedExercise(id: r[i].id, name: a, sets: r[i].sets, repLo: info.repLo, repHi: info.repHi)
                }
            }
            for a in m.add where !r.contains(where: { $0.name == a }) {
                let info = ExerciseLibrary.shared.info(a)
                let n = m.pk.first { $0.value.contains(a) }.flatMap { k in Packs.all.first { $0.id == k.key }?.items.first { $0.0 == a }?.1 } ?? info.sets
                r.append(PlannedExercise(id: .stable("add|" + a), name: a, sets: n, repLo: info.repLo, repHi: info.repHi))
            }
        }
        for e in session(on: date)?.exercises ?? [] where !r.contains(where: { $0.name == e.name }) && (!e.sets.isEmpty || !(e.warm ?? []).isEmpty) {
            let i = ExerciseLibrary.shared.info(e.name)
            r.append(PlannedExercise(id: .stable("log|" + e.name), name: e.name, sets: CardioKit.isCardio(e.name) ? 1 : i.sets, repLo: i.repLo, repHi: i.repHi))
        }
        // cardio goes last, like the website
        return r.filter { !CardioKit.isCardio($0.name) } + r.filter { CardioKit.isCardio($0.name) }
    }

    /// What an exercise is standing in for today, if it's a swap.
    func swappedFrom(_ e: String, on date: Date) -> String? { mods(date)?.sw.first { $0.value == e }?.key }
    func isTodayExtra(_ e: String, on date: Date) -> Bool { mods(date)?.add.contains(e) ?? false }

    func swapToday(_ e: String, to a: String, on date: Date) {
        editMods(date) { m in
            if let orig = m.sw.first(where: { $0.value == e })?.key { m.sw[orig] = a }
            else if let i = m.add.firstIndex(of: e) {
                m.add[i] = a
                for k in m.pk.keys { m.pk[k] = m.pk[k]!.map { $0 == e ? a : $0 } }
            } else { m.sw[e] = a }
        }
    }
    func unswap(_ a: String, on date: Date) { editMods(date) { m in for (k, v) in m.sw where v == a { m.sw[k] = nil } } }
    func unadd(_ e: String, on date: Date) {
        editMods(date) { m in
            m.add.removeAll { $0 == e }
            for k in m.pk.keys { m.pk[k]!.removeAll { $0 == e }; if m.pk[k]!.isEmpty { m.pk[k] = nil } }
        }
    }
    func packOn(_ id: String, on date: Date) -> Bool { !(mods(date)?.pk[id] ?? []).isEmpty }
    @discardableResult
    func addPack(_ p: Packs.Pack, on date: Date) -> Int {
        let have = Set(dayRows(date).map(\.name))
        var added: [String] = []
        editMods(date) { m in
            for (n, _) in p.items where !have.contains(n) && !m.add.contains(n) { m.add.append(n); added.append(n) }
            m.pk[p.id] = added
        }
        return added.count
    }
    func removePack(_ id: String, on date: Date) {
        editMods(date) { m in
            let list = m.pk[id] ?? []
            m.add.removeAll { list.contains($0) && sets(for: $0, on: date).isEmpty }
            m.pk[id] = nil
        }
    }

    /// Alternatives that hit the same muscles, best first (the website's scoring).
    func swapOptions(_ e: String, on date: Date) -> [LibraryExercise] {
        let have = Set(dayRows(date).map(\.name))
        let me = ExerciseLibrary.shared.info(e)
        let main = Set(me.primary), help = Set(me.secondary)
        let scored: [(Double, LibraryExercise)] = ExerciseLibrary.shared.all.compactMap { x in
            guard x.name != e, !have.contains(x.name), x.group != "cardio", x.primary.contains(where: { main.contains($0) }) || x.group == me.group else { return nil }
            var sc = 0.0
            if let a = x.primary.first, a == me.primary.first { sc += 4 }
            sc += Double(x.primary.filter { main.contains($0) }.count) * 2
            sc += Double(x.secondary.filter { help.contains($0) || main.contains($0) }.count) * 0.5
            if x.group == me.group { sc += 1 }
            if x.equipment != me.equipment { sc += 1.5 }
            if Coach.lastLog(x.name, before: date, sessions: data.sessions) != nil { sc += 1 }
            return (sc, x)
        }
        return scored.sorted { $0.0 > $1.0 }.map(\.1)
    }

    // MARK: Undo

    func undoable(_ label: String, _ change: () -> Void) {
        let before = data
        change()
        undoItem = UndoItem(label: label, before: before)
    }
    func undoLast() {
        guard let u = undoItem else { return }
        data = u.before
        undoItem = nil
    }

    // MARK: Set types and warm-ups

    func setKind(_ e: String, setID: UUID, kind: String?, on day: Date) {
        guard let si = sessionIndex(on: day), let ei = data.sessions[si].exercises.firstIndex(where: { $0.name == e }),
              let k = data.sessions[si].exercises[ei].sets.firstIndex(where: { $0.id == setID }) else { return }
        if kind == "w" {
            undoable("Set \(k + 1) marked as warm-up") {
                var x = data.sessions[si].exercises[ei].sets.remove(at: k)
                x.k = nil
                var w = data.sessions[si].exercises[ei].warm ?? []
                w.append(x); w.sort { $0.at < $1.at }
                data.sessions[si].exercises[ei].warm = w
            }
            return
        }
        data.sessions[si].exercises[ei].sets[k].k = kind
    }
    func unwarm(_ e: String, setID: UUID, delete: Bool, on day: Date) {
        guard let si = sessionIndex(on: day), let ei = data.sessions[si].exercises.firstIndex(where: { $0.name == e }),
              let k = data.sessions[si].exercises[ei].warm?.firstIndex(where: { $0.id == setID }) else { return }
        undoable(delete ? "Warm-up set removed" : "Warm-up moved back to working sets") {
            let x = data.sessions[si].exercises[ei].warm!.remove(at: k)
            if !delete {
                data.sessions[si].exercises[ei].sets.append(x)
                data.sessions[si].exercises[ei].sets.sort { $0.at < $1.at }
            }
            if data.sessions[si].exercises[ei].sets.isEmpty && (data.sessions[si].exercises[ei].warm ?? []).isEmpty { data.sessions[si].exercises.remove(at: ei) }
        }
    }
    func warmSets(_ e: String, on day: Date) -> [LoggedSet] { session(on: day)?.exercises.first { $0.name == e }?.warm ?? [] }

    func logWarm(_ e: String, kg: Double, reps: Int, on day: Date) {
        let si = ensureSession(on: day)
        if let ei = data.sessions[si].exercises.firstIndex(where: { $0.name == e }) {
            var w = data.sessions[si].exercises[ei].warm ?? []
            w.append(LoggedSet(kg: kg, reps: reps))
            data.sessions[si].exercises[ei].warm = w
        } else {
            data.sessions[si].exercises.append(ExerciseLog(name: e, sets: [], warm: [LoggedSet(kg: kg, reps: reps)]))
        }
    }

    func deleteSetUndoable(_ e: String, setID: UUID, index: Int, on day: Date) {
        undoable("Set \(index + 1) of \(e) removed") { deleteSet(exercise: e, setID: setID, on: day) }
    }

    /// Clear one exercise's sets for a day, or the whole day.
    func resetExercise(_ e: String, on day: Date) {
        guard let si = sessionIndex(on: day) else { return }
        undoable("\(e) reset for this day") {
            data.sessions[si].exercises.removeAll { $0.name == e }
            if data.sessions[si].exercises.isEmpty { data.sessions.remove(at: si) }
        }
    }
    func resetDay(_ day: Date) {
        guard let si = sessionIndex(on: day) else { return }
        undoable("This day's session was reset") { data.sessions.remove(at: si) }
    }

    // MARK: Cardio entries

    func logCardio(_ e: String, _ c: CardioEntry, on day: Date) {
        let si = ensureSession(on: day)
        let set = LoggedSet(kg: 0, reps: 0, c: c)
        if let ei = data.sessions[si].exercises.firstIndex(where: { $0.name == e }) { data.sessions[si].exercises[ei].sets.append(set) }
        else { data.sessions[si].exercises.append(ExerciseLog(name: e, sets: [set])) }
    }

    // MARK: Walking (incline treadmill)

    var du: String { (data.dist ?? "mi") == "km" ? "km" : "mi" }
    func distOut(_ km: Double) -> Double { du == "km" ? km : km / 1.609344 }

    var walkGoalMin: Int { data.walkGoal ?? 150 }
    func walkMinutes(weekOf d: Date) -> Double {
        let ws = d.weekStart
        return (0..<7).reduce(0) { $0 + (data.walk?[Store.iso(ws.adding(days: $1))]?.min ?? 0) }
    }
    func walkKm(weekOf d: Date) -> Double {
        let ws = d.weekStart
        return (0..<7).reduce(0.0) { a, i in
            guard let w = data.walk?[Store.iso(ws.adding(days: i))], let k = w.kmh else { return a }
            return a + k * w.min / 60
        }
    }

    // MARK: Session timing: time actually in the gym, first set to last (gaps over an hour start a new visit)

    func sessionTime(_ s: Session) -> (min: Int, start: Date, end: Date)? {
        let ts = s.exercises.flatMap { $0.sets.map(\.at) + ($0.warm ?? []).map(\.at) }.sorted()
        guard ts.count >= 2 else { return nil }
        var vis: [(Date, Date)] = [(ts[0], ts[0])]
        for t in ts.dropFirst() {
            if t.timeIntervalSince(vis[vis.count - 1].1) > 3600 { vis.append((t, t)) } else { vis[vis.count - 1].1 = t }
        }
        let secs = vis.reduce(0.0) { $0 + $1.1.timeIntervalSince($1.0) + 60 }
        return (Int((secs / 60).rounded()), vis.last!.0, vis.last!.1.addingTimeInterval(60))
    }

    // MARK: Plateau breaker

    /// Stuck for 3+ weeks: no new best estimated max.
    func stall(_ e: String) -> (weeks: Int, best: LoggedSet)? {
        var ent: [LoggedSet] = []
        var w = (data.sessions.map(\.day).min() ?? Date()).weekStart
        while w <= Date().weekStart {
            if !Coach.isDeload(w) {
                let sets = data.sessions.filter { $0.day >= w && $0.day < w.adding(days: 7) }.flatMap { $0.exercises.filter { $0.name == e }.flatMap(\.sets) }.filter { $0.kg > 0 }
                if let b = sets.max(by: { Coach.e1rm($0.kg, $0.reps) < Coach.e1rm($1.kg, $1.reps) }) { ent.append(b) }
            }
            w = w.adding(days: 7)
        }
        guard ent.count >= 4 else { return nil }
        var best = Coach.e1rm(ent[0].kg, ent[0].reps), last = 0
        for i in 1..<ent.count where Coach.e1rm(ent[i].kg, ent[i].reps) > best + 1e-9 { best = Coach.e1rm(ent[i].kg, ent[i].reps); last = i }
        let n = ent.count - 1 - last
        return n >= 3 ? (n, ent[last]) : nil
    }
    func plateauWeek(_ e: String) -> (PlateauPlan, Int)? {
        guard let p = data.plateau?[e] else { return nil }
        let wk = Int((Date().weekStart.timeIntervalSince(p.start.weekStart) / (7 * 86400)).rounded(.down))
        return (p, wk)
    }
    func startPlateau(_ e: String, type: String, w: Double, lo: Int, hi: Int) {
        let st = stall(e)
        var all = data.plateau ?? [:]
        all[e] = PlateauPlan(type: type, w: w, lo: lo, hi: hi, sets: 3, start: Date().weekStart, base: st?.best.kg ?? w, baseR: st?.best.reps ?? lo)
        data.plateau = all
    }
    func stopPlateau(_ e: String) { data.plateau?[e] = nil }
}
