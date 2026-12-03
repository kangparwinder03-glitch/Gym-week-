import SwiftUI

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
                muscleSets(rows)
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
                            Capsule().fill(Color.white.opacity(0.07))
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
                Text(title).font(.gwTitle(18)).textCase(Theme.female ? nil : .uppercase)
                Text(body).font(.gw(15)).foregroundStyle(Theme.muted)
            }
        }
    }
}
