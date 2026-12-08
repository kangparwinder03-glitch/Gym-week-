import Foundation

// MARK: - Saved coaching state (deload weeks and the volume tuner)

struct TuneEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var day: Date
    var group: String
    var pump: Int          // 1 low, 2 good, 3 great
    var sore: Int          // 1 recovered early, 2 just in time, 3 still sore
    var delta: Int         // +1, 0 or −1 set
    var exercise: String = ""
    var from: Int = 0
    var to: Int = 0
    var why: String
}

struct CoachState: Codable, Hashable {
    var deloadWeeks: [Date] = []
    var skipWeeks: [Date] = []
    var tune: [TuneEntry] = []
}

// MARK: - The fuller coach from the website: lift trends, deloads and the volume tuner

extension Coach {
    /// Weeks marked as deload weeks (kept in step with the store).
    nonisolated(unsafe) static var deloadWeeks: Set<Date> = []
    static func isDeload(_ day: Date) -> Bool { deloadWeeks.contains(day.weekStart) }

    enum Trend: String { case dropping, stalled, up, flat, new
        var icon: String { ["dropping": "📉", "stalled": "⏸", "up": "📈", "flat": "➖", "new": "🆕"][rawValue]! }
        var label: String { ["dropping": "Dropping", "stalled": "Stalled", "up": "Going up", "flat": "Holding", "new": "Need more data"][rawValue]! }
        var order: Int { ["dropping": 0, "stalled": 1, "up": 2, "flat": 3, "new": 4][rawValue]! }
    }

    struct LiftReport: Identifiable {
        var id: String { exercise }
        var exercise: String
        var sessions: Int
        var trend: Trend
        var pct: Double
        var topKg: Double
        var topReps: Int
        var next: Target?
    }

    static func bestE1(_ sets: [LoggedSet]) -> Double { sets.map { $0.kg > 0 ? $0.kg * (1 + Double(min($0.reps, 12)) / 30) : Double($0.reps) }.max() ?? 0 }

    /// How each lift has gone over the last six weeks.
    static func liftReports(data: AppData) -> [LiftReport] {
        let since = Date().dayStart.adding(days: -42)
        let ss = data.sessions.filter { $0.day >= since && $0.setCount > 0 }.sorted { $0.day < $1.day }
        var names: [String] = []
        for s in ss { for e in s.exercises where !e.sets.isEmpty && !names.contains(e.name) { names.append(e.name) } }
        return names.compactMap { name in
            let logs = ss.compactMap { s in s.exercises.first { $0.name == name && !$0.sets.isEmpty } }
            guard let last = logs.last else { return nil }
            let top = last.sets.max { ($0.kg, $0.reps) < ($1.kg, $1.reps) }!
            let es = logs.suffix(4).map { bestE1($0.sets) }
            let n = logs.count
            let pct = n > 1 ? (es.last! - es.first!) / max(1, es.first!) : 0
            let all = logs.map { bestE1($0.sets) }
            let stalled = all.count >= 3 && all.last! <= (all.dropLast().suffix(2).max() ?? 0)
            let trend: Trend = n < 2 ? .new : stalled ? .stalled : pct > 0.015 ? .up : (n >= 3 && pct < -0.03) ? .dropping : .flat
            let planned = data.plan.flatMap(\.exercises).first { $0.name == name }
            let info = ExerciseLibrary.shared.info(name)
            let next = nextTarget(name, plannedSets: planned?.sets ?? info.sets, repLo: planned?.repLo ?? info.repLo, repHi: planned?.repHi ?? info.repHi,
                                  on: Date().adding(days: 1), sessions: data.sessions, unit: data.profile.unit)
            return LiftReport(exercise: name, sessions: n, trend: trend, pct: pct, topKg: top.kg, topReps: top.reps, next: next)
        }
        .sorted { $0.trend.order != $1.trend.order ? $0.trend.order < $1.trend.order : $0.sessions > $1.sessions }
    }

    /// Hard-training weeks in a row (weeks with sets, not deloads), counting this week if it has sets.
    static func hardWeeks(data: AppData) -> Int {
        let weeks = Set(data.sessions.filter { $0.setCount > 0 }.map { $0.day.weekStart })
        let deloads = Set(data.coach?.deloadWeeks ?? [])
        var w = Date().weekStart
        var n = 0
        if weeks.contains(w) && !deloads.contains(w) { n += 1 }
        w = w.adding(days: -7)
        while weeks.contains(w) && !deloads.contains(w) { n += 1; w = w.adding(days: -7) }
        return n
    }

    static func weekVolume(_ sessions: [Session], weekStart: Date) -> Double {
        sessions.filter { $0.day >= weekStart && $0.day < weekStart.adding(days: 7) }.reduce(0) { $0 + $1.volumeKg }
    }

    /// Why a deload would help right now (empty means it isn't needed).
    static func deloadReasons(data: AppData, reports: [LiftReport]) -> [String] {
        var r: [String] = []
        let run = hardWeeks(data: data)
        if run >= 6 { r.append("\(run) hard weeks in a row") }
        let bad = reports.filter { ($0.trend == .stalled || $0.trend == .dropping) && $0.sessions >= 3 }
        if bad.count >= 3 { r.append("\(bad.count) lifts stalled or dropping") }
        let ws = (1...3).map { weekVolume(data.sessions, weekStart: Date().weekStart.adding(days: -7 * $0)) }
        if ws.allSatisfy({ $0 > 0 }) && ws[0] < ws[1] && ws[1] < ws[2] { r.append("weekly volume down two weeks running") }
        return r
    }

    // MARK: Volume tuner

    static let minWeekly: Double = 6
    static let maxWeekly: Double = 20

    /// Planned hard sets a week for a muscle group (helpers count half), from your plan.
    static func plannedSets(_ group: String, plan: [PlanDay]) -> Double {
        var t: Double = 0
        for d in plan where !d.isRest {
            for p in d.exercises {
                let info = ExerciseLibrary.shared.info(p.name)
                if info.group == group { t += Double(p.sets) }
                else if info.secondary.contains(where: { (muscleGroup[$0] ?? $0) == group }) { t += Double(p.sets) * 0.5 }
            }
        }
        return t
    }

    /// The website's rule: pump and soreness decide one more set, one less, or no change.
    static func decide(pump p: Int, sore r: Int, weekly: Double) -> (delta: Int, why: String) {
        var d = 0, why = ""
        if r == 3 { d = -1; why = "still sore, so one less set to recover" }
        else if r == 1 && p <= 2 { d = 1; why = "recovered early with room to grow, so one more set" }
        else if r == 1 && p == 3 { if weekly < 12 { d = 1; why = "recovering fast and pumping well, so one more set" } else { why = "great pump and recovery, the sweet spot" } }
        else if r == 2 && p == 1 { why = "recovery is about right; push harder on the last set before adding more" }
        else { why = "right in the sweet spot, sets stay the same" }
        if d == 0 && r <= 2 && weekly < 10 { d = 1; why = "only \(Int(weekly.rounded())) sets a week, below the 10–20 growth zone, so one more set" }
        if d > 0 && weekly >= maxWeekly { d = 0; why = "already at \(Int(weekly.rounded())) sets a week, the top of the range" }
        if d < 0 && weekly <= minWeekly { d = 0; why = "already down at \(Int(weekly.rounded())) sets a week, so keep it; take it easier on effort" }
        return (d, why)
    }

    /// Muscle groups trained in the most recent workout that still need rating.
    static func toRate(data: AppData) -> (session: Session, groups: [String])? {
        guard let s = data.sessions.filter({ $0.setCount > 0 && $0.day >= Date().dayStart.adding(days: -3) }).max(by: { $0.day < $1.day }) else { return nil }
        let rated = Set((data.coach?.tune ?? []).filter { $0.day == s.day }.map(\.group))
        var groups: [String] = []
        for e in s.exercises where !e.sets.isEmpty {
            let g = ExerciseLibrary.shared.info(e.name).group
            if g != "other" && !groups.contains(g) && !rated.contains(g) { groups.append(g) }
        }
        return groups.isEmpty ? nil : (s, groups)
    }
}

extension Store {
    var coachState: CoachState { data.coach ?? CoachState() }

    func setDeload(_ on: Bool) {
        var c = coachState
        let w = Date().weekStart
        c.deloadWeeks.removeAll { $0 == w }
        if on { c.deloadWeeks.append(w) }
        data.coach = c
    }

    func skipDeload() {
        var c = coachState
        c.skipWeeks.append(Date().weekStart)
        data.coach = c
    }

    /// Records a pump and soreness rating and changes the plan by one set if needed.
    @discardableResult
    func rate(group: String, pump: Int, sore: Int, sessionDay: Date) -> TuneEntry {
        let weekly = Coach.plannedSets(group, plan: data.plan)
        let dec = Coach.decide(pump: pump, sore: sore, weekly: weekly)
        var entry = TuneEntry(day: sessionDay, group: group, pump: pump, sore: sore, delta: 0, why: dec.why)
        if dec.delta != 0 {
            // pick the exercise for this group with the fewest sets (to add) or the most (to remove)
            var best: (day: Int, ex: Int, sets: Int)?
            for (di, d) in data.plan.enumerated() where !d.isRest {
                for (ei, p) in d.exercises.enumerated() where ExerciseLibrary.shared.info(p.name).group == group {
                    if dec.delta > 0 && p.sets >= 6 { continue }
                    if dec.delta < 0 && p.sets <= 1 { continue }
                    if best == nil || (dec.delta > 0 ? p.sets < best!.sets : p.sets > best!.sets) { best = (di, ei, p.sets) }
                }
            }
            if let b = best {
                let name = data.plan[b.day].exercises[b.ex].name
                data.plan[b.day].exercises[b.ex].sets += dec.delta
                entry.delta = dec.delta; entry.exercise = name; entry.from = b.sets; entry.to = b.sets + dec.delta
            }
        }
        var c = coachState
        c.tune.append(entry)
        if c.tune.count > 80 { c.tune.removeFirst(c.tune.count - 80) }
        data.coach = c
        checkBadges()
        return entry
    }
}
