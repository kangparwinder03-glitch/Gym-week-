import SwiftUI
import Charts

struct ProgressTab: View {
    @EnvironmentObject var store: Store
    @State private var seg = UserDefaults.standard.object(forKey: "seg") == nil ? 0 : UserDefaults.standard.integer(forKey: "seg")

    var body: some View {
        let sessions = store.data.sessions.filter { $0.setCount > 0 }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GWHeader()
                GWTitle(text: "Progress")
                SegmentPills(options: ["Arena", "Stats", "Badges"], selection: $seg)
                switch seg {
                case 0:
                    ArenaView()
                case 2:
                    BadgesView()
                default:
                    summary(sessions)
                    weeklyVolume(sessions)
                    personalBests(sessions)
                    recent(sessions)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .gwScreen()
        .toolbar(.hidden, for: .navigationBar)
    }

    private func summary(_ sessions: [Session]) -> some View {
        let thisWeek = sessions.filter { $0.day >= Date().weekStart }
        let vol = thisWeek.reduce(0) { $0 + $1.volumeKg }
        return HStack(spacing: 10) {
            StatTile(value: "\(thisWeek.count)", label: "workouts this week")
            StatTile(value: Units.formatBig(Units.display(vol, unit: store.unit)), label: "\(store.unit) this week")
            StatTile(value: "🔥\(Coach.weekStreak(sessions: sessions))", label: "week streak")
        }
    }

    private func weeklyVolume(_ sessions: [Session]) -> some View {
        let start = Date().weekStart
        let weeks: [(Date, Double)] = (0..<8).reversed().map { k in
            let w = start.adding(days: -7 * k)
            let v = sessions.filter { $0.day >= w && $0.day < w.adding(days: 7) }.reduce(0) { $0 + $1.volumeKg }
            return (w, Units.display(v, unit: store.unit))
        }
        let thisWeek = weeks.last?.1 ?? 0, lastWeek = weeks.dropLast().last?.1 ?? 0
        return VStack(alignment: .leading, spacing: 10) {
            GWLabel("Total lifted this week")
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(Units.formatBig(thisWeek)).font(.gwTitle(44))
                Text(store.unit).font(.gwTitle(22)).foregroundStyle(Theme.muted)
            }
            if lastWeek > 0 {
                let d = thisWeek - lastWeek
                Text("\(d >= 0 ? "+" : "−")\(Units.formatBig(abs(d))) \(store.unit) vs last week").font(.gw(15, .semibold))
                    .foregroundStyle(d >= 0 ? Theme.good : Theme.muted)
            }
            Chart {
                ForEach(weeks, id: \.0) { w in
                    BarMark(x: .value("Week", w.0, unit: .weekOfYear), y: .value("Volume", w.1))
                        .foregroundStyle(w.0 == start ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.accent.opacity(0.35)))
                        .cornerRadius(6)
                }
            }
            .frame(height: 150)
            Text("Weight × reps, added up for each week.").font(.gw(13)).foregroundStyle(Theme.muted)
        }
        .card(tint: Theme.accent)
    }

    private func personalBests(_ sessions: [Session]) -> some View {
        let names = Set(sessions.flatMap { $0.exercises.map(\.name) })
        let bests = names.compactMap { n in Coach.bests(n, sessions: sessions).map { (n, $0) } }.sorted { $0.1.e1rm > $1.1.e1rm }
        return VStack(alignment: .leading, spacing: 12) {
            GWLabel("PB vault", color: Theme.gold)
            if bests.isEmpty {
                Text("Your best lifts appear here as you train.").font(.gw(15)).foregroundStyle(Theme.muted)
            }
            ForEach(bests.prefix(12), id: \.0) { b in
                NavigationLink {
                    ScrollView { ExerciseHistory(name: b.0).padding() }.gwScreen().navigationTitle(b.0)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "trophy.fill").foregroundStyle(Theme.gold)
                        Text(b.0).font(.gw(16, .semibold))
                        Spacer()
                        Text("\(store.show(b.1.kg)) \(store.unit) × \(b.1.reps)").font(.gwButton(17)).foregroundStyle(Theme.accent)
                        Image(systemName: "chevron.right").font(.gw(12)).foregroundStyle(Theme.muted)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .card(tint: Theme.gold)
    }

    private func recent(_ sessions: [Session]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            GWLabel("Recent workouts")
            if sessions.isEmpty { Text("Nothing logged yet.").font(.gw(15)).foregroundStyle(Theme.muted) }
            ForEach(sessions.sorted { $0.day > $1.day }.prefix(10)) { s in
                NavigationLink { SessionDetail(session: s) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.title).font(.gwTitle(18)).gwTitleCase()
                            Text(s.day.formatted(.dateTime.weekday(.abbreviated).day().month())).font(.gw(13)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Text("\(s.setCount) sets").font(.gw(14, .semibold)).foregroundStyle(Theme.muted)
                        if s.savedToHealth { Image(systemName: "heart.fill").foregroundStyle(.pink).font(.gw(12)) }
                        Image(systemName: "chevron.right").font(.gw(12)).foregroundStyle(Theme.muted)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }
}

struct StatTile: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.gwTitle(30)).minimumScaleFactor(0.5).lineLimit(1)
            GWLabel(label).lineLimit(2).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 12)
    }
}

struct SessionDetail: View {
    @EnvironmentObject var store: Store
    let session: Session

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GWTitle(text: session.title)
                HStack(spacing: 10) {
                    StatTile(value: "\(session.setCount)", label: "sets")
                    StatTile(value: Units.formatBig(Units.display(session.volumeKg, unit: store.unit)), label: "\(store.unit) lifted")
                    if let e = session.end { StatTile(value: "\(Int(e.timeIntervalSince(session.start) / 60))", label: "minutes") }
                }
                ForEach(session.exercises) { e in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(e.name).font(.gwTitle(20)).gwTitleCase()
                        ForEach(Array(e.sets.enumerated()), id: \.element.id) { i, s in
                            HStack {
                                Text("Set \(i + 1)").foregroundStyle(Theme.muted)
                                Spacer()
                                Text("\(store.show(s.kg)) \(store.unit) × \(s.reps)").font(.gw(16, .semibold)).monospacedDigit()
                            }
                        }
                    }
                    .card(tint: Theme.groupColor(ExerciseLibrary.shared.info(e.name).group))
                }
            }
            .padding(16)
        }
        .gwScreen()
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }
}
