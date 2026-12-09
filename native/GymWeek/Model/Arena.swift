import Foundation
import CoreGraphics

// MARK: - Saved Arena state

struct Boss: Codable, Identifiable, Hashable {
    var id = UUID()
    var exercise: String
    var monster: String
    var title: String
    var startE1: Double
    var goalE1: Double
    var from: Date
    var until: Date
    var beaten: Date? = nil
    var gaveUp = false
    var isActive: Bool { beaten == nil && !gaveUp && until >= Date().dayStart }
}

struct ArenaState: Codable, Hashable {
    var bosses: [Boss] = []
    var seenBadges: [String] = []
    var spins: [String: SpinEntry]? = nil
    var dice: [String: DiceRoll]? = nil
    var cardioGoal: Int? = nil
    var cardioWeeks: [String: CardioWeek]? = nil
    var popShown: String? = nil
}

// MARK: - Arena: XP and ranks, ghost races, Gym Bingo, boss fights and badges (all worked out from your logs)

enum Arena {
    static func e1(_ sets: [LoggedSet]) -> Double { Coach.bestE1(sets) }

    static func logged(_ data: AppData) -> [Session] { data.sessions.filter { $0.setCount > 0 }.sorted { $0.day < $1.day } }

    // MARK: Ghost race: you against the same workout about a month ago

    struct Race {
        var ghost: Session
        var wins = 0, losses = 0, ties = 0
        var vol: Double = 0, ghostVol: Double = 0
        var rows: [(exercise: String, result: String)] = []   // w, l, t, p (not done yet)
        var won: Bool { wins > losses || (wins == losses && vol > ghostVol) }
        var lost: Bool { losses > wins || (wins == losses && vol < ghostVol) }
    }

    static func ghost(for s: Session, in all: [Session]) -> Session? {
        let target = s.day.adding(days: -28), limit = s.day.adding(days: -21)
        let candidates = all.filter { $0.title == s.title && $0.day <= limit && $0.setCount > 0 }
        guard let best = candidates.min(by: { abs($0.day.timeIntervalSince(target)) < abs($1.day.timeIntervalSince(target)) }),
              abs(best.day.timeIntervalSince(target)) <= 21 * 86400 else { return nil }
        return best
    }

    static func race(_ cur: Session, _ gh: Session) -> Race {
        var r = Race(ghost: gh, vol: cur.volumeKg, ghostVol: gh.volumeKg)
        for g in gh.exercises where !g.sets.isEmpty {
            guard let c = cur.exercises.first(where: { $0.name == g.name && !$0.sets.isEmpty }) else { r.rows.append((g.name, "p")); continue }
            let a = e1(c.sets), b = e1(g.sets)
            if a > b * 1.005 { r.wins += 1; r.rows.append((g.name, "w")) }
            else if a < b * 0.995 { r.losses += 1; r.rows.append((g.name, "l")) }
            else { r.ties += 1; r.rows.append((g.name, "t")) }
        }
        return r
    }

    struct GhostRecord { var wins = 0, losses = 0, streak = 0; var recent: [(Session, Race)] = [] }

    static func ghostRecord(_ data: AppData) -> GhostRecord {
        let all = logged(data)
        var rec = GhostRecord()
        var results: [Bool] = []
        for s in all where s.day < Date().dayStart || s.isFinished {
            guard let g = ghost(for: s, in: all) else { continue }
            let r = race(s, g)
            if r.won { rec.wins += 1 } else if r.lost { rec.losses += 1 }
            results.append(r.won)
            if s.day >= Date().weekStart.adding(days: -7) { rec.recent.append((s, r)) }
        }
        for w in results.reversed() { if w { rec.streak += 1 } else { break } }
        rec.recent.reverse()
        return rec
    }

    /// Average change in best sets on the same lifts: last 2 weeks against a month before.
    static func strongerThanLastMonth(_ data: AppData) -> (pct: Double, lifts: Int)? {
        var now: [String: Double] = [:], then: [String: Double] = [:]
        let today = Date().dayStart
        for s in logged(data) {
            let age = Calendar.gym.dateComponents([.day], from: s.day, to: today).day ?? 0
            for e in s.exercises where !e.sets.isEmpty {
                let v = e1(e.sets)
                if age <= 14 { now[e.name] = max(now[e.name] ?? 0, v) } else if age >= 24 && age <= 45 { then[e.name] = max(then[e.name] ?? 0, v) }
            }
        }
        let ks = now.keys.filter { (then[$0] ?? 0) > 0 }
        guard !ks.isEmpty else { return nil }
        return (ks.reduce(0) { $0 + (now[$1]! - then[$1]!) / then[$1]! } / Double(ks.count) * 100, ks.count)
    }

    // MARK: Gym Bingo: a fresh 4×4 card every Monday

    struct WeekFacts {
        var days = 0, prs: [String] = [], prKinds = Set<String>(), fresh = 0, early = false
        var bestSets = 0, bestReps = 0, bestVol: Double = 0, bestMins = 0, fullDay = false
        var vol: Double = 0, prevVol: Double = 0, groups = 0, backToBack = false, weekend = false, abs = false, weighIn = false
    }

    static func kind(_ exercise: String) -> String {
        switch ExerciseLibrary.shared.info(exercise).group {
        case "quads", "hams", "glutes", "calves": return "legs"
        case "back", "biceps": return "pull"
        case "chest", "shoulders", "triceps": return "push"
        case "abs": return "abs"
        default: return ""
        }
    }

    static func facts(_ data: AppData, week: Date) -> WeekFacts {
        let all = logged(data)
        let ws = all.filter { $0.day >= week && $0.day < week.adding(days: 7) }
        var f = WeekFacts()
        var prior: [String: Double] = [:]
        for s in all where s.day < week { for e in s.exercises { prior[e.name] = max(prior[e.name] ?? 0, e.sets.map(\.kg).max() ?? 0) } }
        f.days = Set(ws.map(\.day)).count
        var groups = Set<String>()
        for s in ws {
            for e in s.exercises where !e.sets.isEmpty {
                let top = e.sets.map(\.kg).max() ?? 0
                if let p = prior[e.name] { if top > p + 1e-9 { f.prs.append(e.name); f.prKinds.insert(kind(e.name)) } } else { f.fresh += 1 }
                prior[e.name] = max(prior[e.name] ?? 0, top)
                groups.insert(ExerciseLibrary.shared.info(e.name).group)
                if kind(e.name) == "abs" { f.abs = true }
                if e.sets.contains(where: { Calendar.gym.component(.hour, from: $0.at) < 9 }) { f.early = true }
            }
            f.bestSets = max(f.bestSets, s.setCount)
            f.bestReps = max(f.bestReps, s.exercises.reduce(0) { $0 + $1.sets.reduce(0) { $0 + $1.reps } })
            f.bestVol = max(f.bestVol, s.volumeKg)
            if let end = s.end { f.bestMins = max(f.bestMins, Int(end.timeIntervalSince(s.start) / 60)) }
            let planned = data.plan.first { $0.id == s.day.weekdayIndex }
            if let p = planned, !p.isRest, !p.exercises.isEmpty, p.exercises.allSatisfy({ pe in s.exercises.contains { $0.name == pe.name && !$0.sets.isEmpty } }) { f.fullDay = true }
            if s.day.weekdayIndex >= 5 { f.weekend = true }
        }
        let idx = Set(ws.map { $0.day.weekdayIndex })
        f.backToBack = idx.contains { idx.contains($0 + 1) }
        f.groups = groups.subtracting(["other"]).count
        f.vol = ws.reduce(0) { $0 + $1.volumeKg }
        f.prevVol = Coach.weekVolume(all, weekStart: week.adding(days: -7))
        f.weighIn = data.weights.contains { $0.date >= week && $0.date < week.adding(days: 7) }
        return f
    }

    struct Square: Identifiable {
        let id: String, emoji: String, label: String, help: String
        var done = false
        var progress = ""
    }

    private struct SquareDef {
        let id: String, emoji: String, label: String, help: String
        let check: (WeekFacts, String) -> (Bool, String)
        var eligible: (AppData) -> Bool = { _ in true }
    }

    private static func tick(_ b: Bool) -> String { b ? "✓" : "0/1" }
    private static func planHas(_ d: AppData, _ k: String) -> Bool {
        d.plan.contains { day in !day.isRest && day.exercises.contains { kind($0.name) == k } }
    }

    private static let defs: [SquareDef] = {
        var a: [SquareDef] = []
        a.append(SquareDef(id: "s3", emoji: "📅", label: "3 sessions", help: "Train on 3 different days this week",
                           check: { f, _ in (f.days >= 3, "\(min(f.days, 3))/3") }))
        a.append(SquareDef(id: "s4", emoji: "🔥", label: "4 sessions", help: "Train on 4 different days this week",
                           check: { f, _ in (f.days >= 4, "\(min(f.days, 4))/4") },
                           eligible: { d in d.plan.filter { !$0.isRest }.count >= 4 }))
        a.append(SquareDef(id: "pr", emoji: "🏆", label: "Any PB", help: "Lift heavier than ever before on any exercise",
                           check: { f, _ in (!f.prs.isEmpty, tick(!f.prs.isEmpty)) }))
        a.append(SquareDef(id: "pr2", emoji: "💎", label: "2 PBs", help: "Set PBs on two different lifts",
                           check: { f, _ in let n = Set(f.prs).count; return (n >= 2, "\(min(2, n))/2") }))
        a.append(SquareDef(id: "prpush", emoji: "🫸", label: "Push PB", help: "A PB on a chest, shoulder or triceps lift",
                           check: { f, _ in let b = f.prKinds.contains("push"); return (b, tick(b)) }, eligible: { planHas($0, "push") }))
        a.append(SquareDef(id: "prpull", emoji: "🫷", label: "Pull PB", help: "A PB on a back or biceps lift",
                           check: { f, _ in let b = f.prKinds.contains("pull"); return (b, tick(b)) }, eligible: { planHas($0, "pull") }))
        a.append(SquareDef(id: "prleg", emoji: "🦵", label: "Leg PB", help: "A PB on a leg lift",
                           check: { f, _ in let b = f.prKinds.contains("legs"); return (b, tick(b)) }, eligible: { planHas($0, "legs") }))
        a.append(SquareDef(id: "bigwk", emoji: "⚖️", label: "Bigger week", help: "Lift more in total than last week",
                           check: { f, _ in
                               let ok = f.prevVol > 0 && f.vol > f.prevVol
                               let p = f.prevVol > 0 ? "\(min(100, Int(f.vol / f.prevVol * 100)))%" : "—"
                               return (ok, p) }))
        a.append(SquareDef(id: "m8", emoji: "🗺️", label: "8 muscle groups", help: "Train 8 different muscle groups this week",
                           check: { f, _ in (f.groups >= 8, "\(min(8, f.groups))/8") }))
        a.append(SquareDef(id: "t60", emoji: "⏱️", label: "60-min session", help: "Spend an hour in the gym in one go",
                           check: { f, _ in (f.bestMins >= 60, "\(min(60, f.bestMins))/60") }))
        a.append(SquareDef(id: "set20", emoji: "🧱", label: "20-set day", help: "Log 20 or more sets in one session",
                           check: { f, _ in (f.bestSets >= 20, "\(min(20, f.bestSets))/20") }))
        a.append(SquareDef(id: "rep150", emoji: "🔁", label: "150-rep day", help: "150 reps or more in one session",
                           check: { f, _ in (f.bestReps >= 150, "\(min(150, f.bestReps))/150") }))
        a.append(SquareDef(id: "v10k", emoji: "🏋️", label: "10,000 day", help: "Move 10,000 kg (or lb) in one session",
                           check: { f, u in
                               let v: Double = Units.display(f.bestVol, unit: u)
                               let shown: String = Units.format(min(10, v / 1000))
                               return (v >= 10_000, shown + "/10k") }))
        a.append(SquareDef(id: "full", emoji: "✅", label: "Full workout", help: "Finish every planned exercise on one day",
                           check: { f, _ in (f.fullDay, tick(f.fullDay)) }))
        a.append(SquareDef(id: "early", emoji: "🌅", label: "Early bird", help: "Log a set before 9 am",
                           check: { f, _ in (f.early, tick(f.early)) }))
        a.append(SquareDef(id: "new", emoji: "🧪", label: "New exercise", help: "Try an exercise you've never logged before",
                           check: { f, _ in (f.fresh > 0, tick(f.fresh > 0)) }))
        a.append(SquareDef(id: "bw", emoji: "📏", label: "Weigh in", help: "Log your body weight this week",
                           check: { f, _ in (f.weighIn, tick(f.weighIn)) }))
        a.append(SquareDef(id: "b2b", emoji: "🔗", label: "Back to back", help: "Train two days in a row",
                           check: { f, _ in (f.backToBack, tick(f.backToBack)) },
                           eligible: { d in
                               let i: [Int] = d.plan.filter { !$0.isRest }.map(\.id)
                               return i.contains { i.contains($0 + 1) } }))
        a.append(SquareDef(id: "wknd", emoji: "🛋️", label: "Weekend warrior", help: "Train on Saturday or Sunday",
                           check: { f, _ in (f.weekend, tick(f.weekend)) },
                           eligible: { d in d.plan.contains { !$0.isRest && $0.id >= 5 } }))
        a.append(SquareDef(id: "abs", emoji: "🍫", label: "Core day", help: "Do an abs or core exercise",
                           check: { f, _ in (f.abs, tick(f.abs)) }))
        return a
    }()

    /// The 16 squares for a week, picked the same way every time for that week.
    static func bingo(_ data: AppData, week: Date = Date().weekStart) -> [Square] {
        let f = facts(data, week: week)
        var pool = defs.filter { $0.eligible(data) }
        var r = Seeded(s: UInt64(abs(Int(week.timeIntervalSince1970 / 86400))) &+ 17)
        for i in stride(from: pool.count - 1, to: 0, by: -1) { pool.swapAt(i, Int(r.next() * CGFloat(i + 1)) % (i + 1)) }
        return pool.prefix(16).map { d in
            let (ok, p) = d.check(f, data.profile.unit)
            return Square(id: d.id, emoji: d.emoji, label: d.label, help: d.help, done: ok, progress: p)
        }
    }

    static let lines: [[Int]] = [[0, 1, 2, 3], [4, 5, 6, 7], [8, 9, 10, 11], [12, 13, 14, 15],
                                 [0, 4, 8, 12], [1, 5, 9, 13], [2, 6, 10, 14], [3, 7, 11, 15],
                                 [0, 5, 10, 15], [3, 6, 9, 12]]

    static func bingoLines(_ sq: [Square]) -> [[Int]] {
        guard sq.count == 16 else { return [] }
        return lines.filter { $0.allSatisfy { sq[$0].done } }
    }

    // MARK: Boss fights

    static let monsters = ["👹", "🐉", "🦍", "🗿", "🦖", "👾", "🐲", "🦂"]
    static let titles = ["Golem", "Titan", "Brute", "Colossus", "Warlord", "Behemoth", "Juggernaut", "Overlord"]

    static func bossProgress(_ b: Boss, data: AppData) -> (now: Double, pct: Double) {
        let since = logged(data).filter { $0.day >= b.from }.compactMap { s in s.exercises.first { $0.name == b.exercise }.map { e1($0.sets) } }
        let now = max(b.startE1, since.max() ?? 0)
        let pct = b.goalE1 > b.startE1 ? min(1, max(0, (now - b.startE1) / (b.goalE1 - b.startE1))) : 0
        return (now, pct)
    }

    /// Lifts you could pick a fight with: done at least twice in the last 6 weeks.
    static func bossCandidates(_ data: AppData) -> [(exercise: String, e1: Double)] {
        let since = Date().dayStart.adding(days: -42)
        var count: [String: Int] = [:], best: [String: Double] = [:]
        for s in logged(data) where s.day >= since {
            for e in s.exercises where !e.sets.isEmpty && e.sets.contains(where: { $0.kg > 0 }) {
                count[e.name, default: 0] += 1; best[e.name] = max(best[e.name] ?? 0, e1(e.sets))
            }
        }
        return count.filter { $0.value >= 2 }.keys.sorted { (best[$0] ?? 0) > (best[$1] ?? 0) }.map { ($0, best[$0]!) }
    }

    // MARK: XP and ranks

    struct XP {
        var sets = 0, pbs = 0, ghostWins = 0, tunes = 0, bingoLines = 0, fullCards = 0, bosses = 0, spins = 0, spinXP = 0, diceXP = 0, cardioXP = 0
        var total: Int { sets * 10 + pbs * 250 + ghostWins * 750 + tunes * 100 + bingoLines * 500 + fullCards * 2000 + bosses * 1500 + spinXP + diceXP + cardioXP }
    }

    static func xp(_ data: AppData) -> XP {
        var x = XP()
        let all = logged(data)
        x.sets = all.reduce(0) { $0 + $1.setCount }
        var best: [String: Double] = [:]
        for s in all { for e in s.exercises where !e.sets.isEmpty {
            let top = e.sets.map(\.kg).max() ?? 0
            if let b = best[e.name], top > b + 1e-9 { x.pbs += 1 }
            best[e.name] = max(best[e.name] ?? 0, top)
        } }
        x.ghostWins = ghostRecord(data).wins
        x.tunes = data.coach?.tune.count ?? 0
        if let first = all.first?.day.weekStart {
            var w = first
            while w <= Date().weekStart {
                let lines = bingoLines(bingo(data, week: w)).count
                x.bingoLines += lines
                if lines == 10 { x.fullCards += 1 }
                w = w.adding(days: 7)
            }
        }
        x.bosses = (data.arena?.bosses ?? []).filter { $0.beaten != nil }.count
        for e in (data.arena?.spins ?? [:]).values where e.done == true {
            x.spins += 1; x.spinXP += Spin.byId(e.id)?.xp ?? 0
        }
        x.diceXP = Dice.xp(data)
        x.cardioXP = CardioScore.totalXP(data)
        return x
    }

    static let thresholds = [0, 1000, 2500, 5000, 8000, 12000, 17000, 23000, 30000, 40000, 52000, 66000, 82000, 100_000, 125_000, 150_000, 180_000, 220_000, 270_000, 330_000]
    static let rankNames = ["Rookie", "Rookie", "Regular", "Regular", "Grinder", "Grinder", "Iron", "Iron", "Steel", "Steel", "Titan", "Titan", "Titan", "Legend", "Legend", "Legend", "Mythic", "Mythic", "Mythic", "Immortal"]
    static let rankEmoji = ["Rookie": "🥉", "Regular": "🥈", "Grinder": "🥇", "Iron": "⚙️", "Steel": "🛡️", "Titan": "🗿", "Legend": "👑", "Mythic": "🐉", "Immortal": "🌟"]

    static func level(_ xp: Int) -> (level: Int, rank: String, into: Int, span: Int) {
        var l = 0
        while l + 1 < thresholds.count && xp >= thresholds[l + 1] { l += 1 }
        let next = l + 1 < thresholds.count ? thresholds[l + 1] : thresholds[l] + 60_000
        return (l + 1, rankNames[l], xp - thresholds[l], next - thresholds[l])
    }

    // MARK: Badges

    struct Badge: Identifiable {
        let id: String, emoji: String, name: String, desc: String, category: String
        var current: Double, goal: Double
        var earned: Bool { current >= goal }
    }

    static func badges(_ data: AppData) -> [Badge] {
        let all = logged(data)
        let u = data.profile.unit
        let kgU = u == "kg" ? 1.0 : Units.lbPerKg
        var out: [Badge] = []
        func add(_ cat: String, _ id: String, _ e: String, _ n: String, _ d: String, _ cur: Double, _ goal: Double) {
            out.append(Badge(id: id, emoji: e, name: n, desc: d, category: cat, current: cur, goal: goal))
        }
        // Consistency
        let n = Double(all.count)
        let tiers1: [(Double, String, String)] = [(1.0, "🎬", "First workout"), (10, "🔟", "Ten sessions"), (25, "🧱", "Twenty-five"), (50, "🏅", "Half century"), (100, "💯", "Centurion"), (250, "🏛️", "Gym furniture")]
        for (g, e, name) in tiers1 {
            add("Consistency", "sess\(Int(g))", e, name, "Log \(Int(g)) workout\(g == 1 ? "" : "s")", n, g)
        }
        let streak = Double(Coach.weekStreak(sessions: all))
        let tiers2: [(Double, String, String)] = [(2.0, "🔥", "Two-week streak"), (4, "📆", "A month strong"), (8, "🚂", "Eight in a row"), (12, "🌋", "Twelve-week fire"), (26, "🗓️", "Half a year")]
        for (g, e, name) in tiers2 {
            add("Consistency", "streak\(Int(g))", e, name, "Train \(Int(g)) weeks in a row", streak, g)
        }
        // Volume
        let sets = Double(all.reduce(0) { $0 + $1.setCount })
        let tiers3: [(Double, String, String)] = [(100.0, "📦", "100 sets"), (500, "🏗️", "500 sets"), (1000, "🏔️", "1,000 sets"), (5000, "🌌", "5,000 sets")]
        for (g, e, name) in tiers3 {
            add("Volume", "sets\(Int(g))", e, name, "Log \(Units.formatBig(g)) sets", sets, g)
        }
        let total = all.reduce(0) { $0 + $1.volumeKg } * kgU
        let tiers4: [(Double, String, String)] = [(10_000.0, "🚚", "10 tonnes"), (100_000, "🚢", "100 tonnes"), (1_000_000, "🛰️", "Million club")]
        for (g, e, name) in tiers4 {
            add("Volume", "vol\(Int(g))", e, name, "Lift \(Units.formatBig(g)) \(u) in total", total, g)
        }
        let bestDay = (all.map(\.volumeKg).max() ?? 0) * kgU
        let tiers5: [(Double, String, String)] = [(5_000.0, "💪", "Big day"), (10_000, "🦾", "Monster day"), (20_000, "🐘", "Elephant day")]
        for (g, e, name) in tiers5 {
            add("Volume", "day\(Int(g))", e, name, "Move \(Units.formatBig(g)) \(u) in one session", bestDay, g)
        }
        // Personal bests
        let x = xp(data)
        let pbs = Double(x.pbs)
        let tiers6: [(Double, String, String)] = [(1.0, "🏆", "First PB"), (10, "🎯", "Ten PBs"), (25, "🚀", "PB machine"), (50, "⭐️", "Record breaker")]
        for (g, e, name) in tiers6 {
            add("Strength", "pb\(Int(g))", e, name, "Set \(Int(g)) personal best\(g == 1 ? "" : "s")", pbs, g)
        }
        // Strength against bodyweight
        if let bw = data.weights.last?.kg {
            let best: (String) -> Double = { name in all.flatMap { $0.exercises.filter { $0.name == name }.flatMap(\.sets) }.map(\.kg).max() ?? 0 }
            add("Strength", "bw_chest", "⚔️", "Bodyweight bench", "Chest press your bodyweight", best("Chest press") * kgU, (bw * kgU).rounded())
            add("Strength", "bw_row", "⛓️", "Pull your weight", "Seated row your bodyweight", best("Seated row") * kgU, (bw * kgU).rounded())
            add("Strength", "bw_legs2", "🐘", "Double legs", "Leg press 2× your bodyweight", best("Leg press") * kgU, (bw * 2 * kgU).rounded())
            add("Strength", "bw_legs3", "🦍", "Triple legs", "Leg press 3× your bodyweight", best("Leg press") * kgU, (bw * 3 * kgU).rounded())
        }
        let heavy20 = all.flatMap { $0.exercises.flatMap(\.sets) }.filter { $0.reps >= 20 }.map(\.kg).max() ?? 0
        add("Strength", "big20", "🥵", "Pain train", "A 20-rep set at \(u == "kg" ? "100 kg" : "220 lb") or more", heavy20, 100)
        // Arena
        let gr = ghostRecord(data)
        let tiers7: [(Double, String, String)] = [(1.0, "👻", "Ghost buster"), (5, "🪦", "Ghost hunter"), (20, "⚰️", "Exorcist")]
        for (g, e, name) in tiers7 {
            add("Arena", "ghost\(Int(g))", e, name, "Beat your ghost \(Int(g)) time\(g == 1 ? "" : "s")", Double(gr.wins), g)
        }
        add("Arena", "bingo1", "🎱", "Bingo!", "Complete a line on a Gym Bingo card", Double(x.bingoLines), 1)
        add("Arena", "bingo10", "🎰", "Full house", "Complete every line on a bingo card", Double(x.fullCards), 1)
        let tiers8: [(Double, String, String)] = [(1.0, "⚔️", "Boss slayer"), (3, "🗡️", "Monster hunter"), (10, "🐉", "Dragon slayer")]
        for (g, e, name) in tiers8 {
            add("Arena", "boss\(Int(g))", e, name, "Beat \(Int(g)) boss fight\(g == 1 ? "" : "s")", Double(x.bosses), g)
        }
        // Coach
        add("Coach", "tune1", "🎛️", "Tuned in", "Rate your pump and soreness after a workout", Double(x.tunes), 1)
        add("Coach", "tune25", "🧪", "Dialled in", "Rate 25 muscles after workouts", Double(x.tunes), 25)
        add("Coach", "deload1", "🧘", "Smart recovery", "Take a deload week", Double(data.coach?.deloadWeeks.count ?? 0), 1)
        return out
    }
}

extension Store {
    var arenaState: ArenaState { data.arena ?? ArenaState() }

    func startBoss(exercise: String, e1: Double) {
        var a = arenaState
        var h: UInt64 = 7
        for u in exercise.unicodeScalars { h = h &* 31 &+ UInt64(u.value) }
        let i = Int(h % 8)
        let goal = (e1 * 1.05 / 2.5).rounded(.up) * 2.5
        a.bosses.append(Boss(exercise: exercise, monster: Arena.monsters[i], title: Arena.titles[(i + 3) % 8], startE1: e1, goalE1: max(goal, e1 + 2.5),
                             from: Date().dayStart, until: Date().dayStart.adding(days: 28)))
        data.arena = a
    }

    func giveUpBoss(_ id: UUID) {
        var a = arenaState
        if let i = a.bosses.firstIndex(where: { $0.id == id }) { a.bosses[i].gaveUp = true }
        data.arena = a
    }

    /// Marks beaten bosses and shows a pop-up for a newly earned badge or boss win.
    func checkBadges() {
        var a = arenaState
        var pop: Celebration?
        for i in a.bosses.indices where a.bosses[i].isActive {
            let b = a.bosses[i]
            if Arena.bossProgress(b, data: data).pct >= 1 {
                a.bosses[i].beaten = Date()
                pop = Celebration(exercise: "\(b.monster) \(b.title) of \(b.exercise)", headline: "Boss beaten", detail: "+1,500 XP")
            }
        }
        let key = Spin.key(Date())
        if var sp = a.spins, let e = sp[key], e.done != true, Spin.isDone(e, data: data), let c = Spin.byId(e.id) {
            sp[key]?.done = true
            a.spins = sp
            pop = Celebration(exercise: "\(c.emoji) \(c.name)", headline: "Challenge complete", detail: "+\(Units.formatBig(Double(c.xp))) XP")
        }
        let earned = Arena.badges(data).filter(\.earned)
        let firstRun = data.arena == nil
        let fresh = earned.filter { !a.seenBadges.contains($0.id) }
        if !fresh.isEmpty {
            a.seenBadges.append(contentsOf: fresh.map(\.id))
            if !firstRun, pop == nil, let b = fresh.first {
                pop = Celebration(exercise: "\(b.emoji) \(b.name)", headline: "Badge unlocked", detail: b.desc + (fresh.count > 1 ? " · +\(fresh.count - 1) more" : ""))
            }
        }
        if a != (data.arena ?? ArenaState()) || firstRun { data.arena = a }
        if let pop, celebration == nil { celebration = pop }
    }
}
