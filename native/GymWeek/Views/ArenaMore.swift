import SwiftUI
import UIKit

// MARK: - Arena › Muscle explorer: tap a muscle, see what it does and how to train it

struct MuscleExplorerCard: View {
    @EnvironmentObject var store: Store
    @State private var region: String?
    @State private var pickM: String?
    @State private var more: Set<String> = []
    @State private var howTo: LibraryExercise?
    private static let info: [String: [String]] = {
        guard let u = Bundle.main.url(forResource: "muscles", withExtension: "json"), let d = try? Data(contentsOf: u) else { return [:] }
        return (try? JSONDecoder().decode([String: [String]].self, from: d)) ?? [:]
    }()
    private static let eq: [(String, String, String)] = [("machine", "🏋️", "Machines"), ("cable", "🪢", "Cables"), ("free", "🔩", "Free weights"), ("bodyweight", "🤸", "Bodyweight")]
    private static func eqOf(_ x: String) -> String { ["dumbbell", "barbell", "smith", "kettlebell", "other"].contains(x) ? "free" : x == "bodyweight" ? "bodyweight" : x == "cable" ? "cable" : "machine" }

    var body: some View {
        let s = Theme.skin
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Muscle explorer").font(.gwDisplay(24)).gwDayCase().modifier(Lean())
                Spacer()
                Text("TAP A MUSCLE").font(.gwLabel(12)).tracking(1).foregroundStyle(s.muted)
            }
            HStack(spacing: 10) {
                VStack(spacing: 4) { BodyFigure(back: false, fill: fill(false), picked: $region); Text("FRONT").font(.gwLabel(11)).foregroundStyle(s.muted) }
                VStack(spacing: 4) { BodyFigure(back: true, fill: fill(true), picked: $region); Text("BACK").font(.gwLabel(11)).foregroundStyle(s.muted) }
            }
            .frame(height: 310)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.fg.opacity(0.03)))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(s.line))
            details
        }
        .card()
        .onChange(of: region) { _, _ in pickM = nil }
        .sheet(item: $howTo) { e in NavigationStack { ExerciseInfoView(info: e) } }
    }

    private func fill(_ back: Bool) -> (String) -> Color? {
        { slug in
            let ms = BodyArt.muscles(slug, back: back)
            if ms.isEmpty { return nil }
            return slug == region ? Theme.skin.accent : Color(hex: 0x3b4252)
        }
    }

    @ViewBuilder private var details: some View {
        let s = Theme.skin
        if let r = region {
            let back = ["upper-back", "lower-back", "gluteal", "hamstring"].contains(r)
            let ms = Array(NSOrderedSet(array: BodyArt.muscles(r, back: back))) as? [String] ?? []
            if let m = pickM ?? ms.first {
                let inf = Self.info[m] ?? ["", ""]
                let wk = MuscleMath.scores(store.data, weekStart: Date().weekStart)[m] ?? 0
                let mine = Set(store.data.plan.flatMap { $0.exercises.map(\.name) })
                let best = bests()
                let lib = ExerciseLibrary.shared.all.filter { $0.group != "cardio" }
                let main = rank(lib.filter { $0.primary.contains(m) }, mine, best)
                let help = rank(lib.filter { !$0.primary.contains(m) && $0.secondary.contains(m) }, mine, best)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(ExerciseLibrary.muscleName(m)).font(.gwTitle(22)).gwTitleCase()
                        Spacer()
                        (Text(Units.format((wk * 2).rounded() / 2)).bold() + Text(" sets this week")).font(.gw(13)).foregroundStyle(s.muted)
                    }
                    if ms.count > 1 {
                        HStack(spacing: 6) {
                            ForEach(ms, id: \.self) { x in
                                Button(ExerciseLibrary.muscleName(x)) { pickM = x }.font(.gw(13, .semibold))
                                    .padding(.horizontal, 10).padding(.vertical, 6)
                                    .foregroundStyle(x == m ? s.onAccent : s.ink)
                                    .background(Capsule().fill(x == m ? AnyShapeStyle(s.accent) : AnyShapeStyle(Theme.fg.opacity(0.06))))
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(inf.first ?? "").font(.gw(15.5)).foregroundStyle(s.ink)
                        Text(inf.count > 1 ? inf[1] : "").font(.gw(13.5)).foregroundStyle(s.muted)
                    }
                    HStack(spacing: 8) {
                        Text("This week").font(.gw(12.5)).foregroundStyle(s.muted)
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.fg.opacity(0.08))
                                Rectangle().fill(Theme.good.opacity(0.2)).frame(width: g.size.width * 0.5).offset(x: g.size.width * 0.5)
                                Capsule().fill(wk >= 10 ? Theme.good : s.accent).frame(width: g.size.width * min(1, wk / 20))
                            }
                            .clipShape(Capsule())
                        }
                        .frame(height: 7)
                        Text(wk >= 10 ? "✓ in the growth zone" : "\(max(0, Int((10 - wk).rounded(.up)))) more sets for the 10–20 zone").font(.gw(12)).foregroundStyle(s.muted).fixedSize()
                    }
                    ForEach(Self.eq, id: \.0) { e in
                        let L = main.filter { Self.eqOf($0.equipment) == e.0 }
                        if !L.isEmpty { group("\(e.1) \(e.2)", L, key: m + "|" + e.0, limit: 4, mine: mine, best: best) }
                    }
                    if !help.isEmpty { group("➕ Also works it (as a helper)", help, key: m + "|help", limit: 3, mine: mine, best: best) }
                }
            }
        } else {
            Text("Tap any muscle on the body to see what it does and the best ways to train it.").font(.gw(13.5)).foregroundStyle(s.muted).multilineTextAlignment(.center).frame(maxWidth: .infinity)
        }
    }

    private func rank(_ a: [LibraryExercise], _ mine: Set<String>, _ best: [String: LoggedSet]) -> [LibraryExercise] {
        a.sorted { p, q in
            let pm = mine.contains(p.name), qm = mine.contains(q.name)
            if pm != qm { return pm }
            return (best[p.name] != nil) && (best[q.name] == nil)
        }
    }

    private func bests() -> [String: LoggedSet] {
        var b: [String: (LoggedSet, Double)] = [:]
        for s in store.data.sessions { for e in s.exercises { for x in e.sets where x.kg > 0 {
            let v = x.kg * (1 + Double(min(x.reps, 12)) / 30)
            if (b[e.name]?.1 ?? 0) < v { b[e.name] = (x, v) }
        } } }
        return b.mapValues(\.0)
    }

    private func group(_ title: String, _ L: [LibraryExercise], key: String, limit: Int, mine: Set<String>, best: [String: LoggedSet]) -> some View {
        let s = Theme.skin
        let show = more.contains(key) ? L : Array(L.prefix(limit))
        return VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased()).font(.gwLabel(11)).tracking(1).foregroundStyle(s.muted)
            ForEach(show) { x in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(x.name).font(.gw(14.5, .bold)).foregroundStyle(s.ink)
                            if mine.contains(x.name) { Text("In your plan").font(.gwLabel(9.5)).foregroundStyle(Theme.good) }
                        }
                        Text("\(x.sets) × \(x.repLo)–\(x.repHi)" + (best[x.name].map { " · your best \(store.show($0.kg)) \(store.unit) × \($0.reps)" } ?? "")).font(.gw(12)).foregroundStyle(s.muted)
                    }
                    Spacer()
                    Button("How to") { howTo = x }.font(.gw(12.5, .semibold)).foregroundStyle(s.ink)
                        .padding(.horizontal, 10).padding(.vertical, 5).overlay(Capsule().stroke(s.line))
                }
                .padding(.vertical, 4)
            }
            if L.count > limit {
                Button(more.contains(key) ? "Show less" : "Show \(L.count - limit) more") { if more.contains(key) { more.remove(key) } else { more.insert(key) } }
                    .font(.gw(13, .bold)).foregroundStyle(s.accent)
            }
        }
    }
}

// MARK: - Arena › Cardio score: 100 points a week, a treat or a punishment

struct CardioWeek: Codable, Hashable { var goal: Int; var carry: Int; var trial: Bool? = nil }

enum CardioScore {
    static let xp = 3000, carryMax = 60
    static let rewards: [(String, String, String)] = [("🍪", "Treat earned", "Go ahead, enjoy that biscuit. You earned it."), ("🍕", "Cheat meal unlocked", "Pizza night is on. Fully earned."), ("🍫", "Sweet reward", "One chocolate bar, zero guilt."), ("🍰", "Dessert's on you", "Have the cake. The cardio paid for it.")]
    static let punish: [(String, String, String)] = [("🚫", "No treat this week", "Cheat day missed. The biscuits stay in the cupboard."), ("🔒", "Biscuit jar locked", "No snacks until you earn it back."), ("🙅", "No takeaway", "No takeaway this weekend. Cardio first."), ("🥵", "Pay it back", "Extra cardio owed, and no treat this week.")]
    static func hash(_ s: String) -> Int { var h: UInt32 = 7; for u in s.unicodeScalars { h = h &* 31 &+ u.value }; return Int(h) }

    /// Treadmill walking and any cycling count.
    static func minutes(_ data: AppData, week w: Date) -> Int {
        var m = 0.0
        for i in 0..<7 { m += data.walk?[Food.iso(w.adding(days: i))]?.min ?? 0 }
        for s in data.sessions where s.day >= w && s.day < w.adding(days: 7) {
            for e in s.exercises where ["Exercise bike", "Spin bike", "Assault bike", "Outdoor cycle"].contains(e.name) { m += e.sets.reduce(0) { $0 + ($1.c?.min ?? 0) } }
        }
        return Int(m.rounded())
    }

    /// The week's record: its goal and any missed minutes carried in from last week. Made the first time it's needed.
    static func record(_ data: AppData, week w: Date) -> CardioWeek {
        let weeks = data.arena?.cardioWeeks ?? [:]
        if let r = weeks[Food.iso(w)] { return r }
        let goal = data.arena?.cardioGoal ?? 70
        var carry = 0
        if let p = weeks[Food.iso(w.adding(days: -7))], p.trial != true {
            carry = min(carryMax, max(0, p.goal + p.carry - minutes(data, week: w.adding(days: -7))))
        }
        return CardioWeek(goal: goal, carry: carry, trial: weeks.isEmpty ? true : nil)
    }
    static func state(_ data: AppData, week w: Date) -> (r: CardioWeek, target: Int, mins: Int, pts: Int, hit: Bool) {
        let r = record(data, week: w), t = r.goal + r.carry, m = minutes(data, week: w)
        return (r, t, m, min(100, Int((Double(m) / Double(max(1, t)) * 100).rounded())), m >= t)
    }
    static func totalXP(_ data: AppData) -> Int {
        (data.arena?.cardioWeeks ?? [:]).keys.compactMap(Food.date).filter { state(data, week: $0).hit }.count * xp
    }
}

struct CardioScoreCard: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let s = Theme.skin
        let ws = Date().weekStart
        let st = CardioScore.state(store.data, week: ws)
        let left = 7 - Date().weekdayIndex
        let need = max(0, st.target - st.mins)
        let perDay = Int((Double(need) / Double(max(1, left))).rounded(.up))
        let col = st.hit ? Theme.good : Color(hex: 0x9a73e6)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Cardio score").font(.gwDisplay(24)).gwDayCase().modifier(Lean())
                Spacer()
                Text("THIS WEEK").font(.gwLabel(12)).tracking(1).foregroundStyle(s.muted)
            }
            HStack(spacing: 16) {
                ZStack {
                    Circle().stroke(Theme.fg.opacity(0.08), lineWidth: 11)
                    Circle().trim(from: 0, to: Double(st.pts) / 100).stroke(col, style: StrokeStyle(lineWidth: 11, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(st.pts)").font(.custom("Anton-Regular", size: 30)).foregroundStyle(s.ink)
                        Text("/ 100").font(.gwLabel(10)).foregroundStyle(s.muted)
                    }
                }
                .frame(width: 104, height: 104)
                VStack(alignment: .leading, spacing: 4) {
                    (Text("\(st.mins)").font(.custom("Anton-Regular", size: 26)) + Text(" / \(st.target) min").font(.gw(14)).foregroundColor(s.muted)).foregroundStyle(s.ink)
                    Text("Treadmill and bike both count").font(.gw(12.5)).foregroundStyle(s.muted)
                    if st.r.carry > 0 { Text("Includes \(st.r.carry) min carried over").font(.gw(12)).foregroundStyle(Color(hex: 0xff8a3d)) }
                    HStack(spacing: 8) {
                        Button { setGoal(-5) } label: { Image(systemName: "minus") }.buttonStyle(IconButtonStyle())
                        (Text("Target ") + Text("\(st.r.goal)").bold() + Text(" min")).font(.gw(13.5))
                        Button { setGoal(5) } label: { Image(systemName: "plus") }.buttonStyle(IconButtonStyle())
                    }
                }
            }
            if st.hit {
                let v = CardioScore.rewards[CardioScore.hash(Food.iso(ws)) % 4]
                verdict(v.0, v.1, v.2, ok: true)
            } else if st.r.trial == true {
                verdict("🧪", "Practice week", "Hit \(st.target) min and you still get your treat. No punishment this week. Scoring starts for real on Monday.", ok: nil)
            } else if left == 1 {
                verdict("⏰", "Last day", "\(need) min to go tonight, or no treat this week and \(min(CardioScore.carryMax, need)) min carries over.", ok: false)
            } else {
                (Text("\(need) min to go · about ") + Text("\(perDay) min a day").bold() + Text(" for the next \(left) days.")).font(.gw(14)).foregroundStyle(s.ink)
            }
            if let prev = store.data.arena?.cardioWeeks?[Food.iso(ws.adding(days: -7))] {
                let p = CardioScore.state(store.data, week: ws.adding(days: -7))
                let v = p.hit ? CardioScore.rewards[CardioScore.hash(Food.iso(ws.adding(days: -7))) % 4] : CardioScore.punish[CardioScore.hash(Food.iso(ws.adding(days: -7))) % 4]
                Text(prev.trial == true && !p.hit ? "Last week: \(p.pts)/100 · practice week, no punishment" : "Last week: \(p.pts)/100 · \(v.0) \(v.1)" + (p.hit ? "" : " · \(min(CardioScore.carryMax, p.target - p.mins)) min carried over"))
                    .font(.gw(12.5)).foregroundStyle(s.muted)
            }
            Text("Hit 100 for a treat and +\(Units.formatBig(Double(CardioScore.xp))) XP. Miss it and the missed minutes (up to \(CardioScore.carryMax)) carry into next week.").font(.gw(12.5)).foregroundStyle(s.muted)
        }
        .card()
        .onAppear { store.ensureCardioWeek() }
    }

    private func setGoal(_ d: Int) {
        var a = store.arenaState
        let g = max(10, min(600, (a.cardioGoal ?? 70) + d))
        a.cardioGoal = g
        var w = a.cardioWeeks ?? [:]
        let k = Food.iso(Date().weekStart)
        var r = w[k] ?? CardioScore.record(store.data, week: Date().weekStart)
        r.goal = g; w[k] = r
        a.cardioWeeks = w
        store.data.arena = a
    }

    private func verdict(_ e: String, _ t: String, _ sub: String, ok: Bool?) -> some View {
        let s = Theme.skin
        let c: Color = ok == true ? Theme.good : ok == false ? Color(hex: 0xff6b6b) : s.muted
        return HStack(alignment: .top, spacing: 10) {
            Text(e).font(.system(size: 26))
            VStack(alignment: .leading, spacing: 2) {
                Text(t).font(.gw(15, .bold)).foregroundStyle(s.ink)
                Text(sub).font(.gw(13)).foregroundStyle(s.muted)
            }
        }
        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(c.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(c.opacity(0.4)))
    }
}

// MARK: - Arena pop-ups: week settled (RP), cardio treat or punishment, with the flip-board number

struct ArenaPop: Identifiable, Equatable { let id = UUID(); let title: String; let big: String; let sub: String; let emoji: String }

extension Store {
    func ensureCardioWeek() {
        let k = Food.iso(Date().weekStart)
        guard arenaState.cardioWeeks?[k] == nil else { return }
        var a = arenaState
        var w = a.cardioWeeks ?? [:]
        w[k] = CardioScore.record(data, week: Date().weekStart)
        let cut = Food.iso(Date().weekStart.adding(days: -70))
        a.cardioWeeks = w.filter { $0.key >= cut }
        data.arena = a
    }

    /// Once a week: how last week settled (RP up or down) and the cardio verdict.
    func checkArenaPops() {
        ensureCardioWeek()
        if DemoData.requested && !UserDefaults.standard.bool(forKey: "showPops") { return }   // keep screenshots clear
        let last = Date().weekStart.adding(days: -7)
        let key = Food.iso(last)
        guard arenaState.popShown != key else { return }
        var pops: [ArenaPop] = []
        let st = Rank.state(data)
        if let h = st.history.last, h.start == last {
            let tier = Rank.tier(h.rp)
            pops.append(ArenaPop(title: h.delta >= 0 ? "Week settled" : "Lost ground", big: "\(h.delta >= 0 ? "+" : "")\(h.delta) RP",
                                 sub: "Week score \(max(0, h.delta))/100 · \(tier.name) · \(h.rp) RP", emoji: h.delta >= 0 ? "📈" : "⚠️"))
        }
        if let prev = arenaState.cardioWeeks?[key] {
            let c = CardioScore.state(data, week: last)
            if c.hit { let v = CardioScore.rewards[CardioScore.hash(key) % 4]; pops.append(ArenaPop(title: v.1, big: "100/100", sub: v.2, emoji: v.0)) }
            else if prev.trial != true { let v = CardioScore.punish[CardioScore.hash(key) % 4]; pops.append(ArenaPop(title: v.1, big: "\(c.pts)/100", sub: "\(v.2) +\(min(CardioScore.carryMax, c.target - c.mins)) min added to this week.", emoji: v.0)) }
        }
        var a = arenaState
        a.popShown = key
        data.arena = a
        arenaPops = pops
    }
}

struct ArenaPopView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        if let p = store.arenaPops.first {
            ZStack {
                Color.black.opacity(0.55).ignoresSafeArea().onTapGesture(perform: next)
                VStack(spacing: 10) {
                    Text(p.emoji).font(.system(size: 54))
                    Text(p.title.uppercased()).font(.custom("Anton-Regular", size: 34))
                        .foregroundStyle(LinearGradient(colors: [Color(hex: 0xffd36b), Color(hex: 0xff6a2b)], startPoint: .top, endPoint: .bottom))
                    FlipBoard(text: p.big).id(p.id)
                    Text(p.sub).font(.gw(14, .semibold)).foregroundStyle(.white).multilineTextAlignment(.center)
                    Text("Tap to close").font(.gw(13)).foregroundStyle(.white.opacity(0.6)).padding(.top, 4)
                }
                .padding(24).frame(maxWidth: 300)
                .background(RoundedRectangle(cornerRadius: 24).fill(LinearGradient(colors: [Color(white: 0.14), Color(white: 0.07)], startPoint: .top, endPoint: .bottom)))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color(hex: 0xd9a827).opacity(0.7), lineWidth: 1.5))
                .shadow(color: Color(hex: 0xff6a2b).opacity(0.35), radius: 30)
                .onTapGesture(perform: next)
                .transition(.scale.combined(with: .opacity))
            }
            .onAppear { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        }
    }
    private func next() { withAnimation(.spring(duration: 0.3)) { _ = store.arenaPops.removeFirst() } }
}

/// The website's flip-board reveal: each digit spins through numbers, then lands.
struct FlipBoard: View {
    let text: String
    @State private var shown: [Character] = []

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(shown.enumerated()), id: \.offset) { _, c in
                Text(String(c)).font(.custom("Anton-Regular", size: 40)).foregroundStyle(.white)
                    .frame(minWidth: c == " " ? 10 : 30, minHeight: 54)
                    .background(c == " " ? nil : RoundedRectangle(cornerRadius: 6).fill(Color(white: 0.12)))
                    .overlay(c == " " ? nil : Rectangle().fill(Color.black.opacity(0.5)).frame(height: 1))
            }
        }
        .onAppear {
            let fin = Array(text)
            shown = fin.map { $0.isNumber ? "0" : $0 }
            let gen = UISelectionFeedbackGenerator()
            for (i, c) in fin.enumerated() where c.isNumber {
                let spins = 6 + i * 2
                for k in 0...spins {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12 + Double(i) * 0.04 + Double(k) * 0.055) {
                        guard i < shown.count else { return }
                        shown[i] = k == spins ? c : Character(String(Int.random(in: 0...9)))
                        if k % 2 == 0 { gen.selectionChanged() }
                    }
                }
            }
        }
    }
}

// MARK: - PB Vault: a collector card for every PB, with rarity by bodyweight and how you rank

enum Vault {
    struct Card: Identifiable { var id: String { e }; let e: String; let w: Double; let d: Date; let group: String; let tier: (String, String); let bw: Double; var no = 0 }
    static let tiers: [(String, String, UInt32)] = [("Legendary", "legendary", 0xffe8a3), ("Epic", "epic", 0xdcc2ff), ("Rare", "rare", 0xc4e6ff), ("Common", "common", 0xc9ccd2)]
    static let rim: [String: (UInt32, UInt32)] = ["legendary": (0xffe8a3, 0x9c6d1c), "epic": (0xdcc2ff, 0x6237a8), "rare": (0xc4e6ff, 0x356793), "common": (0xc9ccd2, 0x55585f)]
    static let std: [String: [(Double, Double)]] = [
        "bench": [(0, 0), (0.5, 50), (0.75, 75), (1, 90), (1.25, 97), (1.5, 99), (2, 99.9)],
        "squat": [(0, 0), (0.75, 50), (1, 75), (1.5, 90), (1.75, 97), (2, 99), (2.75, 99.9)],
        "dead": [(0, 0), (1, 50), (1.25, 75), (1.75, 90), (2, 97), (2.5, 99), (3, 99.9)],
        "ohp": [(0, 0), (0.35, 50), (0.5, 75), (0.75, 90), (0.9, 97), (1, 99), (1.4, 99.9)]]
    static let majors: [(String, String)] = [("bench", "Bench"), ("squat", "Squat"), ("dead", "Deadlift"), ("ohp", "Overhead")]
    static let quotes = ["Nobody sees the reps. Everybody sees the result.", "Strong is built on the days you didn't feel like it.", "The bar doesn't care how you feel. Show up anyway.", "Last month's max is next month's warm-up.", "Discipline lifts more than motivation ever will.", "Small plates, every week. That's how mountains move.", "You're not competing with them. You're leaving them behind.", "Heavy is just a number you haven't owned yet.", "Most people stop here. You're not most people.", "The weight you fear today is the weight you'll warm up with."]

    static func bodyW(_ data: AppData) -> Double { data.weights.sorted { $0.date < $1.date }.last?.kg ?? 0 }
    static func tier(_ w: Double, bw: Double) -> (String, String) {
        guard bw > 0 else { return ("Common", "common") }
        let r = w / bw
        return r >= 1.5 ? ("Legendary", "legendary") : r >= 1 ? ("Epic", "epic") : r >= 0.5 ? ("Rare", "rare") : ("Common", "common")
    }
    static func cards(_ data: AppData) -> [Card] {
        var best: [String: (Double, Date)] = [:]
        for s in data.sessions.sorted(by: { $0.day < $1.day }) {
            for e in s.exercises where !CardioKit.isCardio(e.name) {
                guard let top = e.sets.map(\.kg).max(), top > 0 else { continue }
                if top > (best[e.name]?.0 ?? 0) { best[e.name] = (top, s.day) }
            }
        }
        let bw = bodyW(data)
        var L = best.map { k, v in Card(e: k, w: v.0, d: v.1, group: ExerciseLibrary.shared.info(k).group, tier: tier(v.0, bw: bw), bw: bw > 0 ? v.0 / bw : 0) }
        let order = L.sorted { $0.d != $1.d ? $0.d < $1.d : $0.e < $1.e }.map(\.e)
        for i in L.indices { L[i].no = (order.firstIndex(of: L[i].e) ?? 0) + 1 }
        return L.sorted { $0.d != $1.d ? $0.d > $1.d : $0.w > $1.w }
    }
    static func liftKind(_ e: String) -> String? {
        let n = e.lowercased()
        func has(_ p: String) -> Bool { n.range(of: p, options: .regularExpression) != nil }
        if has(#"dumbbell|\bdb\b|machine|smith|single|one.?arm"#) { return nil }
        if has("bench") && !has("incline|decline|close") { return "bench" }
        if has("squat") && !has("split|goblet|hack|bulgarian|sissy|jump|front") { return "squat" }
        if has("dead ?lift") && !has("romanian|rdl|stiff|sumo") { return "dead" }
        if has(#"overhead press|\bohp\b|military|standing press"#) { return "ohp" }
        return nil
    }
    static func pct(_ k: String, _ r: Double) -> Double {
        let P = std[k]!
        if r >= P.last!.0 { return 99.9 }
        for i in 0..<(P.count - 1) where r < P[i + 1].0 { let t = (r - P[i].0) / (P[i + 1].0 - P[i].0); return P[i].1 + t * (P[i + 1].1 - P[i].1) }
        return 99.9
    }
    static func ratio(_ k: String, _ p: Double) -> Double {
        let P = std[k]!
        for i in 0..<(P.count - 1) where p <= P[i + 1].1 { let t = (p - P[i].1) / (P[i + 1].1 - P[i].1); return P[i].0 + t * (P[i + 1].0 - P[i].0) }
        return P.last!.0
    }
    static func fmtP(_ p: Double) -> String { p >= 99.9 ? "99.9" : p >= 99 ? String(format: "%.1f", (p * 10).rounded(.down) / 10) : "\(Int(p))" }
    static func top(_ p: Double) -> String { let t = 100 - (Double(fmtP(p)) ?? 0); return t < 1 ? String(format: "%.1f", t) : "\(Int(t.rounded()))" }
    static func majorsOf(_ data: AppData, _ cards: [Card]) -> [String: (e: String, w: Double, r: Double, p: Double)] {
        let bw = bodyW(data); var M: [String: (e: String, w: Double, r: Double, p: Double)] = [:]
        guard bw > 0 else { return M }
        for c in cards { if let k = liftKind(c.e) { let r = c.w / bw; if r > (M[k]?.r ?? -1) { M[k] = (c.e, c.w, r, pct(k, r)) } } }
        return M
    }
    static func quote(_ e: String) -> String {
        var h = Int(Date().timeIntervalSince1970 / 86400)
        for u in e.unicodeScalars { h = (h &* 31 &+ Int(u.value)) & 0xffffffff }
        return quotes[h % quotes.count]
    }
}

struct PBVaultView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var filter = "all"
    @State private var open: Vault.Card?
    @State private var showMax = false

    var body: some View {
        let C = Vault.cards(store.data)
        let cnt = Dictionary(grouping: C, by: { $0.tier.1 }).mapValues(\.count)
        let shown = filter == "all" ? C : C.filter { $0.tier.1 == filter }
        let heaviest = C.max { $0.w < $1.w }
        let best = Vault.tiers.first { cnt[$0.1] != nil }
        let gold = Color(hex: 0xd9a827)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("YOUR BEST LIFTS").font(.gwLabel(11)).tracking(1.4).foregroundStyle(gold.opacity(0.8))
                        Text("PB VAULT").font(.custom("Anton-Regular", size: 40)).foregroundStyle(Color(hex: 0xf6f2e8))
                    }
                    Spacer()
                    Button("1RM CALC") { showMax = true }.font(.gwLabel(12)).tracking(1).foregroundStyle(gold)
                        .padding(.horizontal, 12).padding(.vertical, 7).overlay(Capsule().stroke(gold.opacity(0.6)))
                    Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundStyle(.white).frame(width: 36, height: 36).overlay(Circle().stroke(.white.opacity(0.2))) }
                }
                HStack(spacing: 8) {
                    stat("Cards", "\(C.count)", "", .white)
                    stat("Heaviest", heaviest.map { store.show($0.w) } ?? "—", heaviest == nil ? "" : store.unit, gold)
                    stat(best?.0 ?? "Top tier", best.map { "\(cnt[$0.1] ?? 0)" } ?? "—", best == nil ? "" : "cards", best.map { Color(hex: $0.2) } ?? .white)
                }
                if !C.isEmpty {
                    GeometryReader { g in
                        HStack(spacing: 0) {
                            ForEach(Vault.tiers.filter { cnt[$0.1] != nil }, id: \.1) { t in
                                Rectangle().fill(Color(hex: t.2)).frame(width: g.size.width * Double(cnt[t.1] ?? 0) / Double(C.count))
                            }
                        }
                    }
                    .frame(height: 5).clipShape(Capsule())
                }
                world(C)
                if C.isEmpty {
                    VStack(spacing: 4) {
                        Text("The vault is empty").font(.gw(16, .bold))
                        Text("Set a PB on any lift to mint your first card.").font(.gw(14)).foregroundStyle(.white.opacity(0.6))
                    }
                    .frame(maxWidth: .infinity).padding(30)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            chip("All", "all", nil, C.count)
                            ForEach(Vault.tiers.filter { cnt[$0.1] != nil }, id: \.1) { t in chip(t.0, t.1, Color(hex: t.2), cnt[t.1] ?? 0) }
                        }
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(shown) { c in Button { open = c } label: { PBCardFront(card: c) }.buttonStyle(.plain) }
                    }
                }
            }
            .padding(16)
        }
        .background(RadialGradient(colors: [Color(hex: 0x2a1d0e), Color(hex: 0x0b0a09)], center: .top, startRadius: 0, endRadius: 700).ignoresSafeArea())
        .foregroundStyle(.white)
        .sheet(item: $open) { c in PBCardSheet(card: c).presentationDetents([.large]).presentationBackground(.black.opacity(0.92)) }
        .sheet(isPresented: $showMax) { MaxCalculator(exercise: nil) }
    }

    private func stat(_ l: String, _ v: String, _ u: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(l.uppercased()).font(.gwLabel(10)).tracking(1).foregroundStyle(.white.opacity(0.5))
            (Text(v).font(.custom("Anton-Regular", size: 26)).foregroundColor(c) + Text(u.isEmpty ? "" : " \(u)").font(.gw(12)).foregroundColor(.white.opacity(0.5)))
        }
        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.08)))
    }

    private func chip(_ t: String, _ k: String, _ c: Color?, _ n: Int) -> some View {
        Button { filter = k } label: {
            HStack(spacing: 5) {
                if let c { Diamond().fill(c).frame(width: 8, height: 8) }
                Text(t.uppercased()).font(.gwLabel(12)).tracking(0.8)
                Text("\(n)").font(.gw(12)).opacity(0.6)
            }
            .padding(.horizontal, 12).padding(.vertical, 7)
            .foregroundStyle(filter == k ? .black : .white)
            .background(Capsule().fill(filter == k ? Color.white.opacity(0.9) : Color.white.opacity(0.06)))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private func world(_ C: [Vault.Card]) -> some View {
        let bw = Vault.bodyW(store.data)
        VStack(alignment: .leading, spacing: 8) {
            Text(bw > 0 ? "YOU VS. THE WORLD · BIG FOUR LIFTS" : "YOU VS. THE WORLD").font(.gwLabel(11)).tracking(1.2).foregroundStyle(Color(hex: 0xd9a827))
            if bw <= 0 {
                Text("Log your bodyweight to see how your big lifts rank against everyone else.").font(.gw(13.5)).foregroundStyle(.white.opacity(0.6))
            } else {
                let M = Vault.majorsOf(store.data, C)
                ForEach(Vault.majors, id: \.0) { k, n in
                    HStack(spacing: 8) {
                        Text(n).font(.gw(13, .semibold)).frame(width: 70, alignment: .leading)
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.08))
                                if let m = M[k] { Capsule().fill(LinearGradient(colors: [Color(hex: 0xd9a827), Color(hex: 0xffe8a3)], startPoint: .leading, endPoint: .trailing)).frame(width: g.size.width * max(0.04, m.p / 100)) }
                            }
                        }
                        .frame(height: 6)
                        Text(M[k].map { "Top \(Vault.top($0.p))%" } ?? "No PB").font(.gw(12.5, .bold)).foregroundStyle(M[k] == nil ? .white.opacity(0.4) : .white).frame(width: 70, alignment: .trailing)
                    }
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.08)))
    }
}

struct Diamond: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(); p.move(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)); p.addLine(to: CGPoint(x: r.midX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.midY)); p.closeSubpath(); return p
    }
}

struct PBCardFront: View {
    @EnvironmentObject var store: Store
    let card: Vault.Card
    var big = false

    var body: some View {
        let rim = Vault.rim[card.tier.1] ?? Vault.rim["common"]!
        let c = Theme.groupColor(card.group)
        let fresh = Date().timeIntervalSince(card.d) < 7 * 86400
        let info = ExerciseLibrary.shared.info(card.e)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 4) { Diamond().fill(Color(hex: rim.0)).frame(width: 7, height: 7); Text(card.tier.0.uppercased()).font(.gwLabel(9.5)).tracking(0.8) }
                Spacer()
                Text("No.\(String(format: "%03d", card.no))").font(.gwLabel(9.5)).opacity(0.6)
            }
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 10).fill(LinearGradient(colors: [c.opacity(0.55), Color(white: 0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(
                        Canvas { ctx, size in
                            for i in stride(from: -size.height, to: size.width, by: 8) {
                                var p = Path(); p.move(to: CGPoint(x: i, y: size.height)); p.addLine(to: CGPoint(x: i + size.height, y: 0))
                                ctx.stroke(p, with: .color(.white.opacity(0.05)), lineWidth: 1)
                            }
                        }
                    )
                    .overlay(alignment: .bottom) { Rectangle().fill(c).frame(height: 3) }
                Circle().stroke(.white.opacity(0.5), lineWidth: 1.5).frame(width: big ? 110 : 62, height: big ? 110 : 62)
                    .background(Circle().fill(.black.opacity(0.25)))
                    .overlay(ExerciseIcon(group: info.group, equipment: info.equipment, size: big ? 70 : 40, tint: .white).opacity(0.95))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if fresh {
                    Text("NEW").font(.gwLabel(9)).foregroundStyle(.black).padding(.horizontal, 6).padding(.vertical, 2).background(Capsule().fill(Color(hex: 0xffe8a3))).padding(6)
                }
            }
            .frame(height: big ? 200 : 110)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(card.e.uppercased()).font(.gwLabel(big ? 16 : 12)).tracking(0.5).lineLimit(1).minimumScaleFactor(0.7)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(store.show(card.w)).font(.custom("Anton-Regular", size: big ? 44 : 28))
                Text(store.unit.uppercased()).font(.gwLabel(big ? 14 : 11))
                Spacer()
                if card.bw > 0 { Text(String(format: "%.2f× BW", card.bw)).font(.gw(10.5, .semibold)).opacity(0.6) }
            }
            Rectangle().fill(.white.opacity(0.1)).frame(height: 1)
            HStack {
                Text(ExerciseLibrary.groupName(card.group).uppercased()).font(.gwLabel(9)).foregroundStyle(c)
                Spacer()
                Text(card.d.formatted(.dateTime.day().month(.abbreviated).year(.twoDigits)).uppercased()).font(.gwLabel(9)).opacity(0.6)
            }
        }
        .foregroundStyle(.white)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 14).fill(LinearGradient(colors: [Color(white: 0.11), Color(white: 0.05)], startPoint: .top, endPoint: .bottom)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(LinearGradient(colors: [Color(hex: rim.0), Color(hex: rim.1)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2))
        .shadow(color: Color(hex: rim.0).opacity(card.tier.1 == "common" ? 0 : 0.3), radius: 10)
    }
}

/// The physical card: tilt it with your finger, tap to flip to how you rank.
struct PBCardSheet: View {
    @EnvironmentObject var store: Store
    let card: Vault.Card
    @State private var flipped = false
    @State private var tilt: CGSize = .zero

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                PBCardFront(card: card, big: true).opacity(flipped ? 0 : 1)
                back.opacity(flipped ? 1 : 0).rotation3DEffect(.degrees(180), axis: (0, 1, 0))
            }
            .frame(width: 300)
            .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (0, 1, 0))
            .rotation3DEffect(.degrees(Double(tilt.width) / 8), axis: (0, 1, 0))
            .rotation3DEffect(.degrees(Double(-tilt.height) / 8), axis: (1, 0, 0))
            .gesture(DragGesture().onChanged { tilt = $0.translation }.onEnded { _ in withAnimation(.spring()) { tilt = .zero } })
            .onTapGesture { withAnimation(.spring(duration: 0.6)) { flipped.toggle() }; UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            Text(flipped ? "Tap to flip back" : "Tap the card to see how you rank").font(.gw(13)).foregroundStyle(.white.opacity(0.6))
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder private var back: some View {
        let rim = Vault.rim[card.tier.1] ?? Vault.rim["common"]!
        let bw = Vault.bodyW(store.data)
        let u = store.unit
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 4) { Diamond().fill(Color(hex: rim.0)).frame(width: 7, height: 7); Text(card.tier.0.uppercased()).font(.gwLabel(10)) }
                Spacer()
                Text(card.e).font(.gw(12, .semibold)).opacity(0.7).lineLimit(1)
            }
            if bw <= 0 {
                Text("WHERE YOU RANK").font(.gwLabel(12)).foregroundStyle(Color(hex: rim.0))
                Text("Log your bodyweight on the Body tab and this side shows how this PB stacks up against everyone else.").font(.gw(14))
            } else if let k = Vault.liftKind(card.e) {
                let p = Vault.pct(k, card.w / bw)
                let stepKg = u == "lb" ? 5 / Units.lbPerKg : 2.5
                let rows: [(Double, String, Double)] = [(50, "Top 50%"), (90, "Top 10%"), (99, "Top 1%"), (99.9, "Top 0.1%")].map { q in (q.0, q.1, (Vault.ratio(k, q.0) * bw / stepKg).rounded(.up) * stepKg) }
                let next = rows.first { card.w < $0.2 }
                Text("STRONGER THAN").font(.gwLabel(12)).foregroundStyle(Color(hex: rim.0))
                HStack(alignment: .firstTextBaseline, spacing: 2) { Text(Vault.fmtP(p)).font(.custom("Anton-Regular", size: 56)); Text("%").font(.custom("Anton-Regular", size: 24)) }
                (Text("of adults · you're in the ") + Text("top \(Vault.top(p))%").bold()).font(.gw(13.5))
                ForEach(rows, id: \.1) { r in
                    let on = card.w >= r.2
                    HStack {
                        Text(on ? "✓" : "").frame(width: 16)
                        Text(r.1).font(.gw(13.5, .semibold))
                        Spacer()
                        Text("\(store.show(r.2)) \(u)").font(.gw(13.5, .bold))
                    }
                    .foregroundStyle(on ? Color(hex: rim.0) : (next?.1 == r.1 ? .white : .white.opacity(0.45)))
                }
                Text(next.map { "+\(store.show($0.2 - card.w)) \(u) to \($0.1)" } ?? "Elite. Top 0.1% of humans.").font(.gw(13, .bold)).foregroundStyle(Color(hex: 0xffe8a3))
                Text("“\(Vault.quote(card.e))”").font(.gw(12.5).italic()).opacity(0.7)
                Text("Rough guide vs. the general adult population at \(store.show(bw)) \(u) bodyweight").font(.gw(10.5)).opacity(0.45)
            } else {
                let M = Vault.majorsOf(store.data, Vault.cards(store.data))
                Text(String(format: "%.2f× BODYWEIGHT · %@ %@", card.w / bw, store.show(card.w), u)).font(.gwLabel(12)).foregroundStyle(Color(hex: rim.0))
                Text("Where your big lifts rank you in the world:").font(.gw(13.5))
                ForEach(Vault.majors, id: \.0) { q, n in
                    HStack {
                        Text(M[q] == nil ? "" : "✓").frame(width: 16)
                        Text(n).font(.gw(13.5, .semibold))
                        Spacer()
                        Text(M[q].map { "Top \(Vault.top($0.p))%" } ?? "No PB yet").font(.gw(13.5, .bold))
                    }
                    .foregroundStyle(M[q] == nil ? .white.opacity(0.45) : Color(hex: rim.0))
                }
                Text("“\(Vault.quote(card.e))”").font(.gw(12.5).italic()).opacity(0.7)
                Text("Rankings use barbell bench, squat, deadlift and overhead press").font(.gw(10.5)).opacity(0.45)
            }
        }
        .foregroundStyle(.white)
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 440, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 14).fill(LinearGradient(colors: [Color(white: 0.13), Color(white: 0.05)], startPoint: .top, endPoint: .bottom)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(LinearGradient(colors: [Color(hex: rim.0), Color(hex: rim.1)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2))
    }
}

// MARK: - Max calculator (estimated one-rep max)

enum MaxCalc {
    /// Average of Epley and Brzycki up to 10 reps, Epley above; over 15 reps is too far from a max.
    static func est(_ w: Double, _ r: Int) -> Double {
        guard w > 0, r >= 1, r <= 15 else { return 0 }
        if r == 1 { return w }
        let ep = w * (1 + Double(r) / 30)
        return r <= 10 ? (ep + w * 36 / Double(37 - r)) / 2 : ep
    }
    static func repsAt(_ max: Double, _ w: Double) -> Int? {
        guard max > 0, w > 0 else { return nil }
        if w > max { return 0 }
        if w == max { return 1 }
        return Swift.max(1, Int((30 * (max / w - 1) + 1e-9).rounded(.down)))
    }
    static func best(_ e: String, _ data: AppData) -> (v: Double, w: Double, r: Int, d: Date)? {
        var b: (v: Double, w: Double, r: Int, d: Date)?
        for s in data.sessions { for x in s.exercises where x.name == e { for st in x.sets {
            let v = est(st.kg, st.reps)
            if v > 0 && (b == nil || v > b!.v || (v == b!.v && s.day > b!.d)) { b = (v, st.kg, st.reps, s.day) }
        } } }
        return b
    }
    static let rows: [(Int, Int)] = [(100, 1), (95, 2), (90, 4), (85, 6), (80, 8), (75, 10), (70, 12), (65, 15), (60, 20)]
}

struct MaxCalculator: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var exercise: String?
    @State private var w = ""
    @State private var r = ""
    @State private var q = ""

    var body: some View {
        let u = store.unit
        let names = Set(store.data.sessions.flatMap { $0.exercises.map(\.name) }).filter { !CardioKit.isCardio($0) }
        let maxes = names.compactMap { n in MaxCalc.best(n, store.data).map { (n, $0.v) } }.sorted { $0.1 > $1.1 }
        let wv = Units.toKg(Double(w.replacingOccurrences(of: ",", with: ".")) ?? 0, unit: u), rv = Int(r) ?? 0
        let m = MaxCalc.est(wv, rv)
        let b = exercise.flatMap { MaxCalc.best($0, store.data) }
        let isBest = b != nil && m > 0 && abs(b!.w - wv) < 0.01 && b!.r == rv
        let step = u == "lb" ? 5 / Units.lbPerKg : 2.5
        let gold = Color(hex: 0xd9a827)
        let planned = store.data.plan.flatMap(\.exercises).first { $0.name == exercise }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("STRENGTH").font(.gwLabel(11)).tracking(1.4).foregroundStyle(gold.opacity(0.8))
                        Text("MAX CALCULATOR").font(.custom("Anton-Regular", size: 36))
                    }
                    Spacer()
                    Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).frame(width: 36, height: 36).overlay(Circle().stroke(.white.opacity(0.2))) }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("ESTIMATED 1-REP MAX").font(.gwLabel(11)).tracking(1.2).foregroundStyle(gold)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(m > 0 ? store.show(m) : "—").font(.custom("Anton-Regular", size: 52))
                        if m > 0 { Text(u.uppercased()).font(.gwLabel(16)).foregroundStyle(.white.opacity(0.6)) }
                    }
                    Text(m > 0 ? ((isBest ? "From your best set: \(store.show(b!.w)) \(u) × \(b!.r) on \(b!.d.formatted(.dateTime.day().month(.abbreviated)))" : "From \(store.show(wv)) \(u) × \(rv)") + (rv > 10 ? " · rough above 10 reps" : ""))
                         : (rv > 15 ? "Use a set of 15 reps or fewer for a fair estimate." : "Enter a weight and reps from a recent hard set."))
                        .font(.gw(13)).foregroundStyle(.white.opacity(0.6))
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.04)))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(gold.opacity(0.3)))
                label("Exercise")
                Menu {
                    Button("Any lift · type a set below") { exercise = nil; w = ""; r = "" }
                    ForEach(maxes, id: \.0) { n, _ in Button(n) { pick(n) } }
                } label: {
                    HStack { Text(exercise ?? "Any lift · type a set below").font(.gw(16)); Spacer(); Image(systemName: "chevron.down") }
                        .padding(.horizontal, 14).frame(height: 50)
                        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.05)))
                }
                HStack(spacing: 10) {
                    field("Weight (\(u))", $w, "e.g. 100")
                    field("Reps", $r, "1–15")
                }
                label("Training weights")
                VStack(spacing: 0) {
                    HStack { Text("% OF MAX").frame(maxWidth: .infinity, alignment: .leading); Text("WEIGHT").frame(maxWidth: .infinity, alignment: .leading); Text("REPS").frame(maxWidth: .infinity, alignment: .leading) }
                        .font(.gwLabel(10.5)).foregroundStyle(.white.opacity(0.5)).padding(.vertical, 6)
                    ForEach(MaxCalc.rows, id: \.0) { p, reps in
                        let wt = m > 0 ? (p == 100 ? m : (m * Double(p) / 100 / step).rounded() * step) : 0
                        let on = planned.map { reps >= $0.repLo && reps <= $0.repHi } ?? false
                        HStack {
                            Text("\(p)%").frame(maxWidth: .infinity, alignment: .leading)
                            Text(m > 0 ? "\(store.show(wt)) \(u)" : "—").bold().frame(maxWidth: .infinity, alignment: .leading)
                            HStack(spacing: 6) { Text(reps == 1 ? "1" : "~\(reps)"); if on { Text("your range").font(.gw(11)).foregroundStyle(gold) } }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .font(.gw(14.5)).padding(.vertical, 9).padding(.horizontal, 6)
                        .background(on ? gold.opacity(0.08) : .clear)
                        .overlay(alignment: .leading) { if on { Rectangle().fill(gold).frame(width: 2) } }
                        .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.06)).frame(height: 1) }
                    }
                }
                label("How many reps at…")
                HStack(spacing: 10) {
                    field("Weight (\(u))", $q, "e.g. 80")
                    let n = MaxCalc.repsAt(m, Units.toKg(Double(q.replacingOccurrences(of: ",", with: ".")) ?? 0, unit: u))
                    VStack(spacing: 0) {
                        if m <= 0 || n == nil || q.isEmpty { Text("—").font(.custom("Anton-Regular", size: 30)) }
                        else if n == 0 { Text("above max").font(.gw(13)) }
                        else { Text(n! > 15 ? "15+" : "\(n!)").font(.custom("Anton-Regular", size: 30)); Text("REPS").font(.gwLabel(10)).opacity(0.6) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 70)
                    .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.04)))
                }
                label("Your maxes")
                if maxes.isEmpty { Text("Log a few sets and your estimated maxes will appear here.").font(.gw(13.5)).foregroundStyle(.white.opacity(0.5)) }
                ForEach(maxes, id: \.0) { n, v in
                    Button { pick(n) } label: {
                        HStack { Text(n).font(.gw(14.5)); Spacer(); Text("\(store.show(v)) \(u)").font(.gw(14.5, .bold)) }
                            .padding(.vertical, 9).padding(.horizontal, 10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(n == exercise ? gold.opacity(0.15) : .clear))
                    }
                    .buttonStyle(.plain)
                }
                Text("An estimate from your best set, most accurate from sets of 1–10 reps. Weights are rounded to the nearest \(u == "lb" ? "5" : "2.5") \(u). If you test a true max, warm up well and use a spotter or safety bars.")
                    .font(.gw(12)).foregroundStyle(.white.opacity(0.45))
            }
            .padding(18)
        }
        .foregroundStyle(.white)
        .background(RadialGradient(colors: [Color(hex: 0x2a1d0e), Color(hex: 0x0b0a09)], center: .top, startRadius: 0, endRadius: 700).ignoresSafeArea())
        .onAppear { if let e = exercise { pick(e) } }
    }

    private func pick(_ e: String) {
        exercise = e
        if let b = MaxCalc.best(e, store.data) { w = store.show(b.w); r = "\(b.r)" }
    }
    private func label(_ t: String) -> some View { Text(t.uppercased()).font(.gwLabel(12)).tracking(1.2).foregroundStyle(.white.opacity(0.6)).padding(.top, 4) }
    private func field(_ l: String, _ b: Binding<String>, _ ph: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(l.uppercased()).font(.gwLabel(10.5)).foregroundStyle(.white.opacity(0.5))
            TextField(ph, text: b).keyboardType(.decimalPad).font(.gw(18, .semibold)).padding(.horizontal, 12).frame(height: 48)
                .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.05)))
        }
    }
}
