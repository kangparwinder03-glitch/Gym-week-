import SwiftUI
import UIKit

/// Coach: how much each muscle got this week, what's stalling, and what to do about it.
struct CoachTab: View {
    @EnvironmentObject var store: Store
    @State private var week = 0     // 0 = this week, 1 = last week

    var body: some View {
        let ref = week == 0 ? Date() : Date().adding(days: -7)
        let rows = Coach.weeklySets(sessions: store.data.sessions, weekOf: ref)
        let trained = rows.filter { $0.sets > 0 }.count
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GWHeader()
                GWTitle(text: "Coach")
                SegmentPills(options: ["This week", "Last week"], selection: $week)
                VStack(spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text("\(trained)").font(.gwTitle(64))
                        Text("/\(rows.count)").font(.gwTitle(30)).foregroundStyle(Theme.muted)
                    }
                    GWLabel("Muscle groups trained")
                }
                .frame(maxWidth: .infinity)
                .card(tint: Theme.accent)
                if week == 0 {
                    CoachTrends()
                    TunerCard()
                }
                muscleSets(rows)
                if week == 0 { TuneLog() }
                tips
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .gwScreen()
        .toolbar(.hidden, for: .navigationBar)
    }

    private func muscleSets(_ rows: [(group: String, sets: Double)]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                GWLabel("Sets per muscle · helpers count ½")
                Spacer()
                Text("10–20 grows").font(.gwLabel(12)).foregroundStyle(Theme.good)
            }
            ForEach(rows, id: \.group) { r in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(ExerciseLibrary.groupName(r.group)).font(.gw(16, .semibold))
                        Spacer()
                        Text(Coach.volumeAdvice(r.sets)).font(.gw(13)).foregroundStyle(r.sets >= 10 && r.sets <= 20 ? Theme.good : Theme.muted)
                        Text(Units.format(r.sets)).font(.gwNumber(18)).frame(width: 36, alignment: .trailing)
                    }
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.fg.opacity(0.07))
                            Rectangle().fill(Theme.good.opacity(0.18)).frame(width: g.size.width * 0.5).offset(x: g.size.width * 0.5)
                            Capsule().fill(r.sets >= 10 ? AnyShapeStyle(Theme.good) : AnyShapeStyle(Theme.gradient))
                                .frame(width: max(0, g.size.width * min(1, r.sets / 20)))
                        }
                        .clipShape(Capsule())
                    }
                    .frame(height: 8)
                }
            }
        }
        .card()
    }

    /// Plain-English coaching from your own logs.
    private var tips: some View {
        let sessions = store.data.sessions.filter { $0.setCount > 0 }.sorted { $0.day < $1.day }
        var stalled: [String] = []
        let names = Set(sessions.flatMap { $0.exercises.map(\.name) })
        for n in names.sorted() {
            let bests = sessions.compactMap { s in s.exercises.first { $0.name == n }.map { $0.sets.map { Coach.e1rm($0.kg, $0.reps) }.max() ?? 0 } }
            if bests.count >= 3, let last = bests.last, last <= (bests.dropLast().suffix(2).max() ?? 0) { stalled.append(n) }
        }
        let low = Coach.weeklySets(sessions: store.data.sessions).filter { $0.sets > 0 && $0.sets < 10 }.map { ExerciseLibrary.groupName($0.group) }
        return VStack(alignment: .leading, spacing: 14) {
            GWLabel("Your coach says", color: Theme.accent)
            if stalled.isEmpty && low.isEmpty {
                tip("checkmark.seal.fill", Theme.good, "You're on track", "Keep beating last time by one rep or a little weight. That's how muscle is built.")
            }
            ForEach(stalled.prefix(3), id: \.self) { n in
                tip("pause.circle.fill", Theme.gold, "\(n) has stalled", "No progress for 3 sessions. Try 1 extra set, a slower lowering phase, or swap to a similar machine for 3 weeks.")
            }
            if !low.isEmpty {
                tip("arrow.up.circle.fill", Theme.accent, "More sets for \(low.prefix(3).joined(separator: ", "))", "These are under 10 hard sets this week. Add 2–4 sets to grow faster.")
            }
            tip("bed.double.fill", Color(red: 0.6, green: 0.45, blue: 0.9), "Sleep and protein", "Aim for 7–9 hours and protein at every meal. That's when the muscle you trained gets built.")
        }
        .card()
    }

    private func tip(_ icon: String, _ c: Color, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.system(size: 22)).foregroundStyle(c)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.gwTitle(18)).gwTitleCase()
                Text(body).font(.gw(15)).foregroundStyle(Theme.muted)
            }
        }
    }
}

// MARK: - Lift trends and deloads (the website's Coach card)

struct CoachTrends: View {
    @EnvironmentObject var store: Store
    @State private var showAll = false

    var body: some View {
        let reports = Coach.liftReports(data: store.data)
        let count = { (t: Coach.Trend) in reports.filter { $0.trend == t }.count }
        let tw = Coach.weekVolume(store.data.sessions, weekStart: Date().weekStart)
        let lw = Coach.weekVolume(store.data.sessions, weekStart: Date().weekStart.adding(days: -7))
        let reasons = Coach.deloadReasons(data: store.data, reports: reports)
        let deloadOn = Coach.isDeload(Date())
        let skipped = store.coachState.skipWeeks.contains(Date().weekStart)
        let run = Coach.hardWeeks(data: store.data)
        let newCount = count(.new)

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                GWLabel("Your lifts", color: Theme.accent)
                Spacer()
                Text("Last 6 weeks").font(.gw(12)).foregroundStyle(Theme.muted)
            }
            if reports.isEmpty {
                Text("Log a few sessions and your coach will start tracking each lift.").font(.gw(15)).foregroundStyle(Theme.muted)
            } else {
                HStack(spacing: 8) {
                    pill("\(count(.up))", "going up", Theme.good)
                    pill("\(count(.flat))", "holding", Theme.muted)
                    pill("\(count(.stalled) + count(.dropping))", "stalled or dropping", count(.stalled) + count(.dropping) > 0 ? Theme.hot : Theme.muted)
                }
                Text(volumeLine(tw: tw, lw: lw, newCount: newCount)).font(.gw(15)).foregroundStyle(Theme.muted)

                deloadBox(on: deloadOn, reasons: skipped ? [] : reasons, run: run)

                VStack(spacing: 0) {
                    ForEach(Array((showAll ? reports : Array(reports.prefix(6))).enumerated()), id: \.element.id) { i, r in
                        if i > 0 { Divider().overlay(Theme.line) }
                        row(r)
                    }
                }
                if reports.count > 6 {
                    Button(showAll ? "Show less" : "Show all \(reports.count) lifts") { withAnimation { showAll.toggle() } }
                        .font(.gw(14, .bold)).foregroundStyle(Theme.accent)
                }
                Text("\"Next\" matches the target on your exercise cards.").font(.gw(12)).foregroundStyle(Theme.muted)
            }
        }
        .card()
    }

    private func volumeLine(tw: Double, lw: Double, newCount: Int) -> String {
        let u = store.unit
        let thisWeek: String = Units.formatBig(Units.display(tw, unit: u))
        var s = "This week \(thisWeek) \(u)"
        if lw > 0 {
            let lastWeek: String = Units.formatBig(Units.display(lw, unit: u))
            let pct: Int = Int(((tw - lw) / lw * 100).rounded())
            let sign = tw >= lw ? "+" : ""
            s += " · last week \(lastWeek) \(u) (\(sign)\(pct)%)"
        } else {
            s += " · nothing from last week to compare"
        }
        if newCount > 0 {
            let verb = newCount == 1 ? " needs" : "s need"
            s += ". \(newCount) lift\(verb) another session before I can judge the trend."
        } else {
            s += "."
        }
        return s
    }

    private func pill(_ n: String, _ label: String, _ c: Color) -> some View {
        VStack(spacing: 0) {
            Text(n).font(.gwNumber(26)).foregroundStyle(c)
            Text(label).font(.gw(11, .semibold)).foregroundStyle(Theme.muted).multilineTextAlignment(.center).lineLimit(2)
        }
        .frame(maxWidth: .infinity, minHeight: 64)
        .well(radius: 14)
    }

    @ViewBuilder private func deloadBox(on: Bool, reasons: [String], run: Int) -> some View {
        if on {
            box("🧘", "Deload week on", "Half the sets, about 10% lighter, stop 3–4 reps short of failure. Your targets already show the lighter weights.", Theme.good) {
                Button("Cancel deload") { store.setDeload(false) }.font(.gw(14, .bold)).foregroundStyle(Theme.accent)
            }
        } else if !reasons.isEmpty {
            box("🔋", "Deload recommended", Self.sentence(reasons.joined(separator: ", ")) + ". A lighter week now means bigger lifts after.", Theme.hot) {
                HStack {
                    Button("Make this a deload week") { store.setDeload(true); UINotificationFeedbackGenerator().notificationOccurred(.success) }.buttonStyle(PillButtonStyle())
                    Button("Not now") { store.skipDeload() }.font(.gw(14, .bold)).foregroundStyle(Theme.muted)
                }
            }
        } else {
            box("✅", "No deload needed", Self.runText(run) + "Keep pushing.", Theme.good) { EmptyView() }
        }
    }

    static func sentence(_ t: String) -> String { t.prefix(1).uppercased() + String(t.dropFirst()) }
    static func runText(_ run: Int) -> String {
        guard run > 0 else { return "" }
        let plural = run == 1 ? "" : "s"
        return "\(run) hard week\(plural) in a row. "
    }

    private func box<A: View>(_ icon: String, _ title: String, _ text: String, _ c: Color, @ViewBuilder actions: () -> A) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Text(icon).font(.system(size: 24))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.gw(16, .bold))
                    Text(text).font(.gw(14)).foregroundStyle(Theme.muted)
                }
            }
            actions()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: min(14, Theme.skin.radius), style: .continuous).fill(c.opacity(0.1)))
        .overlay(RoundedRectangle(cornerRadius: min(14, Theme.skin.radius), style: .continuous).stroke(c.opacity(0.45)))
    }

    private func detail(_ r: Coach.LiftReport) -> String {
        var s: String = r.trend.label
        if r.sessions > 1 {
            let sign = r.pct >= 0 ? "+" : ""
            let pct: Int = Int((r.pct * 100).rounded())
            let n: Int = min(4, r.sessions)
            s += " · \(sign)\(pct)% over \(n) sessions"
        }
        let top: String = store.show(r.topKg)
        s += " · last \(top)×\(r.topReps)"
        return s
    }

    private func row(_ r: Coach.LiftReport) -> some View {
        HStack(spacing: 10) {
            Text(r.trend.icon).font(.system(size: 20)).frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(r.exercise).font(.gw(15, .bold)).lineLimit(1)
                Text(detail(r))
                    .font(.gw(12.5)).foregroundStyle(Theme.muted).lineLimit(2)
            }
            Spacer(minLength: 4)
            if let n = r.next {
                VStack(alignment: .trailing, spacing: 0) {
                    Text("NEXT").font(.gwLabel(10)).foregroundStyle(Theme.muted)
                    Text("\(store.show(n.kg)) × \(n.reps)").font(.gwNumber(17)).foregroundStyle(Theme.accent)
                }
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Volume tuner: rate the pump and soreness, and the plan adjusts by one set

struct TunerCard: View {
    @EnvironmentObject var store: Store
    @State private var pump: [String: Int] = [:]
    @State private var sore: [String: Int] = [:]
    @State private var results: [TuneEntry] = []

    var body: some View {
        if let rate = Coach.toRate(data: store.data) {
            let session = rate.session, groups = rate.groups
            VStack(alignment: .leading, spacing: 12) {
                GWLabel("Tune your volume", color: Theme.accent)
                Text("How did each muscle feel in \(session.day.formatted(.dateTime.weekday(.wide))) \(session.title.lowercased())? Your plan gains or loses a set to match. +100 XP each.")
                    .font(.gw(14)).foregroundStyle(Theme.muted)
                ForEach(groups, id: \.self) { g in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Circle().fill(Theme.groupColor(g)).frame(width: 10, height: 10)
                            Text(ExerciseLibrary.groupName(g)).font(.gwTitle(18)).gwTitleCase()
                        }
                        choice("Pump", ["Low", "Good", "Great"], value: pump[g]) { pump[g] = $0; submit(g, session.day) }
                        choice("Sore before today?", ["Recovered early", "Just in time", "Still sore"], value: sore[g]) { sore[g] = $0; submit(g, session.day) }
                    }
                    .padding(12)
                    .well(radius: 14)
                }
            }
            .card(tint: Theme.accent)
        }
        ForEach(results) { r in
            HStack(alignment: .top, spacing: 10) {
                Text(r.delta > 0 ? "⬆️" : r.delta < 0 ? "⬇️" : "➖")
                VStack(alignment: .leading, spacing: 2) {
                    Text(Self.headline(r)).font(.gw(14, .bold))
                    Text(CoachTrends.sentence(r.why) + ".").font(.gw(14)).foregroundStyle(Theme.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(padding: 12)
        }
    }

    static func headline(_ r: TuneEntry) -> String {
        if r.delta > 0 { return "+1 set on \(r.exercise) (\(r.from)→\(r.to))" }
        if r.delta < 0 { return "−1 set on \(r.exercise) (\(r.from)→\(r.to))" }
        return ExerciseLibrary.groupName(r.group) + ": no change"
    }

    private func choice(_ title: String, _ options: [String], value: Int?, set: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.gw(12.5, .semibold)).foregroundStyle(Theme.muted)
            HStack(spacing: 6) {
                ForEach(Array(options.enumerated()), id: \.offset) { i, o in
                    Button { set(i + 1) } label: {
                        Text(o).font(.gw(13, .bold)).lineLimit(1).minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .foregroundStyle(value == i + 1 ? Theme.onAccent : Theme.ink)
                            .background(Capsule().fill(value == i + 1 ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.fg.opacity(0.06))))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func submit(_ g: String, _ day: Date) {
        guard let p = pump[g], let r = sore[g] else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let e = store.rate(group: g, pump: p, sore: r, sessionDay: day)
        withAnimation { results.insert(e, at: 0) }
        pump[g] = nil; sore[g] = nil
    }
}

struct TuneLog: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let log = store.coachState.tune.suffix(5).reversed()
        if !log.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                GWLabel("Recent tuning")
                ForEach(Array(log)) { x in
                    HStack(spacing: 6) {
                        Text(x.day.formatted(.dateTime.weekday(.abbreviated).day())).font(.gw(13)).foregroundStyle(Theme.muted).frame(width: 52, alignment: .leading)
                        Text(ExerciseLibrary.groupName(x.group)).font(.gw(14, .bold))
                        Text(x.delta > 0 ? "+1 set on \(x.exercise)" : x.delta < 0 ? "−1 set on \(x.exercise)" : "held").font(.gw(14)).foregroundStyle(Theme.muted).lineLimit(1)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }
}
