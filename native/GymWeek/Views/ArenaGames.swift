import SwiftUI
import UIKit

// MARK: - Arena › Daily spin (the website's wheel) and Finisher dice (a real ten-sided die)

struct DiceRoll: Codable, Hashable {
    var f: String
    var ids: [String]
    var at = Date()
}

enum Dice {
    struct Face { let id, emoji, name, exercise, kind: String; let goal, xp: Int; let detail: String }
    static let pool: [Face] = [
        Face(id: "lp100", emoji: "🦵", name: "100-rep leg press", exercise: "Leg press", kind: "reps", goal: 100, xp: 2500, detail: "100 reps in total at about half your best weight. Rest only when you have to."),
        Face(id: "pu50", emoji: "🫸", name: "50 push-ups", exercise: "Push-ups", kind: "reps", goal: 50, xp: 1500, detail: "50 push-ups in as few sets as you can."),
        Face(id: "chin", emoji: "🧗", name: "Chin-up max", exercise: "Chin-ups", kind: "sets", goal: 3, xp: 2000, detail: "3 sets of chin-ups to failure. Use the assisted machine if you need to."),
        Face(id: "farm", emoji: "🧳", name: "Farmer's carry", exercise: "Farmer's carry", kind: "sets", goal: 4, xp: 2000, detail: "4 walks of about 40 m with the heaviest dumbbells you can grip."),
        Face(id: "hang", emoji: "🐒", name: "Dead hang", exercise: "Dead hang", kind: "secs", goal: 120, xp: 1500, detail: "Hang from the pull-up bar for 2 minutes in total."),
        Face(id: "wall", emoji: "🧱", name: "Wall sit", exercise: "Wall sit", kind: "secs", goal: 180, xp: 2000, detail: "3 minutes of wall sits in total. Thighs parallel to the floor."),
        Face(id: "lunge", emoji: "🚶", name: "Lunge walk", exercise: "Walking lunges", kind: "reps", goal: 60, xp: 2000, detail: "60 walking-lunge steps holding dumbbells."),
        Face(id: "kb", emoji: "🔔", name: "75 KB swings", exercise: "Kettlebell swing", kind: "reps", goal: 75, xp: 2000, detail: "75 kettlebell swings. Snap your hips, don't squat it."),
        Face(id: "plank", emoji: "🪵", name: "Plank 3 min", exercise: "Plank", kind: "secs", goal: 180, xp: 1500, detail: "3 minutes of plank in total, as few breaks as possible."),
        Face(id: "hlr", emoji: "🦍", name: "Leg raise burn", exercise: "Hanging leg raise", kind: "sets", goal: 3, xp: 1500, detail: "3 sets of hanging leg raises to failure. No swinging."),
        Face(id: "lat100", emoji: "🪽", name: "100 laterals", exercise: "Lateral raises", kind: "reps", goal: 100, xp: 2000, detail: "100 lateral raises in total with light dumbbells."),
        Face(id: "tri", emoji: "💥", name: "Triple drop", exercise: "Tricep pushdown (rope)", kind: "sets", goal: 3, xp: 1500, detail: "1 set to failure, then drop the weight 20% twice. No rest between."),
        Face(id: "c21", emoji: "💪", name: "Curl 21s", exercise: "Standing curl", kind: "sets", goal: 3, xp: 1500, detail: "3 sets of 21s: 7 bottom half, 7 top half, 7 full reps."),
        Face(id: "calf", emoji: "🐂", name: "100 calf raises", exercise: "Calf raises", kind: "reps", goal: 100, xp: 1500, detail: "100 calf raises in total. Pause at the bottom of every rep."),
        Face(id: "dpu", emoji: "💎", name: "Diamond push-ups", exercise: "Diamond push-ups", kind: "sets", goal: 3, xp: 1500, detail: "3 sets of diamond push-ups to failure."),
        Face(id: "ext", emoji: "🔥", name: "Extension burn", exercise: "Leg extension", kind: "sets", goal: 3, xp: 2000, detail: "15 reps, then drop the weight twice and go to failure each time."),
        Face(id: "pd100", emoji: "🪝", name: "Pulldown 100", exercise: "Lat pulldown machine", kind: "reps", goal: 100, xp: 2000, detail: "100 lat pulldown reps in total at a light weight."),
        Face(id: "dips", emoji: "⬇️", name: "Bench dips", exercise: "Bench dips", kind: "sets", goal: 3, xp: 1500, detail: "3 sets of bench dips to failure."),
        Face(id: "sq20", emoji: "🏋️", name: "20-rep squat", exercise: "Machine squat", kind: "big", goal: 20, xp: 2500, detail: "One set of 20 reps at your usual 10-rep weight. Rest-pause if you must."),
        Face(id: "mc", emoji: "⛰️", name: "Mountain climbers", exercise: "Mountain climbers", kind: "sets", goal: 4, xp: 1500, detail: "4 rounds of 40 seconds, as fast as you can.")
    ]
    static let double = Face(id: "double", emoji: "⚡", name: "Double trouble", exercise: "", kind: "double", goal: 0, xp: 0, detail: "Two finishers today, for 1.5× the XP.")
    static let escape = Face(id: "escape", emoji: "🍀", name: "Lucky escape", exercise: "", kind: "escape", goal: 0, xp: 500, detail: "No finisher today. Take the free +500 XP.")
    static func byId(_ id: String) -> Face? { id == "double" ? double : id == "escape" ? escape : pool.first { $0.id == id } }

    /// This week's ten faces: eight finishers, Double trouble and Lucky escape. Same shuffle as the website.
    static func faces(_ week: Date) -> [Face] {
        var h: UInt32 = 2166136261
        for u in ("dice" + Food.iso(week)).utf16 { h ^= UInt32(u); h = h &* 16777619 }
        var seed = h
        var a = pool
        for i in stride(from: a.count - 1, to: 0, by: -1) {
            seed = (seed ^ (seed >> 15)) &* 2246822507
            let j = Int(seed % UInt32(i + 1))
            a.swapAt(i, j)
        }
        var L = Array(a.prefix(8))
        L.insert(double, at: 3)
        L.insert(escape, at: 8)
        return L
    }

    static func unit(_ f: Face) -> String { f.kind == "sets" ? "sets" : f.kind == "secs" ? "sec" : f.kind == "big" ? "reps in one set" : "reps" }

    static func progress(_ f: Face, day: Date, data: AppData) -> (cur: Int, goal: Int, ok: Bool) {
        let sets = data.sessions.first { $0.day == day.dayStart }?.exercises.first { $0.name == f.exercise }?.sets ?? []
        let cur: Int
        switch f.kind {
        case "sets": cur = sets.count
        case "big": cur = sets.map(\.reps).max() ?? 0
        default: cur = sets.reduce(0) { $0 + $1.reps }
        }
        return (cur, f.goal, cur >= f.goal)
    }

    static func xp(_ data: AppData) -> Int {
        var x = 0
        for (k, r) in data.arena?.dice ?? [:] {
            if r.f == "escape" { x += 500; continue }
            guard let d = Food.date(k) else { continue }
            let mult = r.f == "double" ? 1.5 : 1
            for id in r.ids { if let f = byId(id), progress(f, day: d, data: data).ok { x += Int((Double(f.xp) * mult).rounded()) } }
        }
        return x
    }
}

extension Store {
    var todayDice: DiceRoll? { arenaState.dice?[Food.iso(Date())] }
    var trainingToday: Bool { let d = planDay(Date().weekdayIndex); return !d.isRest && !d.exercises.isEmpty }

    func saveDice(_ r: DiceRoll) {
        var a = arenaState
        var d = a.dice ?? [:]
        d[Food.iso(Date())] = r
        let cut = Food.iso(Date().adding(days: -30))
        d = d.filter { $0.key >= cut }
        a.dice = d
        data.arena = a
    }

    func setSpin(_ id: String) {
        var a = arenaState
        var sp = a.spins ?? [:]
        sp[Spin.key(Date())] = SpinEntry(id: id, at: Date())
        a.spins = sp
        data.arena = a
    }

    /// Finisher exercises the dice added to today, which aren't in the saved plan.
    func diceExtras(_ day: PlanDay) -> [PlannedExercise] {
        guard day.id == Date().weekdayIndex, let r = todayDice, r.f != "escape" else { return [] }
        let have = Set(day.exercises.map(\.name))
        return r.ids.compactMap { Dice.byId($0)?.exercise }.filter { !$0.isEmpty && !have.contains($0) }.map { n in
            let i = ExerciseLibrary.shared.info(n)
            return PlannedExercise(id: .stable("dice|" + n), name: n, sets: max(1, i.sets), repLo: i.repLo, repHi: i.repHi)
        }
    }
}

// MARK: Daily spin wheel

struct SpinWheelCard: View {
    @EnvironmentObject var store: Store
    @State private var rot: Double = 0
    @State private var spinning = false
    private static let cols: [UInt32] = [0xff6b6b, 0x4dabf7, 0xffd43b, 0x69db7c, 0xf783ac, 0x9775fa, 0xff922b, 0x38d9a9]

    var body: some View {
        let s = Theme.skin
        let sp = store.todaySpin
        let train = store.trainingToday
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Daily spin").font(.gwDisplay(24)).gwDayCase().modifier(Lean())
                Spacer()
                Text(sp != nil && !spinning ? "SPUN ✓" : train ? "READY" : "REST DAY").font(.gwLabel(12)).tracking(1).foregroundStyle(s.muted)
            }
            if (sp == nil && train) || spinning {
                ZStack(alignment: .top) {
                    wheel.rotationEffect(.degrees(rot))
                    Triangle().fill(s.ink).frame(width: 28, height: 24).offset(y: -6).shadow(color: .black.opacity(0.6), radius: 3, y: 3)
                    Button { spin() } label: {
                        Text("SPIN").font(.custom("Anton-Regular", size: 19)).tracking(0.8).foregroundStyle(.white)
                            .frame(width: 64, height: 64)
                            .background(Circle().fill(spinning ? Color(white: 0.2) : s.accent))
                            .overlay(Circle().stroke(s.ink, lineWidth: 3))
                            .background(Circle().fill(.black.opacity(0.35)).padding(-6))
                            .shadow(color: spinning ? .clear : s.accent.opacity(0.7), radius: 12)
                    }
                    .buttonStyle(.plain).disabled(spinning)
                    .frame(maxHeight: .infinity)
                }
                .frame(width: 290, height: 290)
                .frame(maxWidth: .infinity)
                Text("One spin each training day. It changes today's workout, and your targets show on each exercise.").font(.gw(12.5)).foregroundStyle(s.muted)
            } else if sp == nil {
                Text("Rest day today. Your next spin unlocks on your next training day.").font(.gw(13.5)).foregroundStyle(s.muted)
            }
            if let sp, !spinning, let c = Spin.byId(sp.id) {
                let p = Spin.progress(c, entry: sp, data: store.data)
                let done = p.0 >= p.1
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        Text(c.emoji).font(.system(size: 30))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("TODAY'S SPIN").font(.gwLabel(10.5)).tracking(1.2).foregroundStyle(s.muted)
                            Text(c.name).font(.gw(17, .bold)).foregroundStyle(s.ink)
                        }
                        Spacer()
                        Text("\(done ? "✓ " : "+")\(Units.formatBig(Double(c.xp))) XP").font(.custom("Anton-Regular", size: 17)).foregroundStyle(done ? Theme.good : s.labelColor)
                    }
                    Text(c.detail).font(.gw(13.5)).foregroundStyle(s.muted)
                    Text(done ? "✓ Done" : "\(p.0) of \(p.1) done so far").font(.gw(13, .semibold)).foregroundStyle(done ? Theme.good : s.ink)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(s.bg))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(done ? Theme.good.opacity(0.55) : s.line))
                Text("Your spin targets are on each exercise in the Workout tab. New spin tomorrow.").font(.gw(12.5)).foregroundStyle(s.muted)
            }
        }
        .card()
    }

    private var wheel: some View {
        let n = Spin.all.count, seg = 360.0 / Double(n)
        return ZStack {
            Circle().fill(.black)
            ForEach(0..<n, id: \.self) { i in
                WedgeShape(start: Double(i) * seg - 90, end: Double(i + 1) * seg - 90)
                    .fill(Color(hex: Self.cols[i % Self.cols.count]))
                    .overlay(WedgeShape(start: Double(i) * seg - 90, end: Double(i + 1) * seg - 90).stroke(.black, lineWidth: 2))
                    .padding(6)
                let mid = Double(i) * seg + seg / 2
                VStack(spacing: 0) {
                    Text(Spin.all[i].emoji).font(.system(size: 22)).rotationEffect(.degrees(-mid))
                        .padding(.top, 22)
                    Text(Spin.all[i].short.uppercased()).font(.custom("BarlowCondensed-Bold", size: 13)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: 1)
                        .fixedSize().rotationEffect(.degrees(mid > 180 ? 90 : -90))
                        .padding(.top, 26)
                    Spacer()
                }
                .rotationEffect(.degrees(mid))
            }
        }
        .frame(width: 290, height: 290)
    }

    private func spin() {
        guard !spinning, store.todaySpin == nil else { return }
        let n = Spin.all.count, seg = 360.0 / Double(n)
        let i = Int.random(in: 0..<n)
        let mid = Double(i) * seg + seg / 2
        let base = rot - rot.truncatingRemainder(dividingBy: 360)
        let target = base + 360 * 6 + (360 - mid) + Double.random(in: -seg * 0.3...seg * 0.3)
        spinning = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.timingCurve(0.12, 0.75, 0.12, 1, duration: 4.2)) { rot = target }
        let gen = UISelectionFeedbackGenerator()
        for k in 0..<18 { DispatchQueue.main.asyncAfter(deadline: .now() + pow(Double(k) / 18, 2.2) * 3.8) { gen.selectionChanged() } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.3) {
            store.setSpin(Spin.all[i].id)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation { spinning = false }
        }
    }
}

struct WedgeShape: Shape {
    let start: Double, end: Double
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY)
        p.move(to: c)
        p.addArc(center: c, radius: min(r.width, r.height) / 2, startAngle: .degrees(start), endAngle: .degrees(end), clockwise: false)
        p.closeSubpath()
        return p
    }
}

struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.midX, y: r.maxY)); p.closeSubpath()
        return p
    }
}

// MARK: Finisher dice: a pentagonal trapezohedron drawn by hand, tumbling in a felt box

private typealias V3 = SIMD3<Double>
private struct Q { var w, x, y, z: Double }

private enum D10 {
    static let H = 1.15, Dz = 0.1214
    static let verts: [V3] = {
        var v: [V3] = [V3(0, 0, H), V3(0, 0, -H)]
        for k in 0..<5 {
            let a = Double(k) * 72 * .pi / 180, b = (Double(k) * 72 + 36) * .pi / 180
            v.append(V3(cos(a), sin(a), Dz)); v.append(V3(cos(b), sin(b), -Dz))
        }
        return v
    }()
    struct FaceG { var idx: [Int]; let c: V3; let n: V3; let apex: V3 }
    static let faces: [FaceG] = {
        let U = { (k: Int) in 2 + 2 * (k % 5) }, L = { (k: Int) in 3 + 2 * (k % 5) }
        var F: [[Int]] = []
        for k in 0..<5 { F.append([0, U(k), L(k), U(k + 1)]); F.append([1, L(k), U(k + 1), L(k + 1)]) }
        return F.map { f0 in
            var f = f0
            let c = f.map { verts[$0] }.reduce(V3(0, 0, 0), +) / 4
            var n = nrm(crs(verts[f[1]] - verts[f[0]], verts[f[3]] - verts[f[0]]))
            if dot(n, c) < 0 { n = -n; f.reverse() }
            return FaceG(idx: f, c: c, n: n, apex: verts[f.contains(0) ? 0 : 1])
        }
    }()
    static func dot(_ a: V3, _ b: V3) -> Double { (a * b).sum() }
    static func crs(_ a: V3, _ b: V3) -> V3 { V3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x) }
    static func nrm(_ a: V3) -> V3 { let l = (a * a).sum().squareRoot(); return l == 0 ? a : a / l }
    static func qm(_ a: Q, _ b: Q) -> Q {
        Q(w: a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z, x: a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y,
          y: a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x, z: a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w)
    }
    static func qa(_ ax: V3, _ an: Double) -> Q { let a = nrm(ax), s = sin(an / 2); return Q(w: cos(an / 2), x: a.x * s, y: a.y * s, z: a.z * s) }
    static func qn(_ q: Q) -> Q { let l = (q.w * q.w + q.x * q.x + q.y * q.y + q.z * q.z).squareRoot(); return l == 0 ? q : Q(w: q.w / l, x: q.x / l, y: q.y / l, z: q.z / l) }
    static func rot(_ q: Q, _ v: V3) -> V3 { let p = qm(qm(q, Q(w: 0, x: v.x, y: v.y, z: v.z)), Q(w: q.w, x: -q.x, y: -q.y, z: -q.z)); return V3(p.x, p.y, p.z) }
    static func slerp(_ a: Q, _ b0: Q, _ t: Double) -> Q {
        var b = b0
        var d = a.w * b.w + a.x * b.x + a.y * b.y + a.z * b.z
        if d < 0 { b = Q(w: -b.w, x: -b.x, y: -b.y, z: -b.z); d = -d }
        if d > 0.9995 { return qn(Q(w: a.w + (b.w - a.w) * t, x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t, z: a.z + (b.z - a.z) * t)) }
        let th = acos(d), s = sin(th), k1 = sin((1 - t) * th) / s, k2 = sin(t * th) / s
        return Q(w: a.w * k1 + b.w * k2, x: a.x * k1 + b.x * k2, y: a.y * k1 + b.y * k2, z: a.z * k1 + b.z * k2)
    }
    static func fromTo(_ a0: V3, _ b0: V3) -> Q {
        let a = nrm(a0), b = nrm(b0), d = dot(a, b)
        if d > 0.99999 { return Q(w: 1, x: 0, y: 0, z: 0) }
        if d < -0.99999 { var ax = crs(V3(1, 0, 0), a); if (ax * ax).sum() < 0.01 { ax = crs(V3(0, 1, 0), a) }; return qa(ax, .pi) }
        let c = crs(a, b)
        return qn(Q(w: 1 + d, x: c.x, y: c.y, z: c.z))
    }
    /// The rotation that shows face i to you, point up.
    static func faceQ(_ i: Int) -> Q {
        let f = faces[i]
        let q = fromTo(f.n, V3(0, 0, 1))
        let up = rot(q, f.apex - f.c)
        return qn(qm(qa(V3(0, 0, 1), atan2(up.x, up.y)), q))
    }
}

private final class DiceSim {
    var q = D10.qn(Q(w: 0.9, x: 0.3, y: 0.25, z: 0.1))
    var x = 0.5, y = 0.55, vx = 0.0, vy = 0.0, z = 0.0, vz = 0.0
    var w = V3(0, 0, 0)
    var face = -1
    var roll: (t0: Date, dur: Double, qt: Q, face: Int, qs: Q, xs: (Double, Double))?
    var last = Date()
    var onLand: ((Int) -> Void)?
    var dragging = false

    func step(_ now: Date) {
        let dt = min(1.0 / 30, max(0, now.timeIntervalSince(last))); last = now
        if var r = roll {
            let t = now.timeIntervalSince(r.t0) / r.dur
            if t < 0.62 {
                x += vx * dt; y += vy * dt
                if x < 0.18 || x > 0.82 { vx *= -0.8; x = min(0.82, max(0.18, x)) }
                if y < 0.32 || y > 0.7 { vy *= -0.8; y = min(0.7, max(0.32, y)) }
                vx *= 0.985; vy *= 0.985; vz -= 9.8 * dt; z += vz * dt
                if z < 0 { z = 0; vz = -vz * 0.55 }
                let wl = (w * w).sum().squareRoot()
                if wl > 0.01 { q = D10.qn(D10.qm(D10.qa(w, wl * dt), q)) }
                w *= 0.992
                r.qs = q; r.xs = (x, y); roll = r
            } else if t < 1 {
                let u = (t - 0.62) / 0.38, e = 1 - pow(1 - u, 3)
                q = D10.slerp(r.qs, r.qt, e); z = max(0, z * (1 - e))
                x = r.xs.0 + (0.5 - r.xs.0) * e * 0.6; y = r.xs.1 + (0.52 - r.xs.1) * e * 0.6
            } else {
                q = r.qt; z = 0; w = V3(0, 0, 0); face = r.face; roll = nil
                onLand?(r.face)
            }
        } else if !dragging {
            let wl = (w * w).sum().squareRoot()
            if wl > 0.002 { q = D10.qn(D10.qm(D10.qa(w, wl * dt), q)); w *= 0.95 }
            else if face < 0 { q = D10.qn(D10.qm(D10.qa(V3(0, 1, 0), 0.24 * dt), q)) }
        }
    }

    func start(face i: Int) {
        face = -1
        vx = (Bool.random() ? -1 : 1) * (1.1 + .random(in: 0...0.6)); vy = (Bool.random() ? -1 : 1) * (0.8 + .random(in: 0...0.5))
        vz = 3.2; z = 0.4
        w = V3(.random(in: -7...7), .random(in: -7...7), .random(in: -5...5))
        roll = (Date(), 2.6, D10.faceQ(i), i, q, (x, y))
    }
}

struct FinisherDiceCard: View {
    @EnvironmentObject var store: Store
    @State private var sim = DiceSim()
    @State private var rolling = false
    @State private var lastDrag: CGSize = .zero

    var body: some View {
        let s = Theme.skin
        let L = Dice.faces(Date().weekStart)
        let r = store.todayDice
        let train = store.trainingToday
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Finisher dice").font(.gwDisplay(24)).gwDayCase().modifier(Lean())
                Spacer()
                Text(r != nil && !rolling ? "ROLLED ✓" : train ? "READY" : "REST DAY").font(.gwLabel(12)).tracking(1).foregroundStyle(s.muted)
            }
            ZStack(alignment: .bottomTrailing) {
                TimelineView(.animation) { tl in
                    Canvas { ctx, size in draw(&ctx, size, now: tl.date, faces: L) }
                }
                .frame(height: 260)
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        guard sim.roll == nil else { return }
                        sim.dragging = true
                        let dx = Double(g.translation.width - lastDrag.width), dy = Double(g.translation.height - lastDrag.height)
                        lastDrag = g.translation
                        let a = (dx * dx + dy * dy).squareRoot() * 0.012
                        if a > 0 { let ax = V3(-dy, dx, 0); sim.q = D10.qn(D10.qm(D10.qa(ax, a), sim.q)); sim.w = D10.nrm(ax) * a * 60 }
                    }
                    .onEnded { _ in sim.dragging = false; lastDrag = .zero })
                Text("DRAG TO SPIN").font(.gw(10, .semibold)).tracking(0.8).foregroundStyle(.white.opacity(0.45)).padding(8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(s.line))

            if r == nil || rolling {
                Button(rolling ? "Rolling…" : train ? "🎲 Roll the dice" : "Rolls unlock on training days") { roll(L) }
                    .buttonStyle(BigButtonStyle()).disabled(!train || rolling).opacity(train ? 1 : 0.45)
            } else if let r {
                result(r)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                ForEach(L, id: \.id) { f in
                    let hit = r?.f == f.id && !rolling
                    VStack(spacing: 2) {
                        Text(f.emoji).font(.system(size: 18))
                        Text(f.name).font(.gw(9.5, .semibold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                            .foregroundStyle(hit ? s.ink : s.muted)
                    }
                    .frame(maxWidth: .infinity, minHeight: 54).padding(.horizontal, 2)
                    .background(RoundedRectangle(cornerRadius: 10).fill(hit ? s.accent.opacity(0.18) : .clear))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(hit ? s.accent : s.line))
                }
            }
            Text("One roll each training day. The ten faces change every Monday. Finish it for big XP.").font(.gw(12.5)).foregroundStyle(s.muted)
        }
        .card()
        .onAppear {
            if let r, sim.face < 0, sim.roll == nil, let i = L.firstIndex(where: { $0.id == r.f }) {
                sim.face = i; sim.q = D10.faceQ(i); sim.x = 0.5; sim.y = 0.52
            }
        }
    }

    @ViewBuilder private func result(_ r: DiceRoll) -> some View {
        let s = Theme.skin
        VStack(alignment: .leading, spacing: 10) {
            if r.f == "escape" {
                row("🍀", "Lucky escape", "No finisher today · +500 XP banked")
            } else {
                if r.f == "double" { row("⚡", "Double trouble", "Two finishers · 1.5× XP") }
                ForEach(r.ids, id: \.self) { id in
                    if let f = Dice.byId(id) {
                        let p = Dice.progress(f, day: Date(), data: store.data)
                        VStack(alignment: .leading, spacing: 6) {
                            row(f.emoji, f.name, "\(f.exercise) · +\(Units.formatBig((Double(f.xp) * (r.f == "double" ? 1.5 : 1)).rounded())) XP")
                            Text(f.detail).font(.gw(13)).foregroundStyle(s.muted)
                            HStack {
                                GeometryReader { g in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Theme.fg.opacity(0.08))
                                        Capsule().fill(p.ok ? Theme.good : s.accent).frame(width: g.size.width * min(1, Double(p.cur) / Double(max(1, p.goal))))
                                    }
                                }
                                .frame(height: 7)
                                Text(p.ok ? "✓ Done" : "\(p.cur) / \(p.goal) \(Dice.unit(f))").font(.gw(12.5, .bold)).foregroundStyle(p.ok ? Theme.good : s.ink).fixedSize()
                            }
                        }
                    }
                }
                Text("It's been added to the end of today's workout.").font(.gw(12.5)).foregroundStyle(s.muted)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(s.bg))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(s.line))
    }

    private func row(_ e: String, _ t: String, _ sub: String) -> some View {
        HStack(spacing: 10) {
            Text(e).font(.system(size: 28))
            VStack(alignment: .leading, spacing: 1) {
                Text(t).font(.gw(16, .bold)).foregroundStyle(Theme.skin.ink)
                Text(sub).font(.gw(12.5)).foregroundStyle(Theme.skin.muted)
            }
        }
    }

    private func roll(_ L: [Dice.Face]) {
        guard !rolling, store.todayDice == nil, store.trainingToday else { return }
        let i = Int.random(in: 0..<L.count), f = L[i]
        rolling = true
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        sim.onLand = { _ in
            var ids: [String] = []
            if f.id == "double" {
                var plain = L.filter { $0.kind != "double" && $0.kind != "escape" }
                let a = plain.remove(at: Int.random(in: 0..<plain.count))
                let b = plain[Int.random(in: 0..<plain.count)]
                ids = [a.id, b.id]
            } else if f.id != "escape" { ids = [f.id] }
            store.saveDice(DiceRoll(f: f.id, ids: ids))
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            rolling = false
        }
        sim.start(face: i)
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, now: Date, faces L: [Dice.Face]) {
        sim.step(now)
        let W = Double(size.width), Hh = Double(size.height)
        let zen = Theme.skin.id == "zen"
        let rect = CGRect(origin: .zero, size: size)
        ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: zen ? [Color(hex: 0xefe6d4), Color(hex: 0xd9ccb3)] : [Color(hex: 0x1f3a2c), Color(hex: 0x0b1712)]),
                                                   center: CGPoint(x: W / 2, y: Hh * 0.55), startRadius: 20, endRadius: W * 0.75))
        ctx.stroke(Path(rect.insetBy(dx: 5, dy: 5)), with: .color(zen ? Color(red: 70 / 255, green: 52 / 255, blue: 30 / 255, opacity: 0.25) : .white.opacity(0.08)), lineWidth: 10)
        for i in 0..<40 { ctx.fill(Path(CGRect(x: CGFloat((i * 97) % max(1, Int(W))), y: CGFloat((i * 53) % max(1, Int(Hh))), width: 2, height: 2)), with: .color(.white.opacity(0.025))) }
        let R: Double = min(W, Hh) * 0.2
        let cx = sim.x * W, cy = sim.y * Hh, lift = sim.z * R * 1.4
        ctx.fill(Path(ellipseIn: CGRect(x: cx + R * 0.18 - R * (1.05 - sim.z * 0.2), y: cy + R * 0.85 - R * 0.32, width: 2 * R * (1.05 - sim.z * 0.2), height: R * 0.64)),
                 with: .color(.black.opacity(0.35 * (1 - min(0.7, sim.z * 0.6)))))
        func P(_ v: V3) -> (CGPoint, V3) { let r = D10.rot(sim.q, v), k = 6 / (6 - r.z); return (CGPoint(x: cx + r.x * R * k, y: cy - lift - r.y * R * k), r) }
        let Ld = D10.nrm(V3(-0.45, 0.55, 1))
        let tint = Theme.skin.accent.rgb
        var tops: [(i: Int, n: V3, c: CGPoint)] = []
        for (i, f) in D10.faces.enumerated() {
            let n = D10.rot(sim.q, f.n)
            if n.z <= 0.02 { continue }
            let pts = f.idx.map { P(D10.verts[$0]).0 }
            let sh = 0.3 + 0.7 * max(0, D10.dot(n, Ld))
            let hot = i == sim.face && sim.roll == nil
            let base: [Double] = i % 2 == 1 ? [44, 40, 52] : [30, 28, 38]
            let col = (0..<3).map { j -> Double in
                let b = base[j] * 0.55 + tint[j] * (hot ? 0.75 : 0.32)
                return min(255, (b * (0.45 + sh * 1.05) + sh * 28).rounded()) / 255
            }
            var path = Path(); path.addLines(pts); path.closeSubpath()
            ctx.fill(path, with: .color(Color(red: col[0], green: col[1], blue: col[2])))
            ctx.stroke(path, with: .color(.white.opacity(0.22)), lineWidth: 1.2)
            tops.append((i, n, P(f.c).0))
        }
        for t in tops where t.n.z >= 0.3 && t.i < L.count {
            let f = L[t.i], s = max(0.35, t.n.z)
            var c2 = ctx
            c2.opacity = min(1, (t.n.z - 0.25) * 2.2)
            c2.draw(Text(f.emoji).font(.system(size: R * 0.42 * s)), at: CGPoint(x: t.c.x, y: t.c.y - R * 0.06 * s))
            if t.n.z > 0.82 {
                let name = f.name.count > 14 ? String(f.name.prefix(13)) + "…" : f.name
                c2.draw(Text(name).font(.custom("Barlow-Bold", size: R * 0.15)).foregroundColor(.white), at: CGPoint(x: t.c.x, y: t.c.y + R * 0.3))
            }
        }
    }
}

extension Color {
    /// 0–255 RGB, for mixing in drawings.
    var rgb: [Double] {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        return [Double(r) * 255, Double(g) * 255, Double(b) * 255]
    }
}
