import SwiftUI
import Charts

// MARK: - Muscle scores and recovery, ported from the website

enum MuscleMath {
    /// Sets per muscle in a week: working sets 1, helper sets ½.
    static func scores(_ data: AppData, weekStart ws: Date) -> [String: Double] {
        var sc: [String: Double] = [:]
        for s in data.sessions where s.day >= ws && s.day < ws.adding(days: 7) {
            for e in s.exercises where !e.sets.isEmpty {
                let info = ExerciseLibrary.shared.info(e.name), n = Double(e.sets.count)
                for m in info.primary { sc[m, default: 0] += n }
                for m in info.secondary { sc[m, default: 0] += n * 0.5 }
            }
        }
        return sc
    }

    static func todayMuscles(_ data: AppData) -> Set<String> {
        var out = Set<String>()
        for s in data.sessions where s.day == Date().dayStart {
            for e in s.exercises where !e.sets.isEmpty { ExerciseLibrary.shared.info(e.name).primary.forEach { out.insert($0) } }
        }
        return out
    }

    struct Rec { var p: Double; var need = 0.0, left = 0.0, sets = 0.0, when: Date? = nil, readyAt: Date? = nil, ex: [String] = [] }
    private static let big: Set<String> = ["quads", "hams", "glutes", "lowerBack", "lats", "chest"]
    private static let small: Set<String> = ["biceps", "triceps", "forearms", "calves", "abs", "obliques", "sideDelt", "rearDelt", "rotator", "adductors"]
    private static func needH(_ m: String, _ sets: Double) -> Double { min(96, max(24, 16 + 7 * sets)) * (big.contains(m) ? 1.15 : small.contains(m) ? 0.8 : 1) }

    /// How ready each muscle is (0…1), from how hard and how recently it was trained. Leftover fatigue stacks.
    static func recovery(_ data: AppData, now: Date = Date()) -> [String: Rec] {
        let from = now.addingTimeInterval(-8 * 86400)
        var by: [String: [Date: (t: Date, sets: Double, ex: Set<String>)]] = [:]
        for s in data.sessions {
            for e in s.exercises where !e.sets.isEmpty {
                let t = e.sets.map(\.at).max() ?? s.day.addingTimeInterval(18 * 3600)
                guard t >= from, t <= now.addingTimeInterval(3600) else { continue }
                let info = ExerciseLibrary.shared.info(e.name), n = Double(e.sets.count)
                func add(_ m: String, _ v: Double) {
                    var d = by[m] ?? [:]
                    var x = d[s.day] ?? (t, 0, [])
                    x.t = max(x.t, t); x.sets += v; x.ex.insert(e.name)
                    d[s.day] = x; by[m] = d
                }
                info.primary.forEach { add($0, n) }
                info.secondary.forEach { add($0, n * 0.5) }
            }
        }
        var R: [String: Rec] = [:]
        for m in BodyArt.order {
            let L = (by[m] ?? [:]).values.sorted { $0.t < $1.t }
            guard !L.isEmpty else { R[m] = Rec(p: 1); continue }
            var prev: (t: Date, need: Double, eff: Double)? = nil
            for s in L {
                let left = prev.map { max(0, 1 - s.t.timeIntervalSince($0.t) / ($0.need * 3600)) * $0.eff } ?? 0
                let eff = s.sets + left
                prev = (s.t, needH(m, eff), eff)
            }
            let last = L.last!, need = prev!.need
            let h = now.timeIntervalSince(last.t) / 3600
            R[m] = Rec(p: max(0, min(1, h / need)), need: need, left: max(0, need - h), sets: last.sets, when: last.t,
                       readyAt: last.t.addingTimeInterval(need * 3600), ex: Array(last.ex).sorted())
        }
        return R
    }

    static func label(_ p: Double) -> String { p >= 1 ? "Ready" : p >= 0.8 ? "Almost ready" : p >= 0.45 ? "Recovering" : "Fatigued" }
    static func textColor(_ p: Double) -> Color { Color(hex: p >= 1 ? 0x3ecf6e : p >= 0.8 ? 0x9fd36b : p >= 0.45 ? 0xe8a33d : 0xff6b6b) }
    static func inText(_ r: Rec) -> String {
        if r.p >= 1 { return "ready now" }
        if r.left < 1 { return "ready within the hour" }
        if r.left < 20 { return "ready in \(Int(r.left.rounded(.up))) h" }
        guard let d = r.readyAt else { return "" }
        return "ready " + d.formatted(.dateTime.weekday(.abbreviated)) + " " + d.formatted(.dateTime.hour())
    }
    static func ago(_ t: Date?) -> String {
        guard let t else { return "" }
        let h = Date().timeIntervalSince(t) / 3600
        if h < 1 { return "just now" }
        if h < 24 { return "\(Int(h.rounded())) h ago" }
        let d = Int((h / 24).rounded())
        return d == 1 ? "yesterday" : "\(d) days ago"
    }
}

// MARK: - This week / last week map

struct WeekMapView: View {
    @EnvironmentObject var store: Store
    let last: Bool
    @State private var picked: String?

    var body: some View {
        let s = Theme.skin
        let ws = Date().weekStart.adding(days: last ? -7 : 0)
        let sc = MuscleMath.scores(store.data, weekStart: ws)
        let done = BodyArt.order.filter { (sc[$0] ?? 0) >= 1 }
        let miss = BodyArt.order.filter { (sc[$0] ?? 0) < 1 }
        let top = max(1, done.map { sc[$0] ?? 0 }.max() ?? 1)
        let today = last ? [] : MuscleMath.todayMuscles(store.data)
        let val = { (slug: String, back: Bool) -> Double in BodyArt.muscles(slug, back: back).map { sc[$0] ?? 0 }.max() ?? 0 }
        let fill = { (back: Bool) -> (String) -> Color? in { slug in
            let ms = BodyArt.muscles(slug, back: back)
            if ms.isEmpty { return nil }
            let v = val(slug, back)
            return v >= 1 ? BodyArt.heat(min(1, max(0, (v - 1) / max(1, top - 1)))) : Color(hex: 0x2e62e0)
        } }
        let glow = { (back: Bool) -> (String) -> Bool in { slug in BodyArt.muscles(slug, back: back).contains { today.contains($0) } } }

        VStack(spacing: 12) {
            VStack(spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text("\(done.count)").font(.gwTitle(56))
                    Text("/\(BodyArt.order.count)").font(.gwTitle(26)).foregroundStyle(s.muted)
                }
                GWLabel("Muscle groups trained")
            }
            HStack(spacing: 10) {
                figure("Front", back: false, fill: fill(false), glow: glow(false))
                figure("Back", back: true, fill: fill(true), glow: glow(true))
            }
            .frame(height: 330)
            Text(pickedText(sc)).font(.gw(13.5, .semibold)).foregroundStyle(picked == nil ? s.muted : s.ink).frame(maxWidth: .infinity)
            HStack(spacing: 14) {
                HStack(spacing: 5) { RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0x2e62e0)).frame(width: 14, height: 10); Text("Missed") }
                HStack(spacing: 5) {
                    LinearGradient(colors: [BodyArt.heat(0), BodyArt.heat(0.5), BodyArt.heat(1)], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 90, height: 8).clipShape(Capsule())
                    Text("1 → \(max(2, Int(top.rounded())))+ sets")
                }
            }
            .font(.gw(11.5, .semibold)).foregroundStyle(s.muted)
            if !today.isEmpty { Text("Glowing: trained today").font(.gw(12)).foregroundStyle(s.muted) }
            Text("Body artwork: react-native-body-highlighter © 2022 ELABBASSI Hicham, MIT licence").font(.gw(9.5)).foregroundStyle(s.muted.opacity(0.7))

            if miss.isEmpty {
                Text("Every muscle group hit. Full house.").font(.gw(15, .bold)).foregroundStyle(Theme.good)
            } else {
                chips("Missed \(last ? "last" : "this") week", miss.map { ($0, tip($0)) }, on: false)
            }
            if !done.isEmpty {
                chips("Trained", done.sorted { (sc[$0] ?? 0) > (sc[$1] ?? 0) }.map { m in
                    let n = Int((sc[m] ?? 0).rounded()); return (m, "\(n) set\(n == 1 ? "" : "s")")
                }, on: true)
            }
            Text("A muscle counts as trained once it gets a working set, or two sets as a helper.").font(.gw(12)).foregroundStyle(s.muted)
        }
        .card()
    }

    private func figure(_ t: String, back: Bool, fill: @escaping (String) -> Color?, glow: @escaping (String) -> Bool) -> some View {
        VStack(spacing: 4) {
            BodyFigure(back: back, fill: fill, glow: glow, picked: $picked)
            Text(t.uppercased()).font(.gwLabel(11)).tracking(1.2).foregroundStyle(Theme.skin.muted)
        }
        .frame(maxWidth: .infinity)
    }

    private func pickedText(_ sc: [String: Double]) -> String {
        guard let r = picked else { return "Tap a muscle to see its name" }
        let ms = BodyArt.muscles(r, back: ["upper-back", "lower-back", "gluteal", "hamstring"].contains(r))
        let v = ms.map { sc[$0] ?? 0 }.max() ?? 0
        return (BodyArt.regionName[r] ?? r) + (v >= 1 ? " · \(Units.format(v)) sets" : " · missed")
    }

    private func tip(_ m: String) -> String {
        let mine = store.data.plan.flatMap { $0.exercises.map(\.name) }
        return mine.first { ExerciseLibrary.shared.info($0).primary.contains(m) }.map { "try \($0)" } ?? ""
    }

    private func chips(_ title: String, _ items: [(String, String)], on: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            GWLabel(title)
            FlowLayout(spacing: 6) {
                ForEach(items, id: \.0) { m, sub in
                    HStack(spacing: 5) {
                        Text(ExerciseLibrary.muscleName(m)).font(.gw(13, .bold))
                        if !sub.isEmpty { Text(sub).font(.gw(12)).foregroundStyle(Theme.skin.muted) }
                    }
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Capsule().fill((on ? Color(hex: 0xe23b3b) : Color(hex: 0x2e62e0)).opacity(0.14)))
                    .overlay(Capsule().stroke((on ? Color(hex: 0xe23b3b) : Color(hex: 0x2e62e0)).opacity(0.4)))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Recovery

struct RecoveryView: View {
    @EnvironmentObject var store: Store
    @State private var picked: String?

    var body: some View {
        let s = Theme.skin
        let R = MuscleMath.recovery(store.data)
        let ready = BodyArt.order.filter { (R[$0]?.p ?? 1) >= 1 }
        let rec = BodyArt.order.filter { (R[$0]?.p ?? 1) < 1 }.sorted { (R[$0]?.p ?? 1) < (R[$1]?.p ?? 1) }
        let fill = { (back: Bool) -> (String) -> Color? in { slug in
            let ms = BodyArt.muscles(slug, back: back)
            return ms.isEmpty ? nil : BodyArt.rec(ms.map { R[$0]?.p ?? 1 }.min() ?? 1)
        } }
        let plans = workouts(R)
        VStack(spacing: 12) {
            VStack(spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text("\(ready.count)").font(.custom("Anton-Regular", size: 52)).foregroundStyle(Color(hex: 0x3ecf6e))
                    Text("/\(BodyArt.order.count)").font(.custom("Anton-Regular", size: 24)).foregroundStyle(s.muted)
                }
                GWLabel("Muscles ready to train")
            }
            if let best = plans.first {
                VStack(alignment: .leading, spacing: 4) {
                    Text("BEST TO TRAIN NOW").font(.gwLabel(11)).tracking(1.2).foregroundStyle(Color(hex: 0x3ecf6e))
                    Text(best.title).font(.gwDisplay(24)).gwDayCase()
                    Text("\(Int((best.avg * 100).rounded()))% recovered" + (best.worstP < 1 ? " · \(ExerciseLibrary.muscleName(best.worst)) \(MuscleMath.inText(R[best.worst]!))" : "")).font(.gw(13)).foregroundStyle(s.muted)
                    if plans.count > 1 {
                        ForEach(Array(plans.dropFirst().prefix(3)), id: \.title) { w in
                            HStack {
                                Text(w.title).font(.gw(13.5, .semibold))
                                Spacer()
                                Text("\(Int((w.avg * 100).rounded()))%").font(.gw(13, .bold)).foregroundStyle(MuscleMath.textColor(w.avg))
                            }
                        }
                    }
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(hex: 0x3ecf6e).opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(hex: 0x3ecf6e).opacity(0.35)))
            }
            HStack(spacing: 10) {
                VStack(spacing: 4) { BodyFigure(back: false, fill: fill(false), picked: $picked); Text("FRONT").font(.gwLabel(11)).foregroundStyle(s.muted) }
                VStack(spacing: 4) { BodyFigure(back: true, fill: fill(true), picked: $picked); Text("BACK").font(.gwLabel(11)).foregroundStyle(s.muted) }
            }
            .frame(height: 330)
            Text(pickedText(R)).font(.gw(13.5, .semibold)).foregroundStyle(picked == nil ? s.muted : s.ink).multilineTextAlignment(.center)
            HStack(spacing: 6) {
                Text("Fatigued").font(.gw(11, .semibold))
                LinearGradient(colors: [BodyArt.rec(0), BodyArt.rec(0.4), BodyArt.rec(0.7), BodyArt.rec(1)], startPoint: .leading, endPoint: .trailing).frame(width: 150, height: 8).clipShape(Capsule())
                Text("Ready").font(.gw(11, .semibold))
            }
            .foregroundStyle(s.muted)

            if !rec.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    GWLabel("Still recovering")
                    ForEach(rec, id: \.self) { m in
                        let r = R[m]!
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(ExerciseLibrary.muscleName(m)).font(.gw(14.5, .bold))
                                Spacer()
                                Text(MuscleMath.label(r.p)).font(.gw(12.5, .bold)).foregroundStyle(MuscleMath.textColor(r.p))
                            }
                            GeometryReader { g in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Theme.fg.opacity(0.07))
                                    Capsule().fill(BodyArt.rec(max(0.3, r.p))).frame(width: g.size.width * r.p)
                                }
                            }
                            .frame(height: 5)
                            Text("\(Int((r.p * 100).rounded()))% · \(MuscleMath.inText(r)) · \(Units.format(r.sets)) sets \(MuscleMath.ago(r.when))").font(.gw(11.5)).foregroundStyle(s.muted)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !ready.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    GWLabel("Ready", color: Color(hex: 0x3ecf6e))
                    FlowLayout(spacing: 6) {
                        ForEach(ready, id: \.self) { m in
                            Text(ExerciseLibrary.muscleName(m)).font(.gw(13, .semibold)).foregroundStyle(Color(hex: 0xc9f5d8))
                                .padding(.horizontal, 11).padding(.vertical, 6)
                                .background(Capsule().fill(Color(hex: 0x3ecf6e).opacity(0.1)))
                                .overlay(Capsule().stroke(Color(hex: 0x3ecf6e).opacity(0.35)))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 6) {
                (Text("How it works. ").bold().foregroundColor(s.ink) + Text("Each working set counts 1 for the muscle and ½ for helpers. Hours to recover = 16 + 7 per set (24 to 96 h), longer for big muscles like quads and lats, shorter for small ones like biceps and calves. Training a muscle again before it has recovered stacks the leftover fatigue."))
                    .font(.gw(12.5)).foregroundStyle(s.muted)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 10).strokeBorder(s.line, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
        }
        .card()
    }

    private struct W { let title: String; let avg: Double; let worst: String; let worstP: Double }
    private func workouts(_ R: [String: MuscleMath.Rec]) -> [W] {
        var seen = Set<String>(), out: [W] = []
        for d in store.data.plan where !d.isRest && !seen.contains(d.title) {
            seen.insert(d.title)
            let ms = Array(Set(d.exercises.flatMap { ExerciseLibrary.shared.info($0.name).primary })).filter { R[$0] != nil }
            guard !ms.isEmpty else { continue }
            let avg = ms.reduce(0) { $0 + R[$1]!.p } / Double(ms.count)
            let worst = ms.min { R[$0]!.p < R[$1]!.p }!
            out.append(W(title: d.title, avg: avg, worst: worst, worstP: R[worst]!.p))
        }
        return out.sorted { $0.avg > $1.avg }
    }

    private func pickedText(_ R: [String: MuscleMath.Rec]) -> String {
        guard let r = picked else { return "Tap a muscle to see how ready it is" }
        let ms = BodyArt.muscles(r, back: ["upper-back", "lower-back", "gluteal", "hamstring"].contains(r))
        guard let m = ms.min(by: { (R[$0]?.p ?? 1) < (R[$1]?.p ?? 1) }), let x = R[m] else { return BodyArt.regionName[r] ?? r }
        return "\(BodyArt.regionName[r] ?? r) · \(MuscleMath.label(x.p)) · \(MuscleMath.inText(x))" + (x.ex.isEmpty ? "" : "\nLast: \(x.ex.prefix(2).joined(separator: ", ")) \(MuscleMath.ago(x.when))")
    }
}

// MARK: - Strength lines, per lift

struct StrengthView: View {
    @EnvironmentObject var store: Store
    @State private var pick: String?
    @State private var metric = 0   // 0 est max, 1 top weight, 2 volume, 3 best reps
    @State private var range = 3    // 1M 3M 6M All

    struct Pt: Identifiable { var id: Date { t }; let t: Date; let top: Double; let reps: Int; let est: Double; let vol: Double; let bestReps: Int }

    var body: some View {
        let s = Theme.skin
        let by = lifts()
        let names = by.keys.sorted { (by[$0]!.count, $1) > (by[$1]!.count, $0) }
        VStack(alignment: .leading, spacing: 12) {
            if names.isEmpty {
                Text("No lifts yet").font(.gw(16, .bold))
                Text("Log a few sets on the Workout tab and your strength lines start here.").font(.gw(14)).foregroundStyle(s.muted)
            } else {
                let e = pickName(by: by, names: names)
                let all = by[e]!
                let c = Theme.groupColor(ExerciseLibrary.shared.info(e).group)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(names, id: \.self) { n in
                            Button { pick = n } label: {
                                HStack(spacing: 5) {
                                    Circle().fill(Theme.groupColor(ExerciseLibrary.shared.info(n).group)).frame(width: 7, height: 7)
                                    Text(n).font(.gw(13, .semibold)).lineLimit(1)
                                }
                                .padding(.horizontal, 10).padding(.vertical, 7)
                                .foregroundStyle(n == e ? Color.black : s.ink)
                                .background(Capsule().fill(n == e ? AnyShapeStyle(c) : AnyShapeStyle(Theme.fg.opacity(0.06))))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                let f = all.first!, l = all.last!
                let weeks = Int((l.t.timeIntervalSince(f.t) / (7 * 86400)).rounded())
                VStack(alignment: .leading, spacing: 2) {
                    Text(e).font(.gwDisplay(26)).gwDayCase().modifier(Lean())
                    Text("\(all.count) session\(all.count == 1 ? "" : "s")\(weeks > 0 ? " over \(weeks) week\(weeks == 1 ? "" : "s")" : "") · since \(f.t.formatted(.dateTime.day().month(.abbreviated).year()))").font(.gw(12.5)).foregroundStyle(s.muted)
                }
                SegmentPills(options: ["Est. max", "Top set", "Volume", "Reps"], selection: $metric)
                HStack(spacing: 8) {
                    endBox("Where you started", f)
                    Text("→").font(.gw(20, .bold)).foregroundStyle(s.muted)
                    endBox("Where you are now", l, now: true, color: c)
                }
                if all.count > 1 {
                    let dv = val(l) - val(f)
                    let pc = val(f) > 0 ? Int((dv / val(f) * 100).rounded()) : 0
                    let best = all.max { val($0) < val($1) }!
                    HStack {
                        (Text("Change ") + Text("\(dv >= 0 ? "+" : "−")\(fmt(abs(dv))) \(unit)\(pc != 0 ? " (\(pc > 0 ? "+" : "")\(pc)%)" : "")").bold().foregroundColor(dv > 0 ? Theme.good : dv < 0 ? Theme.hot : s.ink))
                        Spacer()
                        (Text("Best ") + Text("\(fmt(val(best))) \(unit)").bold() + Text(" · \(best.t.formatted(.dateTime.day().month(.abbreviated)))"))
                    }
                    .font(.gw(13)).foregroundStyle(s.muted)
                    SegmentPills(options: ["1M", "3M", "6M", "All"], selection: $range)
                    let days = [30, 91, 182, 0][range]
                    let cut = days > 0 ? Date().addingTimeInterval(-Double(days) * 86400) : .distantPast
                    let pts = { () -> [Pt] in let p = all.filter { $0.t >= cut }; return p.count >= 2 ? p : Array(all.suffix(2)) }()
                    Chart(pts) { p in
                        AreaMark(x: .value("Day", p.t), y: .value("Value", disp(val(p))))
                            .foregroundStyle(LinearGradient(colors: [c.opacity(0.3), c.opacity(0)], startPoint: .top, endPoint: .bottom))
                            .interpolationMethod(.monotone)
                        LineMark(x: .value("Day", p.t), y: .value("Value", disp(val(p))))
                            .foregroundStyle(c).lineStyle(StrokeStyle(lineWidth: 3)).interpolationMethod(.monotone)
                        PointMark(x: .value("Day", p.t), y: .value("Value", disp(val(p)))).foregroundStyle(c).symbolSize(30)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 200)
                } else {
                    Text("Only one session so far. Log \(e) again and your line starts here.").font(.gw(13.5)).foregroundStyle(s.muted)
                }
                Divider().overlay(s.line)
                GWLabel("All your lifts · first session → now")
                ForEach(names.prefix(12), id: \.self) { n in
                    let a = by[n]!, d = a.last!.est - a.first!.est
                    Button { pick = n } label: {
                        HStack {
                            Circle().fill(Theme.groupColor(ExerciseLibrary.shared.info(n).group)).frame(width: 8, height: 8)
                            Text(n).font(.gw(14, .semibold)).foregroundStyle(s.ink).lineLimit(1)
                            Spacer()
                            Text(a.count > 1 ? "\(store.show(a.first!.est)) → \(store.show(a.last!.est))" : "1 session").font(.gw(12.5)).foregroundStyle(s.muted)
                            if a.count > 1 { Text("\(d >= 0 ? "+" : "")\(Int(((d / max(1, a.first!.est)) * 100).rounded()))%").font(.gw(12.5, .bold)).foregroundStyle(d > 0 ? Theme.good : d < 0 ? Theme.hot : s.muted).frame(width: 46, alignment: .trailing) }
                        }
                    }
                    .buttonStyle(.plain)
                }
                Text("Estimated max is what you could lift once, worked out from your best set.").font(.gw(11.5)).foregroundStyle(s.muted)
            }
        }
        .card()
    }

    private func pickName(by: [String: [Pt]], names: [String]) -> String {
        if let p = pick, by[p] != nil { return p }
        if let b = names.first(where: { $0.lowercased().contains("bench") || $0.lowercased().contains("chest press") }) { return b }
        return names[0]
    }

    private var unit: String { metric == 3 ? "reps" : store.unit }
    private func val(_ p: Pt) -> Double { [p.est, p.top, p.vol, Double(p.bestReps)][metric] }
    private func disp(_ v: Double) -> Double { metric == 3 ? v : Units.display(v, unit: store.unit) }
    private func fmt(_ v: Double) -> String { metric == 3 ? "\(Int(v))" : metric == 2 ? Units.formatBig(Units.display(v, unit: store.unit)) : Units.format(Units.display(v, unit: store.unit)) }

    private func endBox(_ t: String, _ p: Pt, now: Bool = false, color: Color = .clear) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(t.uppercased()).font(.gwLabel(10)).foregroundStyle(Theme.skin.muted)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(fmt(val(p))).font(.gwNumber(26)).foregroundStyle(now ? color : Theme.skin.ink)
                Text(unit).font(.gw(12)).foregroundStyle(Theme.skin.muted)
            }
            Text(p.t.formatted(.dateTime.day().month(.abbreviated).year(.twoDigits))).font(.gw(11)).foregroundStyle(Theme.skin.muted)
            Text("\(store.show(p.top)) × \(p.reps)").font(.gw(11.5, .semibold)).foregroundStyle(Theme.skin.muted)
        }
        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(now ? color.opacity(0.1) : Theme.fg.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(now ? color.opacity(0.4) : Theme.fg.opacity(0.06)))
    }

    private func lifts() -> [String: [Pt]] {
        var by: [String: [Pt]] = [:]
        for s in store.data.sessions.sorted(by: { $0.day < $1.day }) {
            for e in s.exercises where !e.sets.isEmpty {
                let top = e.sets.max { ($0.kg, $0.reps) < ($1.kg, $1.reps) }!
                by[e.name, default: []].append(Pt(t: s.day, top: top.kg, reps: top.reps, est: Coach.bestE1(e.sets),
                                                  vol: e.sets.reduce(0) { $0 + $1.kg * Double($1.reps) }, bestReps: e.sets.map(\.reps).max() ?? 0))
            }
        }
        return by
    }
}

