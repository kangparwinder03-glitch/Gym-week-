import Foundation
import SwiftUI

// MARK: - The website's rank system: every week earns or loses RP; RP sets your rank.

enum Rank {
    struct Tier: Identifiable {
        let id: String, name: String, rp: Int, c: UInt32, c2: UInt32
        var color: Color { Color(hex: c) }
        var color2: Color { Color(hex: c2) }
    }
    static let tiers: [Tier] = [
        Tier(id: "rookie", name: "Rookie", rp: 0, c: 0xff3d3d, c2: 0xd9142a),
        Tier(id: "iron", name: "Iron", rp: 300, c: 0xff7a2e, c2: 0xc94f0f),
        Tier(id: "steel", name: "Steel", rp: 800, c: 0x3d8bff, c2: 0x1f5fd1),
        Tier(id: "titanium", name: "Titanium", rp: 1500, c: 0x22d3c5, c2: 0x0f9488),
        Tier(id: "gold", name: "Gold", rp: 2400, c: 0xf5c542, c2: 0xc9930f),
        Tier(id: "diamond", name: "Diamond", rp: 3500, c: 0xa66bff, c2: 0x7a3df0),
        Tier(id: "legend", name: "Legend", rp: 4800, c: 0xff4fd8, c2: 0xc41fa5)
    ]
    static func tier(_ rp: Int) -> Tier { tiers.last { rp >= $0.rp } ?? tiers[0] }

    struct Part { let name: String; let value: Int; let max: Int; let note: String }
    struct Penalty { let name: String; let value: Int; let note: String }
    struct Week {
        var start: Date
        var delta = 0, vol: Double = 0, prevVol: Double = 0, sessions = 0, live = 0
        var skipped = false
        var parts: [Part] = []
        var pens: [Penalty] = []
    }

    private struct Day { var index: Int; var show = 0, time = 0, mins = 0, beat = 0, nb = 0, weak = 0, short = 0, skip = 0, pen = 0 }

    static func sessions(_ data: AppData, week st: Date) -> [Session] {
        data.sessions.filter { $0.day >= st && $0.day < st.adding(days: 7) && $0.setCount > 0 }
    }

    private static func days(_ data: AppData, week st: Date, today: Int) -> [Day] {
        var out: [Day] = []
        for s in sessions(data, week: st).sorted(by: { $0.day < $1.day }) {
            let i = s.day.weekdayIndex
            var d = Day(index: i)
            let n = s.setCount
            d.show = n >= 3 ? 20 : 10
            let end = s.end ?? s.exercises.flatMap(\.sets).map(\.at).max() ?? s.start
            d.mins = max(0, Int(end.timeIntervalSince(s.start) / 60))
            d.time = d.mins >= 60 ? 20 : d.mins >= 45 ? 15 : d.mins >= 30 ? 10 : 0
            for e in s.exercises where !e.sets.isEmpty {
                let lo = data.plan.flatMap(\.exercises).first { $0.name == e.name }?.repLo ?? ExerciseLibrary.shared.info(e.name).repLo
                let tw = e.sets.map(\.kg).max() ?? 0
                let top = e.sets.filter { $0.kg == tw }
                if !top.isEmpty && top.allSatisfy({ $0.reps < lo }) { d.short += 1 }
                guard let p = Coach.lastLog(e.name, before: s.day, sessions: data.sessions)?.1 else { continue }
                let pw = p.sets.map(\.kg).max() ?? 0
                let a = Coach.bestE1(e.sets), b = Coach.bestE1(p.sets)
                if tw > pw + 1e-9 || a > b * 1.005 { d.nb += 1; d.beat += 5 }
                else if tw < pw - 1e-9 && a < b * 0.98 { d.weak += 1 }
            }
            if i < today, let pd = data.plan.first(where: { $0.id == i }), !pd.isRest {
                let done = Set(s.exercises.filter { !$0.sets.isEmpty }.map(\.name))
                d.skip = pd.exercises.filter { !done.contains($0.name) }.count
            }
            d.beat = min(25, d.beat)
            d.pen = min(40, d.weak * 3 + d.short * 2 + d.skip * 5)
            out.append(d)
        }
        return out
    }

    static func week(_ data: AppData, start st: Date, from: Date) -> Week {
        var w = Week(start: st)
        let ss = sessions(data, week: st)
        w.vol = ss.reduce(0) { $0 + $1.volumeKg }
        w.prevVol = sessions(data, week: st.adding(days: -7)).reduce(0) { $0 + $1.volumeKg }
        guard w.vol > 0 else {
            let prevOff = st.adding(days: -7) >= from && w.prevVol == 0
            w.delta = prevOff ? -250 : -150; w.skipped = true
            return w
        }
        let cur = st == Date().weekStart
        let today = cur ? Date().weekdayIndex : 7
        let ds = days(data, week: st, today: today)
        w.sessions = ds.count
        let sp = ds.reduce(0) { $0 + $1.show + $1.time }, bp = ds.reduce(0) { $0 + $1.beat }, nb = ds.reduce(0) { $0 + $1.nb }
        let longest = ds.map(\.mins).max() ?? 0
        let planned = max(1, data.plan.filter { !$0.isRest }.count)
        let cp = Int((30 * min(1, Double(w.sessions) / Double(planned))).rounded())
        var run = 0
        for k in 1...10 { if sessions(data, week: st.adding(days: -7 * k)).isEmpty { break } else { run += 1 } }
        let kp = min(25, run * 5)
        let big = w.prevVol > 0 && w.vol > w.prevVol ? 20 : 0
        let weak = ds.reduce(0) { $0 + $1.weak }, short = ds.reduce(0) { $0 + $1.short }, skip = ds.reduce(0) { $0 + $1.skip }
        let dayPen = ds.reduce(0) { $0 + $1.pen }
        let done = Set(ds.map(\.index))
        let missed = data.plan.filter { !$0.isRest && $0.id < today && !done.contains($0.id) }.count
        let missP = missed * 30
        let fin = !cur
        let smallP = fin && w.prevVol > 0 && w.vol < w.prevVol * 0.9 ? 20 : 0
        let cs = CardioScore.state(data, week: st)
        let cd = min(20, Int((Double(cs.pts) / 5).rounded()))
        let cardP = fin ? (cs.pts < 50 ? 15 : cs.pts < 100 ? 5 : 0) : 0
        let lines = Arena.bingoLines(Arena.bingo(data, week: st)).count
        let bgo = min(75, lines * 5)
        if weak > 0 { w.pens.append(Penalty(name: "Weaker than last time", value: -weak * 3, note: "\(weak) lift\(weak == 1 ? "" : "s") lighter than last time · −3 each")) }
        if short > 0 { w.pens.append(Penalty(name: "Missed your reps", value: -short * 2, note: "\(short) lift\(short == 1 ? "" : "s") never reached the bottom of the rep range · −2 each")) }
        if skip > 0 { w.pens.append(Penalty(name: "Skipped exercises", value: -skip * 5, note: "\(skip) planned exercise\(skip == 1 ? "" : "s") not done · −5 each")) }
        if missed > 0 { w.pens.append(Penalty(name: "Missed training days", value: -missP, note: "\(missed) planned day\(missed == 1 ? "" : "s") with no session · −30 each")) }
        if smallP > 0 { w.pens.append(Penalty(name: "Smaller week", value: -smallP, note: "\(Int(w.vol)) kg vs \(Int(w.prevVol)) kg last week")) }
        if cardP > 0 { w.pens.append(Penalty(name: "Not enough cardio", value: -cardP, note: "\(cs.pts)/100 cardio score")) }
        let plus = sp + bp + bgo
        w.live = plus - dayPen - missP
        w.delta = plus + cp + kp + big + cd - dayPen - missP - smallP - cardP
        w.parts = [
            Part(name: "Sessions", value: sp, max: max(40, planned * 40), note: "\(w.sessions) session\(w.sessions == 1 ? "" : "s") · 20 each, up to +20 for time in the gym" + (longest > 0 ? " (longest \(longest) min)" : "")),
            Part(name: "Beat last time", value: bp, max: max(25, planned * 25), note: nb > 0 ? "\(nb) lift\(nb == 1 ? "" : "s") heavier than last time · +5 each" : "Add even a little weight to a lift: +5 RP"),
            Part(name: "Consistency", value: cp, max: 30, note: "\(min(w.sessions, planned)) of \(planned) training days"),
            Part(name: "Bigger week", value: big, max: 20, note: w.prevVol > 0 ? (big > 0 ? "\(Int(w.vol)) kg vs \(Int(w.prevVol)) kg last week" : "\(max(0, Int((w.prevVol - w.vol + 1).rounded(.up)))) kg more to beat last week") : "Nothing to compare yet"),
            Part(name: "Streak", value: kp, max: 25, note: run > 0 ? "\(run) week\(run == 1 ? "" : "s") in a row before this one" : "Train next week to start a streak"),
            Part(name: "Cardio", value: cd, max: 20, note: "\(cs.pts)/100 cardio score"),
            Part(name: "Gym bingo", value: bgo, max: 75, note: bgo > 0 ? "\(bgo) RP from bingo lines" : "Complete a line on your bingo card: +5 RP")
        ]
        return w
    }

    struct State {
        var rp = 0
        var history: [(start: Date, delta: Int, rp: Int)] = []
        var current: Week?
        var now: Int { max(0, rp + (current?.live ?? 0)) }
    }

    /// Settles every finished week since you started, then adds this week's live RP.
    static func state(_ data: AppData) -> State {
        var st = State()
        guard let first = data.sessions.filter({ $0.setCount > 0 }).map(\.day).min() else { return st }
        let from = first.weekStart
        let cur = Date().weekStart
        var w = from
        var guardN = 0
        while w < cur && guardN < 120 {
            let p = week(data, start: w, from: from)
            st.rp = max(0, st.rp + p.delta)
            st.history.append((w, p.delta, st.rp))
            w = w.adding(days: 7); guardN += 1
        }
        st.current = week(data, start: cur, from: from)
        return st
    }

    /// Level goes up with every kg lifted (1 kg = 1 XP) plus bonus XP, and never drops.
    static func level(_ data: AppData) -> (level: Int, xp: Int, into: Double) {
        let kg = data.sessions.reduce(0) { $0 + $1.volumeKg }
        let x = Arena.xp(data)
        let bonus = x.ghostWins * 750 + x.bingoLines * 500 + x.fullCards * 2000 + x.bosses * 1500 + x.spinXP + x.diceXP + x.cardioXP + x.tunes * 100
        let xp = Int(kg) + bonus
        return (xp / 10000 + 1, xp, Double(xp % 10000) / 10000)
    }
}
