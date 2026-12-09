import SwiftUI

// MARK: - Progress › Journey: your treadmill walks move you along a route (the website's Journey)

struct JourneyStop: Codable, Hashable { var name: String; var km: Double }
struct Journey: Codable, Hashable, Identifiable {
    var id: String
    var from: String
    var to: String
    var km: Double
    var stops: [JourneyStop]
    var start: String   // yyyy-MM-dd
}

enum JourneyKit {
    /// Land's End to John o' Groats, in miles from the start.
    static let lejog: [(String, Double)] = [("Land's End", 0), ("Penzance", 10), ("Truro", 36), ("Bodmin", 60), ("Launceston", 82), ("Okehampton", 101), ("Exeter", 124), ("Taunton", 157), ("Bridgwater", 168), ("Bristol", 203), ("Gloucester", 238), ("Worcester", 268), ("Shrewsbury", 318), ("Whitchurch", 338), ("Warrington", 378), ("Preston", 410), ("Lancaster", 432), ("Kendal", 454), ("Penrith", 480), ("Carlisle", 499), ("Gretna — Scotland!", 509), ("Moffat", 548), ("Glasgow", 603), ("Loch Lomond", 625), ("Crianlarich", 652), ("Glencoe", 690), ("Fort William", 712), ("Fort Augustus", 744), ("Inverness", 780), ("Dingwall", 796), ("Helmsdale", 834), ("Wick", 860), ("John o' Groats", 874)]
    static let lejogMi = 874.0

    /// Kilometres walked on the treadmill per day.
    static func walkKm(_ w: WalkLog) -> Double { (w.kmh ?? 0) * w.min / 60 }
    static func walkSince(_ data: AppData, _ iso: String) -> Double {
        (data.walk ?? [:]).filter { $0.key >= iso }.values.reduce(0) { $0 + walkKm($1) }
    }
    static func yearKm(_ data: AppData, year: Int) -> (total: Double, months: [Double]) {
        var months = Array(repeating: 0.0, count: 12)
        for (k, w) in data.walk ?? [:] {
            guard let d = Food.date(k), Calendar.current.component(.year, from: d) == year else { continue }
            months[Calendar.current.component(.month, from: d) - 1] += walkKm(w)
        }
        return (months.reduce(0, +), months)
    }
}

struct JourneyView: View {
    @EnvironmentObject var store: Store
    @State private var showNew = false
    @State private var from = ""
    @State private var to = ""
    @State private var dist = ""
    @State private var err = ""
    @State private var armed: String?

    private var mi: Bool { (store.data.dist ?? "mi") != "km" }
    private var u: String { mi ? "mi" : "km" }
    private func out(_ km: Double) -> Double { mi ? km / 1.609344 : km }
    private func f1(_ v: Double) -> String { Units.format((v * 10).rounded() / 10) }

    var body: some View {
        let s = Theme.skin
        let J = store.data.journeys ?? []
        let hideLejog = store.data.jyHideLejog ?? false
        let act = store.data.jyActive ?? (hideLejog ? J.first?.id : "lejog")
        VStack(alignment: .leading, spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    if !hideLejog { chip("Land's End → John o' Groats", on: act == "lejog") { store.data.jyActive = "lejog" } }
                    ForEach(J) { j in chip("\(j.from) → \(j.to)", on: act == j.id) { store.data.jyActive = j.id } }
                    chip(showNew ? "✕ Close" : "+ New journey", on: false, add: true) { withAnimation { showNew.toggle() } }
                }
            }
            if showNew { newForm }
            if let j = J.first(where: { $0.id == act }) {
                manage(j.id, "\(j.from) → \(j.to)")
                custom(j)
            } else if !hideLejog {
                manage("lejog", "Land's End → John o' Groats")
                lejog
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("No journeys yet").font(.gwTitle(20)).gwTitleCase()
                    Text("Tap + New journey to plan a walk between any two places. Your treadmill walks move you along it.").font(.gw(14)).foregroundStyle(s.muted)
                    Button("Bring back Land's End → John o' Groats") { store.data.jyHideLejog = false; store.data.jyActive = "lejog" }.font(.gw(14, .semibold)).foregroundStyle(s.accent)
                }
                .card()
            }
        }
    }

    private func chip(_ t: String, on: Bool, add: Bool = false, _ act: @escaping () -> Void) -> some View {
        let s = Theme.skin
        return Button(action: act) {
            Text(t).font(.gw(13, .semibold)).lineLimit(1)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .foregroundStyle(on ? s.onAccent : s.ink)
                .background(Capsule().fill(on ? AnyShapeStyle(s.accent) : AnyShapeStyle(Theme.fg.opacity(0.06))))
                .overlay(Capsule().stroke(add ? s.accent.opacity(0.6) : .clear, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
        }
        .buttonStyle(.plain)
    }

    private func manage(_ id: String, _ label: String) -> some View {
        let s = Theme.skin
        return HStack {
            Text(label).font(.gw(14, .semibold)).foregroundStyle(s.ink).lineLimit(1)
            Spacer()
            Button(armed == id ? "Tap again to delete" : (id == "lejog" ? "Remove" : "Delete journey")) {
                if armed == id {
                    if id == "lejog" { store.data.jyHideLejog = true } else { store.data.journeys?.removeAll { $0.id == id } }
                    store.data.jyActive = nil; armed = nil
                } else { armed = id; DispatchQueue.main.asyncAfter(deadline: .now() + 3) { if armed == id { armed = nil } } }
            }
            .font(.gw(12.5, .semibold)).foregroundStyle(armed == id ? Color(hex: 0xff6b6b) : s.muted)
        }
    }

    private var newForm: some View {
        let s = Theme.skin
        return VStack(alignment: .leading, spacing: 8) {
            Text("Plan a new journey").font(.gwTitle(19)).gwTitleCase()
            Text("Type a start, an end and the walking distance. A maps app will tell you the distance.").font(.gw(13)).foregroundStyle(s.muted)
            TextField("From, e.g. London", text: $from).font(.gw(16)).padding(.horizontal, 12).frame(height: 46).well()
            TextField("To, e.g. Brighton", text: $to).font(.gw(16)).padding(.horizontal, 12).frame(height: 46).well()
            TextField("Walking distance (\(u))", text: $dist).keyboardType(.decimalPad).font(.gw(16)).padding(.horizontal, 12).frame(height: 46).well()
            if !err.isEmpty { Text(err).font(.gw(13)).foregroundStyle(Color(hex: 0xff6b6b)) }
            Button("Start this journey") { create() }.buttonStyle(BigButtonStyle())
        }
        .card()
    }

    private func create() {
        let f = from.trimmingCharacters(in: .whitespaces), t = to.trimmingCharacters(in: .whitespaces)
        guard !f.isEmpty, !t.isEmpty else { err = "Type both a start and an end."; return }
        guard let d = Double(dist.replacingOccurrences(of: ",", with: ".")), d > 0, d <= 20000 else { err = "Type the walking distance, e.g. 120."; return }
        let km = mi ? d * 1.609344 : d
        let j = Journey(id: UUID().uuidString, from: String(f.prefix(40)), to: String(t.prefix(40)), km: km, stops: [JourneyStop(name: String(f.prefix(60)), km: 0), JourneyStop(name: String(t.prefix(60)), km: km)], start: Food.iso(Date()))
        var all = store.data.journeys ?? []
        all.append(j)
        store.data.journeys = all
        store.data.jyActive = j.id
        from = ""; to = ""; dist = ""; err = ""; showNew = false
    }

    private func custom(_ j: Journey) -> some View {
        let s = Theme.skin
        let done = JourneyKit.walkSince(store.data, j.start), cur = min(done, j.km), pct = j.km > 0 ? cur / j.km : 0
        let hi = j.stops.lastIndex { cur >= $0.km } ?? 0
        let next = j.stops[min(hi + 1, j.stops.count - 1)], toNext = max(0, next.km - cur), fin = done >= j.km
        let days = max(1, Int((Date().timeIntervalSince(Food.date(j.start) ?? Date()) / 86400).rounded(.up)))
        let pace = done / Double(days)
        let eta: Date? = !fin && pace > 0 ? Date().addingTimeInterval((j.km - done) / pace * 86400) : nil
        return VStack(alignment: .leading, spacing: 12) {
            Text("\(j.from) to \(j.to) · since \(Food.date(j.start)?.formatted(.dateTime.day().month(.abbreviated)) ?? j.start)").font(.gw(13)).foregroundStyle(s.muted)
            VStack(alignment: .leading, spacing: 8) {
                (Text(f1(out(done))).font(.custom("Anton-Regular", size: 40)) + Text(" \(u) walked of \(Int(out(j.km).rounded()))").font(.gw(14)).foregroundColor(s.muted)).foregroundStyle(s.ink)
                bar(pct)
                HStack { Text("\(Int((pct * 100).rounded()))% of the way"); Spacer(); Text(fin ? "Finished!" : "\(Int(out(j.km - cur).rounded())) \(u) to go") }.font(.gw(13)).foregroundStyle(s.muted)
                if fin { (Text("🎉 You made it to ") + Text(j.to).bold() + Text("!")).font(.gw(15)) }
                else { (Text("📍 You're past ") + Text(j.stops[hi].name).bold() + Text(" — ") + Text("\(Int(out(toNext).rounded())) \(u)").bold() + Text(" to \(next.name).")).font(.gw(15)) }
                if let eta, done > 0 { Text("At this pace: \(j.to) by \(eta.formatted(.dateTime.day().month(.wide).year())).").font(.gw(13)).foregroundStyle(s.muted) }
                if done == 0 { Text("Log a walk with a speed and it'll move you along the route.").font(.gw(13)).foregroundStyle(s.muted) }
            }
            .card()
            route(j.stops.map { ($0.name, out($0.km)) }, here: hi, any: done > 0)
        }
    }

    private var lejog: some View {
        let s = Theme.skin
        let yr = Calendar.current.component(.year, from: Date())
        let T = JourneyKit.yearKm(store.data, year: yr)
        let mi = T.total / 1.609, laps = Int(mi / JourneyKit.lejogMi), cur = mi - Double(laps) * JourneyKit.lejogMi
        let hereIdx = JourneyKit.lejog.lastIndex { cur >= $0.1 } ?? 0
        let next = JourneyKit.lejog[min(hereIdx + 1, JourneyKit.lejog.count - 1)]
        let toNext = max(0, next.1 - cur), toGo = JourneyKit.lejogMi - cur
        let pct = min(1, cur / JourneyKit.lejogMi)
        let doy = max(1, Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1)
        let pace = mi / Double(doy)
        let eta: Date? = pace > 0 ? Date().addingTimeInterval(toGo / pace * 86400) : nil
        let routeOut = { (m: Double) in self.mi ? m : m * 1.609 }
        return VStack(alignment: .leading, spacing: 12) {
            Text("\(String(yr)) · Land's End to John o' Groats · walking").font(.gw(13)).foregroundStyle(s.muted)
            VStack(alignment: .leading, spacing: 8) {
                (Text(f1(out(T.total))).font(.custom("Anton-Regular", size: 40)) + Text(" \(u) walked this year").font(.gw(14)).foregroundColor(s.muted)).foregroundStyle(s.ink)
                bar(pct)
                HStack { Text("\(Int((pct * 100).rounded()))% of the way" + (laps > 0 ? " · lap \(laps + 1)" : "")); Spacer(); Text("\(Int(routeOut(toGo).rounded())) \(u) to go") }.font(.gw(13)).foregroundStyle(s.muted)
                if laps > 0 { Text("🏴 You've done the full end-to-end \(laps) time\(laps > 1 ? "s" : "") this year!").font(.gw(15)) }
                (Text("📍 You're past ") + Text(JourneyKit.lejog[hereIdx].0).bold() + Text(hereIdx < JourneyKit.lejog.count - 1 ? " — " : ".") + Text(hereIdx < JourneyKit.lejog.count - 1 ? "\(Int(routeOut(toNext).rounded())) \(u)" : "").bold() + Text(hereIdx < JourneyKit.lejog.count - 1 ? " to \(next.0)." : "")).font(.gw(15))
                if let eta, mi > 0 { Text("At this pace: John o' Groats by \(eta.formatted(.dateTime.day().month(.wide).year())).").font(.gw(13)).foregroundStyle(s.muted) }
                if T.total == 0 { Text("Log a walk with a speed and it'll move you along the route.").font(.gw(13)).foregroundStyle(s.muted) }
            }
            .card()
            VStack(alignment: .leading, spacing: 8) {
                Text("DISTANCE BY MONTH").font(.gwLabel(11)).tracking(1).foregroundStyle(s.muted)
                let mx = max(0.001, T.months.max() ?? 0)
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(0..<12, id: \.self) { i in
                        VStack(spacing: 4) {
                            Spacer(minLength: 0)
                            RoundedRectangle(cornerRadius: 2).fill(s.accent).frame(height: max(T.months[i] > 0 ? 3 : 0, T.months[i] / mx * 70))
                            Text(["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"][i]).font(.gw(11)).foregroundStyle(s.muted)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 90)
            }
            .card()
            route(JourneyKit.lejog.map { ($0.0, routeOut($0.1)) }, here: hereIdx, any: true)
        }
    }

    private func bar(_ pct: Double) -> some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.fg.opacity(0.08))
                Capsule().fill(Color(hex: 0x9a73e6)).frame(width: g.size.width * min(1, pct))
            }
        }
        .frame(height: 10)
    }

    private func route(_ stops: [(String, Double)], here: Int, any: Bool) -> some View {
        let s = Theme.skin
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(stops.enumerated()), id: \.offset) { i, p in
                let done = i < here || (i == here && any)
                HStack(spacing: 10) {
                    ZStack {
                        if i < stops.count - 1 { Rectangle().fill(done && i < here ? Color(hex: 0x9a73e6) : Theme.fg.opacity(0.15)).frame(width: 2).offset(y: 14) }
                        Circle().fill(done ? Color(hex: 0x9a73e6) : Theme.fg.opacity(0.15)).frame(width: i == here ? 14 : 10, height: i == here ? 14 : 10)
                            .overlay(Circle().stroke(i == here ? .white : .clear, lineWidth: 2))
                    }
                    .frame(width: 16)
                    Text(p.0).font(.gw(14.5, i == here ? .bold : .regular)).foregroundStyle(done ? s.ink : s.muted)
                    Spacer()
                    Text("\(Int(p.1.rounded())) \(u)").font(.gw(12.5)).foregroundStyle(s.muted)
                }
                .frame(height: 30)
            }
        }
        .card()
    }
}
