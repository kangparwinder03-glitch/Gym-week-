import SwiftUI
import Charts

struct ProgressTab: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let sessions = store.data.sessions.filter { $0.setCount > 0 }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summary(sessions)
                weeklyVolume(sessions)
                muscleSets
                personalBests(sessions)
                recent(sessions)
            }
            .padding(16)
            .padding(.bottom, 80)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Progress")
    }

    private func summary(_ sessions: [Session]) -> some View {
        let thisWeek = sessions.filter { $0.day >= Date().weekStart }
        let vol = thisWeek.reduce(0) { $0 + $1.volumeKg }
        return HStack(spacing: 12) {
            tile("\(thisWeek.count)", "workouts this week")
            tile(Units.formatBig(Units.display(vol, unit: store.unit)), "\(store.unit) this week")
            tile("\(Coach.weekStreak(sessions: sessions))", "week streak")
        }
    }

    private func tile(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(v).font(.title2.weight(.black).monospacedDigit()).minimumScaleFactor(0.6).lineLimit(1)
            Text(l).font(.caption).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func weeklyVolume(_ sessions: [Session]) -> some View {
        let start = Date().weekStart
        let weeks: [(Date, Double)] = (0..<8).reversed().map { k in
            let w = start.adding(days: -7 * k)
            let v = sessions.filter { $0.day >= w && $0.day < w.adding(days: 7) }.reduce(0) { $0 + $1.volumeKg }
            return (w, Units.display(v, unit: store.unit))
        }
        return VStack(alignment: .leading, spacing: 10) {
            Text("WEEKLY VOLUME").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.muted)
            Chart {
                ForEach(weeks, id: \.0) { w in
                    BarMark(x: .value("Week", w.0, unit: .weekOfYear), y: .value("Volume", w.1))
                        .foregroundStyle(w.0 == start ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.accent.opacity(0.45)))
                        .cornerRadius(6)
                }
            }
            .frame(height: 160)
            Text("Total weight lifted (weight × reps) each week, in \(store.unit).").font(.caption).foregroundStyle(Theme.muted)
        }
        .card()
    }

    private var muscleSets: some View {
        let rows = Coach.weeklySets(sessions: store.data.sessions)
        return VStack(alignment: .leading, spacing: 10) {
            Text("SETS PER MUSCLE THIS WEEK").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.muted)
            ForEach(rows, id: \.group) { r in
                HStack {
                    Text(ExerciseLibrary.groupName(r.group)).frame(width: 96, alignment: .leading)
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.08))
                            Capsule().fill(r.sets >= 10 ? Theme.good : Theme.accent).frame(width: g.size.width * min(1, r.sets / 20))
                        }
                    }
                    .frame(height: 10)
                    Text("\(Int(r.sets))").font(.subheadline.monospacedDigit().weight(.bold)).frame(width: 28, alignment: .trailing)
                }
                .font(.subheadline)
            }
            Text("10–20 hard sets a week per muscle is the growth zone for most people.").font(.caption).foregroundStyle(Theme.muted)
        }
        .card()
    }

    private func personalBests(_ sessions: [Session]) -> some View {
        let names = Set(sessions.flatMap { $0.exercises.map(\.name) })
        let bests = names.compactMap { n in Coach.bests(n, sessions: sessions).map { (n, $0) } }.sorted { $0.1.e1rm > $1.1.e1rm }
        return VStack(alignment: .leading, spacing: 10) {
            Text("PERSONAL BESTS").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.muted)
            if bests.isEmpty {
                Text("Your best lifts appear here as you train.").foregroundStyle(Theme.muted)
            }
            ForEach(bests.prefix(12), id: \.0) { b in
                NavigationLink {
                    ScrollView { ExerciseHistory(name: b.0).padding() }.background(Theme.bg).navigationTitle(b.0)
                } label: {
                    HStack {
                        Text("🏆")
                        Text(b.0).foregroundStyle(.primary)
                        Spacer()
                        Text("\(store.show(b.1.kg)) \(store.unit) × \(b.1.reps)").font(.subheadline.monospacedDigit().weight(.bold)).foregroundStyle(Theme.accent)
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        .card()
    }

    private func recent(_ sessions: [Session]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("RECENT WORKOUTS").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.muted)
            if sessions.isEmpty { Text("Nothing logged yet.").foregroundStyle(Theme.muted) }
            ForEach(sessions.sorted { $0.day > $1.day }.prefix(10)) { s in
                NavigationLink { SessionDetail(session: s) } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(s.title).font(.headline).foregroundStyle(.primary)
                            Text(s.day.formatted(.dateTime.weekday(.abbreviated).day().month())).font(.caption).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Text("\(s.setCount) sets").font(.subheadline).foregroundStyle(Theme.muted)
                        if s.savedToHealth { Image(systemName: "heart.fill").foregroundStyle(.pink).font(.caption) }
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        .card()
    }
}

struct SessionDetail: View {
    @EnvironmentObject var store: Store
    let session: Session

    var body: some View {
        List {
            Section {
                LabeledContent("Sets", value: "\(session.setCount)")
                LabeledContent("Volume", value: "\(Units.formatBig(Units.display(session.volumeKg, unit: store.unit))) \(store.unit)")
                if let e = session.end { LabeledContent("Time", value: "\(Int(e.timeIntervalSince(session.start) / 60)) min") }
            }
            ForEach(session.exercises) { e in
                Section(e.name) {
                    ForEach(Array(e.sets.enumerated()), id: \.element.id) { i, s in
                        HStack {
                            Text("Set \(i + 1)").foregroundStyle(Theme.muted)
                            Spacer()
                            Text("\(store.show(s.kg)) \(store.unit) × \(s.reps)").monospacedDigit()
                        }
                    }
                }
            }
        }
        .navigationTitle(session.title)
    }
}
