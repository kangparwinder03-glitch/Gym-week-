import SwiftUI
import Charts

// MARK: - Progress, like the website: monthly wrap, then Milestones / Calendar / PBs

enum Ladders {
    /// Weekly tally: what this week's lifting weighs as much as (kg).
    static let week: [(Double, String, String)] = [
        (100, "🛵", "a scooter"), (250, "🏍️", "a motorbike"), (500, "🎹", "a grand piano"), (700, "🐄", "a cow"), (1500, "🚗", "a car"),
        (2300, "🦏", "a rhino"), (3500, "🚐", "a van"), (6000, "🐘", "an elephant"), (9000, "🦖", "a T-rex"), (12000, "🚌", "a double-decker bus"),
        (20000, "🚒", "a fire engine"), (40000, "🏗️", "an excavator"), (100000, "🚂", "a train engine"), (150000, "🐋", "a blue whale"), (400000, "✈️", "a jumbo jet")
    ]
    /// Yearly recap ladder (kg).
    static let year: [(Double, String, String)] = [
        (500, "🎹", "a grand piano"), (700, "🐄", "a cow"), (1500, "🚗", "a car"), (3000, "🦛", "a hippo"), (6000, "🐘", "an elephant"), (8000, "🦖", "a T. rex"),
        (12000, "🚌", "a double-decker bus"), (18000, "🚒", "a fire engine"), (30000, "🐋", "a humpback whale"), (60000, "🪖", "a battle tank"), (78000, "🛸", "the Space Shuttle"),
        (150000, "🐳", "a blue whale"), (183000, "✈️", "a Boeing 747"), (225000, "🗽", "the Statue of Liberty"), (277000, "🛫", "an Airbus A380"), (420000, "🛰️", "the Space Station"),
        (635000, "⛪", "Christ the Redeemer"), (1000000, "🚆", "a freight train"), (2950000, "🚀", "a Saturn V rocket"), (7300000, "🗼", "the Eiffel Tower"),
        (52000000, "🚢", "the Titanic"), (100000000, "⚓", "an aircraft carrier"), (331000000, "🏙️", "the Empire State Building")
    ]
}

struct ProgressTab: View {
    @EnvironmentObject var store: Store
    @State private var seg = UserDefaults.standard.integer(forKey: "pseg") == 2 ? 0 : UserDefaults.standard.integer(forKey: "pseg") == 3 ? 2 : UserDefaults.standard.integer(forKey: "pseg")
    @State private var vault = UserDefaults.standard.integer(forKey: "pseg") == 2

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GWHeader()
                MonthlyWrapCard()
                HStack(spacing: 8) {
                    SegmentPills(options: ["Milestones", "Calendar", "Journey"], selection: $seg)
                    Button { vault = true } label: {
                        HStack(spacing: 4) {
                            Diamond().fill(Color(hex: 0xd9a827)).frame(width: 8, height: 8)
                            Text("PBS").font(.gwButton(14)).tracking(0.8)
                        }
                        .foregroundStyle(Color(hex: 0xf3d27a))
                        .padding(.horizontal, 14).frame(height: 44)
                        .background(Capsule().fill(Color(hex: 0x2a1d0e)))
                        .overlay(Capsule().stroke(Color(hex: 0xd9a827).opacity(0.6)))
                    }
                    .buttonStyle(.plain)
                }
                OneTimeTip(id: "prog", text: "Milestones, Calendar and Journey live here. Tap PBs to open your PB Vault.")
                switch seg {
                case 1: CalendarView()
                case 2: JourneyView()
                default: MilestonesView()
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .gwScreen()
        .toolbar(.hidden, for: .navigationBar)
        .fullScreenCover(isPresented: $vault) { PBVaultView() }
    }
}

// MARK: Monthly wrap

struct MonthlyWrapCard: View {
    @EnvironmentObject var store: Store
    @State private var open = false

    static func month(_ data: AppData) -> (name: String, start: Date, sessions: [Session]) {
        let cal = Calendar.gym
        let now = Date()
        // last full month, or this month once it has 4+ sessions
        let thisStart = cal.date(from: cal.dateComponents([.year, .month], from: now))!
        let lastStart = cal.date(byAdding: .month, value: -1, to: thisStart)!
        let inThis = data.sessions.filter { $0.day >= thisStart && $0.setCount > 0 }
        let useThis = inThis.count >= 4
        let start = useThis ? thisStart : lastStart
        let end = useThis ? cal.date(byAdding: .month, value: 1, to: thisStart)! : thisStart
        let ss = data.sessions.filter { $0.day >= start && $0.day < end && $0.setCount > 0 }
        return (start.formatted(.dateTime.month(.wide)), start, ss)
    }

    var body: some View {
        let m = Self.month(store.data)
        let vol = m.sessions.reduce(0) { $0 + $1.volumeKg }
        if !m.sessions.isEmpty {
            Button { open = true } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("YOUR MONTHLY WRAP").font(.gwLabel(11.5)).tracking(1.6).foregroundStyle(Color(hex: 0xf3d27a))
                        Text("\(m.name) of Iron".uppercased()).font(.custom("Anton-Regular", size: 24)).foregroundStyle(Color(hex: 0xf6f2e8))
                        Text("\(m.sessions.count) sessions · \(Units.formatBig(Units.display(vol, unit: store.unit))) \(store.unit) moved").font(.gw(14)).foregroundStyle(Color(hex: 0xf6f2e8).opacity(0.75))
                    }
                    Spacer()
                    Image(systemName: "play.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(.black)
                        .frame(width: 46, height: 46).background(Circle().fill(Color(hex: 0xf6f2e8)))
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
                .background(
                    ZStack {
                        Color(hex: 0x121214)
                        RadialGradient(colors: [Color(hex: 0xe23b3b, alpha: 0.35), .clear], center: .topLeading, startRadius: 0, endRadius: 260)
                        RadialGradient(colors: [Color(hex: 0xf3d27a, alpha: 0.22), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 280)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                )
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color(hex: 0xf3d27a, alpha: 0.28)))
            }
            .buttonStyle(.plain)
            .fullScreenCover(isPresented: $open) { WrapStory(name: m.name, sessions: m.sessions) }
        }
    }
}

/// A short story of the month, a page at a time.
struct WrapStory: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let name: String
    let sessions: [Session]
    @State private var page = 0

    var body: some View {
        let vol = sessions.reduce(0) { $0 + $1.volumeKg }
        let sets = sessions.reduce(0) { $0 + $1.setCount }
        let reps = sessions.reduce(0) { $0 + $1.exercises.reduce(0) { $0 + $1.sets.reduce(0) { $0 + $1.reps } } }
        var byEx: [String: Double] = [:]
        for s in sessions { for e in s.exercises { byEx[e.name, default: 0] += e.sets.reduce(0) { $0 + $1.kg * Double($1.reps) } } }
        let top = byEx.max { $0.value < $1.value }
        let like = Ladders.year.last { vol >= $0.0 }
        let pages: [(String, String, String)] = [
            ("\(name) of Iron", "\(sessions.count)", "sessions. You turned up."),
            ("You moved", "\(Units.formatBig(Units.display(vol, unit: store.unit))) \(store.unit)", like.map { "About the weight of \($0.2) \($0.1)" } ?? "Every set counts."),
            ("Sets and reps", "\(sets) · \(reps)", "sets · reps, one at a time."),
            ("Your big lift", top?.key ?? "—", top.map { "\(Units.formatBig(Units.display($0.value, unit: store.unit))) \(store.unit) on this one lift" } ?? ""),
            ("Next month", "Keep going", "Same again, a little heavier.")
        ]
        let p = pages[min(page, pages.count - 1)]
        return ZStack {
            Color(hex: 0x0b0b0d).ignoresSafeArea()
            RadialGradient(colors: [Color(hex: 0xe23b3b, alpha: 0.4), .clear], center: .top, startRadius: 0, endRadius: 520).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 4) {
                    ForEach(0..<pages.count, id: \.self) { i in Capsule().fill(i <= page ? Color.white : Color.white.opacity(0.25)).frame(height: 3) }
                }
                Spacer()
                Text(p.0.uppercased()).font(.custom("BarlowCondensed-Bold", size: 18)).tracking(2).foregroundStyle(Color(hex: 0xf3d27a))
                Text(p.1).font(.custom("Anton-Regular", size: 64)).foregroundStyle(.white).minimumScaleFactor(0.4).lineLimit(2)
                Text(p.2).font(.custom("Barlow-Regular", size: 20)).foregroundStyle(.white.opacity(0.8))
                Spacer()
                Button(page < pages.count - 1 ? "Next" : "Done") { if page < pages.count - 1 { withAnimation { page += 1 } } else { dismiss() } }
                    .buttonStyle(BigButtonStyle())
            }
            .padding(24)
        }
        .onTapGesture { if page < pages.count - 1 { withAnimation { page += 1 } } else { dismiss() } }
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).foregroundStyle(.white).padding(20) }
                .padding(.top, 14)
        }
    }
}

// MARK: Milestones

struct MilestonesView: View {
    @EnvironmentObject var store: Store
    @State private var recap = false

    var body: some View {
        let s = Theme.skin
        let start = Date().weekStart
        let week = store.data.sessions.filter { $0.day >= start }
        let lastStart = start.adding(days: -7)
        let last = store.data.sessions.filter { $0.day >= lastStart && $0.day < start && $0.setCount > 0 }
        let doneSets = week.reduce(0) { $0 + $1.setCount }
        let goalSets = store.data.plan.filter { !$0.isRest }.reduce(0) { $0 + $1.exercises.reduce(0) { $0 + $1.sets } }
        let workouts = DayMenu.workouts(store.data.plan).map(\.title)

        VStack(alignment: .leading, spacing: 14) {
            if !last.isEmpty {
                Button { recap = true } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "trophy").foregroundStyle(Color(hex: 0xf3d27a))
                        Text("Last week's recap").font(.gwTitle(17)).gwTitleCase().foregroundStyle(s.ink)
                        Spacer()
                        Text("›").font(.system(size: 20, weight: .semibold)).foregroundStyle(s.muted)
                    }
                    .padding(.horizontal, 16).frame(minHeight: 52)
                    .background(RoundedRectangle(cornerRadius: min(14, s.cardRadius), style: .continuous).fill(LinearGradient(colors: [Color(hex: 0xf3d27a, alpha: 0.12), .clear], startPoint: .leading, endPoint: .trailing)))
                    .overlay(RoundedRectangle(cornerRadius: min(14, s.cardRadius), style: .continuous).stroke(Color(hex: 0xf3d27a, alpha: 0.35)))
                }
                .buttonStyle(.plain)
                .sheet(isPresented: $recap) { WeekRecapSheet(week: last, start: lastStart).presentationDetents([.large]) }
            }

            HStack(spacing: 10) {
                GoalTile(label: "Sets", value: doneSets, goal: goalSets, unit: "", color: s.accent)
                GoalTile(label: "Walking", value: Int(store.walkMinutes(weekOf: Date())), goal: store.walkGoalMin, unit: " min", color: Color(hex: 0x9a73e6))
            }
            if !workouts.isEmpty {
                Text("Weekly goal: one session each of \(workouts.joined(separator: ", "))").font(.gw(14)).foregroundStyle(s.muted)
            }

            WeekTally(week: week, lastWeekKg: last.reduce(0) { $0 + $1.volumeKg })
            GymTimeCard()
            StreaksCard()
            YearRecap()
            LiftedByMonth()
            TrophyCabinet()
        }
    }
}

struct GoalTile: View {
    let label: String
    let value: Int
    let goal: Int
    let unit: String
    let color: Color
    var body: some View {
        let s = Theme.skin
        let pct = goal > 0 ? min(1, Double(value) / Double(goal)) : 0
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased()).font(.gwLabel(11.5)).tracking(1.4).foregroundStyle(s.muted)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(value)").font(.gwNumber(30)).foregroundStyle(s.ink)
                Text("/\(goal)\(unit)").font(.gw(13, .semibold)).foregroundStyle(s.muted)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.fg.opacity(0.08))
                    Capsule().fill(color).frame(width: g.size.width * pct)
                }
            }
            .frame(height: 5)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: min(16, s.cardRadius), style: .continuous).fill(LinearGradient(colors: [s.card, s.card2], startPoint: .top, endPoint: .bottom)))
        .overlay(RoundedRectangle(cornerRadius: min(16, s.cardRadius), style: .continuous).stroke(value >= goal && goal > 0 ? color.opacity(0.6) : s.cardBorder))
    }
}

/// Total lifted this week, the day letters, and what it weighs as much as.
struct WeekTally: View {
    @EnvironmentObject var store: Store
    let week: [Session]
    let lastWeekKg: Double

    var body: some View {
        let s = Theme.skin
        let kg = week.reduce(0) { $0 + $1.volumeKg }
        let shown = Units.display(kg, unit: store.unit)
        let gi = Ladders.week.lastIndex { kg >= $0.0 }
        let got = gi.map { Ladders.week[$0] }
        let nextIndex: Int = gi.map { $0 + 1 } ?? 0
        let next: (Double, String, String)? = nextIndex < Ladders.week.count ? Ladders.week[nextIndex] : nil
        let lo = got?.0 ?? 0
        let pct = next.map { min(1, (kg - lo) / ($0.0 - lo)) } ?? 1
        let trained = Set(week.filter { $0.setCount > 0 }.map { $0.day.weekdayIndex })
        let today = Date().weekdayIndex

        VStack(alignment: .leading, spacing: 10) {
            GWLabel("Total lifted this week")
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(Units.formatBig(shown)).font(.gwNumber(46)).foregroundStyle(s.ink)
                Text(store.unit).font(.gwNumber(20)).foregroundStyle(s.muted)
            }
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(kg == 0 ? "Log a set to start the tally" : got.map { "As heavy as \($0.2) \($0.1)" } ?? "Keep going").font(.gw(14)).foregroundStyle(s.muted)
                    if lastWeekKg > 0 {
                        let d = Units.display(kg - lastWeekKg, unit: store.unit)
                        Text("\(d >= 0 ? "+" : "−")\(Units.formatBig(abs(d))) \(store.unit) vs last week").font(.gw(14)).foregroundStyle(d >= 0 ? Theme.good : s.muted)
                    }
                }
                Spacer()
                HStack(spacing: 7) {
                    ForEach(0..<7, id: \.self) { i in
                        Text(["M", "T", "W", "T", "F", "S", "S"][i]).font(.gw(11.5, .bold))
                            .foregroundStyle(i == today ? s.who : (trained.contains(i) ? s.ink : s.muted.opacity(0.7)))
                            .underline(trained.contains(i), color: s.accent)
                    }
                }
            }
            Divider().overlay(s.line)
            if let n = next {
                HStack(spacing: 12) {
                    Text(n.1).font(.system(size: 34))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Next: \(n.2)").font(.gw(17, .bold)).foregroundStyle(s.ink)
                        Text("\(Units.formatBig(Units.display(n.0 - kg, unit: store.unit))) \(store.unit) to go · \(Units.formatBig(Units.display(n.0, unit: store.unit))) \(store.unit)").font(.gw(13)).foregroundStyle(s.muted)
                    }
                }
                HStack(spacing: 8) {
                    Text(n.1).font(.system(size: 18))
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.fg.opacity(0.08))
                            Capsule().fill(s.accent).frame(width: max(6, g.size.width * pct))
                        }
                    }
                    .frame(height: 6)
                    Text("🏁").font(.system(size: 18))
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(Ladders.week.enumerated()), id: \.offset) { i, m in
                            Text(m.1).font(.system(size: 20))
                                .grayscale(kg >= m.0 ? 0 : 1).opacity(kg >= m.0 ? 1 : 0.4)
                                .frame(width: 36, height: 36)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.fg.opacity(0.04)))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(next.map { $0.0 == m.0 } ?? false ? s.accent : .clear, style: StrokeStyle(lineWidth: 1, dash: [3, 2])))
                        }
                    }
                }
            }
        }
        .card()
    }
}

/// The website's yearly recap and Heavy ladder.
struct YearRecap: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let s = Theme.skin
        let cal = Calendar.gym
        let yr = cal.component(.year, from: Date())
        let ss = store.data.sessions.filter { cal.component(.year, from: $0.day) == yr && $0.setCount > 0 }
        let kg = ss.reduce(0) { $0 + $1.volumeKg }
        let sets = ss.reduce(0) { $0 + $1.setCount }
        let reps = ss.reduce(0) { $0 + $1.exercises.reduce(0) { $0 + $1.sets.reduce(0) { $0 + $1.reps } } }
        let pi = Ladders.year.lastIndex { kg >= $0.0 }
        let past = pi.map { Ladders.year[$0] }
        let yNext: Int = pi.map { $0 + 1 } ?? 0
        let next: (Double, String, String)? = yNext < Ladders.year.count ? Ladders.year[yNext] : nil
        let pct = next.map { kg / $0.0 } ?? 1
        let doy = max(1.0, Date().timeIntervalSince(cal.date(from: DateComponents(year: yr, month: 1, day: 1))!) / 86400)
        let proj = kg / doy * 365
        let pj = Ladders.year.last { proj >= $0.0 }

        VStack(alignment: .leading, spacing: 12) {
            Text("\(String(yr)) RECAP · YOUR YEAR SO FAR").font(.gwTitle(15)).tracking(1.4).foregroundStyle(s.ink).padding(.top, 10)
            if sets == 0 {
                Text("Your yearly lifting recap appears once you log a set.").font(.gw(15)).foregroundStyle(s.muted).card()
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    sectionHead("Total lifted in \(String(yr))")
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(Units.formatBig(Units.display(kg, unit: store.unit))).font(.gwNumber(40)).foregroundStyle(s.ink)
                        Text(store.unit).font(.gwNumber(18)).foregroundStyle(s.muted)
                    }
                    if let p = past {
                        let times = kg / p.0
                        (Text("\(p.1) You've lifted about ") + Text(times >= 2 ? "\(times >= 10 ? Units.formatBig(times) : String(format: "%.1f", times)) × \(p.2)" : p.2).bold() + Text(times >= 2 ? " this year." : "."))
                            .font(.gw(16)).foregroundStyle(s.ink)
                    }
                    if let n = next {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                (Text(pct >= 0.75 ? "Nearly there: " : "Next up: ") + Text("\(n.1) ") + Text(n.2).bold()).font(.gw(14.5)).foregroundStyle(s.ink)
                                Spacer()
                                Text("\(Int((pct * 100).rounded()))%").font(.gw(13)).foregroundStyle(s.muted)
                            }
                            GeometryReader { g in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Theme.fg.opacity(0.08))
                                    Capsule().fill(s.accent).frame(width: g.size.width * min(1, pct))
                                }
                            }
                            .frame(height: 6)
                            Text("\(Units.formatBig(Units.display(n.0 - kg, unit: store.unit))) \(store.unit) to go").font(.gw(13)).foregroundStyle(s.muted)
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 6).fill(s.isLight ? s.inset : Color.black.opacity(0.35)))
                    }
                    if let pj {
                        Text("At this pace you'll finish \(String(yr)) around \(Units.formatBig(Units.display(proj, unit: store.unit))) \(store.unit), roughly \(pj.1) \(pj.2).").font(.gw(13.5)).foregroundStyle(s.muted)
                    }
                    HStack {
                        stat("\(Set(ss.map(\.day)).count)", "sessions")
                        stat(Units.formatBig(Double(sets)), "sets")
                        stat(Units.formatBig(Double(reps)), "reps")
                    }
                    .padding(.top, 4)
                }
                .card()

                VStack(alignment: .leading, spacing: 0) {
                    sectionHead("The heavy ladder").padding(.bottom, 12)
                    let lo = max(0, (pi ?? 0) - 3)
                    let hi = min(Ladders.year.count - 1, (pi ?? -1) + 3)
                    ForEach(Array(Ladders.year[lo...hi].enumerated()), id: \.offset) { k, m in
                        let reached = kg >= m.0
                        let isNow = (pi.map { Ladders.year[$0].0 == m.0 }) ?? false
                        HStack(spacing: 12) {
                            ZStack {
                                if k < hi - lo { Rectangle().fill(reached ? s.accent : Theme.fg.opacity(0.15)).frame(width: 2).offset(y: 16) }
                                Circle().fill(reached ? s.accent : Theme.fg.opacity(0.2)).frame(width: isNow ? 14 : 10, height: isNow ? 14 : 10)
                                    .overlay(Circle().stroke(Color.white, lineWidth: isNow ? 2 : 0))
                            }
                            .frame(width: 16, height: 34)
                            Text("\(m.1) \(m.2)").font(.gw(16, isNow ? .bold : .regular)).foregroundStyle(reached ? s.ink : s.muted)
                            Text("\(Units.formatBig(Units.display(m.0, unit: store.unit))) \(store.unit)" + (reached ? " · ×\(String(format: "%.1f", kg / m.0))" : ""))
                                .font(.gw(12.5)).foregroundStyle(s.muted)
                        }
                    }
                    Text("Weights are rough estimates.").font(.gw(12.5)).foregroundStyle(s.muted).padding(.top, 10)
                }
                .card()
            }
        }
    }

    private func sectionHead(_ t: String) -> some View {
        HStack(spacing: 8) {
            Rectangle().fill(Theme.skin.accent).frame(width: 14, height: 2)
            Text(t.uppercased()).font(.gwLabel(12)).tracking(1.6).foregroundStyle(Theme.muted)
        }
    }
    private func stat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 2) {
            Text(v).font(.gwNumber(22)).foregroundStyle(Theme.ink)
            Text(l).font(.gw(13)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }
}

struct LiftedByMonth: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let s = Theme.skin
        let cal = Calendar.gym
        let yr = cal.component(.year, from: Date())
        let months: [Double] = (1...12).map { m in
            store.data.sessions.filter { cal.component(.year, from: $0.day) == yr && cal.component(.month, from: $0.day) == m }.reduce(0) { $0 + $1.volumeKg }
        }
        let mx = max(1, months.max() ?? 1)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Rectangle().fill(s.accent).frame(width: 14, height: 2)
                Text("LIFTED BY MONTH").font(.gwLabel(12)).tracking(1.6).foregroundStyle(s.muted)
            }
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(0..<12, id: \.self) { i in
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2).fill(months[i] > 0 ? AnyShapeStyle(LinearGradient(colors: [s.accent, s.accentDeep], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Theme.fg.opacity(0.05)))
                            .frame(height: max(3, 70 * months[i] / mx))
                        Text(["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"][i]).font(.gw(11)).foregroundStyle(s.muted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 92, alignment: .bottom)
        }
        .card()
    }
}

/// Last week's recap.
struct WeekRecapSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let week: [Session]
    let start: Date

    var body: some View {
        let kg = week.reduce(0) { $0 + $1.volumeKg }
        let before = store.data.sessions.filter { $0.day >= start.adding(days: -7) && $0.day < start }.reduce(0) { $0 + $1.volumeKg }
        let sets = week.reduce(0) { $0 + $1.setCount }
        var prs: [String] = []
        for s in week { for e in s.exercises {
            let top = e.sets.map(\.kg).max() ?? 0
            let prior = store.data.sessions.filter { $0.day < s.day }.flatMap { $0.exercises.filter { $0.name == e.name }.flatMap(\.sets) }.map(\.kg).max() ?? 0
            if prior > 0 && top > prior + 0.01 && !prs.contains(e.name) { prs.append(e.name) }
        } }
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Last week").font(.gwDisplay(30)).gwDayCase().modifier(Lean())
                    Spacer()
                    Button("Done") { dismiss() }.font(.gw(16, .semibold))
                }
                Text("Week of \(start.formatted(.dateTime.day().month(.wide)))").font(.gw(15)).foregroundStyle(Theme.muted)
                HStack(spacing: 10) {
                    StatTile(value: "\(Set(week.map(\.day)).count)", label: "sessions")
                    StatTile(value: "\(sets)", label: "sets")
                    StatTile(value: Units.formatBig(Units.display(kg, unit: store.unit)), label: "\(store.unit) lifted")
                }
                if before > 0 {
                    let d = Units.display(kg - before, unit: store.unit)
                    Text("\(d >= 0 ? "+" : "−")\(Units.formatBig(abs(d))) \(store.unit) on the week before").font(.gw(16, .bold)).foregroundStyle(d >= 0 ? Theme.good : Theme.muted)
                }
                VStack(alignment: .leading, spacing: 8) {
                    GWLabel(prs.isEmpty ? "No new PBs" : "\(prs.count) new PB\(prs.count == 1 ? "" : "s")", color: Theme.gold)
                    ForEach(prs, id: \.self) { n in Label(n, systemImage: "trophy.fill").font(.gw(15, .semibold)).foregroundStyle(Theme.ink) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
                ForEach(week.sorted { $0.day < $1.day }) { s in
                    HStack {
                        Text(s.day.formatted(.dateTime.weekday(.wide))).font(.gw(15, .semibold))
                        Text(s.title).font(.gw(15)).foregroundStyle(Theme.muted)
                        Spacer()
                        Text("\(s.setCount) sets").font(.gw(14)).foregroundStyle(Theme.muted)
                    }
                }
            }
            .padding(20)
        }
        .gwScreen()
    }
}

// MARK: Calendar

struct CalendarView: View {
    static func color(for sess: Session?, plan: [PlanDay], fallback: Color) -> Color {
        guard let ss = sess else { return .clear }
        if let pd = plan.first(where: { $0.title == ss.title }) { return Theme.dayColor(pd) }
        return fallback
    }
    @EnvironmentObject var store: Store
    @State private var monthOffset = 0
    @State private var picked: Session?

    var body: some View {
        let s = Theme.skin
        let cal = Calendar.gym
        let first = cal.date(byAdding: .month, value: monthOffset, to: cal.date(from: cal.dateComponents([.year, .month], from: Date()))!)!
        let days = cal.range(of: .day, in: .month, for: first)!.count
        let lead = first.weekdayIndex
        let byDay = Dictionary(store.data.sessions.filter { $0.setCount > 0 }.map { ($0.day, $0) }, uniquingKeysWith: { a, _ in a })
        let count = byDay.keys.filter { cal.isDate($0, equalTo: first, toGranularity: .month) }.count

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { monthOffset -= 1 } label: { Image(systemName: "chevron.left") }.buttonStyle(IconButtonStyle())
                Spacer()
                VStack(spacing: 0) {
                    Text(first.formatted(.dateTime.month(.wide).year())).font(.gwTitle(20)).gwTitleCase()
                    Text("\(count) session\(count == 1 ? "" : "s")").font(.gw(13)).foregroundStyle(s.muted)
                }
                Spacer()
                Button { monthOffset += 1 } label: { Image(systemName: "chevron.right") }.buttonStyle(IconButtonStyle()).disabled(monthOffset >= 0)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(0..<7, id: \.self) { i in Text(["M", "T", "W", "T", "F", "S", "S"][i]).font(.gwLabel(11)).foregroundStyle(s.muted) }
                ForEach(0..<lead, id: \.self) { _ in Color.clear.frame(height: 42) }
                ForEach(1...days, id: \.self) { d in
                    let day = cal.date(byAdding: .day, value: d - 1, to: first)!.dayStart
                    let sess = byDay[day]
                    let isToday = day == Date().dayStart
                    let color: Color = Self.color(for: sess, plan: store.data.plan, fallback: s.accent)
                    Button { picked = sess } label: {
                        VStack(spacing: 3) {
                            Text("\(d)").font(.gw(14, sess != nil ? .bold : .regular)).foregroundStyle(sess != nil ? s.ink : s.muted)
                            Circle().fill(color).frame(width: 6, height: 6)
                        }
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .background(RoundedRectangle(cornerRadius: 10).fill(sess != nil ? color.opacity(0.14) : Theme.fg.opacity(0.03)))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(isToday ? s.accent : .clear, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .disabled(sess == nil)
                }
            }
        }
        .card()
        .sheet(item: $picked) { ss in NavigationStack { SessionDetail(session: ss) } }
    }
}

// MARK: PBs

struct PBsView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let sessions = store.data.sessions.filter { $0.setCount > 0 }
        let names = Set(sessions.flatMap { $0.exercises.map(\.name) })
        let bests = names.compactMap { n in Coach.bests(n, sessions: sessions).map { (n, $0) } }.sorted { $0.1.e1rm > $1.1.e1rm }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                GWLabel("PB vault", color: Theme.gold)
                Spacer()
                Text("\(bests.count) lifts").font(.gw(13)).foregroundStyle(Theme.muted)
            }
            if bests.isEmpty { Text("Your best lifts appear here as you train.").font(.gw(15)).foregroundStyle(Theme.muted) }
            ForEach(bests, id: \.0) { b in
                NavigationLink {
                    ScrollView { ExerciseHistory(name: b.0).padding() }.gwScreen().navigationTitle(b.0)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "trophy.fill").foregroundStyle(Theme.gold)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(b.0).font(.gw(16, .semibold)).foregroundStyle(Theme.ink)
                            Text("1RM ≈ \(store.show(b.1.e1rm)) \(store.unit)").font(.gw(12.5)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Text("\(store.show(b.1.kg)) \(store.unit) × \(b.1.reps)").font(.gwButton(17)).foregroundStyle(Theme.skin.labelColor)
                        Image(systemName: "chevron.right").font(.gw(12)).foregroundStyle(Theme.muted)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .card(tint: Theme.gold)
    }
}

// MARK: Trophy cabinet (badges), like the website's

struct TrophyCabinet: View {
    @EnvironmentObject var store: Store
    @State private var cat = "Up next"
    @State private var picked: Arena.Badge?

    var body: some View {
        let s = Theme.skin
        let all = Arena.badges(store.data)
        let earned = all.filter(\.earned)
        let cats = ["Up next", "Consistency", "Volume", "Strength", "Arena", "Coach"]
        let list: [Arena.Badge] = cat == "Up next"
            ? Array(all.filter { !$0.earned }.sorted { $0.current / max(1, $0.goal) > $1.current / max(1, $1.goal) }.prefix(9))
            : all.filter { $0.category == cat }
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                ZStack {
                    Circle().stroke(Theme.fg.opacity(0.08), lineWidth: 8)
                    Circle().trim(from: 0, to: CGFloat(earned.count) / CGFloat(max(1, all.count))).stroke(LinearGradient(colors: [Color(hex: 0xff922b), s.accent], startPoint: .top, endPoint: .bottom), style: StrokeStyle(lineWidth: 8, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack(spacing: -2) {
                        Text("\(earned.count)").font(.gwNumber(34)).foregroundStyle(s.ink)
                        Text("OF \(all.count)").font(.gwLabel(10)).foregroundStyle(s.muted)
                    }
                }
                .frame(width: 92, height: 92)
                VStack(alignment: .leading, spacing: 6) {
                    Label("TROPHY CABINET", systemImage: "trophy").font(.gwLabel(12)).tracking(1.4).foregroundStyle(Color(hex: 0xf3d27a))
                    Text("\(earned.count) badge\(earned.count == 1 ? "" : "s") earned").font(.gwTitle(22)).gwTitleCase().foregroundStyle(s.ink)
                    HStack(spacing: 6) {
                        ForEach(earned.suffix(4)) { b in
                            Text(b.emoji).font(.system(size: 16)).frame(width: 34, height: 34)
                                .background(Circle().fill(Color(hex: 0xf3d27a, alpha: 0.15))).overlay(Circle().stroke(Color(hex: 0xf3d27a, alpha: 0.6)))
                        }
                    }
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(cats, id: \.self) { c in
                        let n = all.filter { $0.category == c }
                        Button { cat = c } label: {
                            HStack(spacing: 5) {
                                Text(c.uppercased()).font(.gwButton(13)).tracking(0.8)
                                if c != "Up next" { Text("\(n.filter(\.earned).count)/\(n.count)").font(.gw(11, .semibold)).opacity(0.75) }
                            }
                            .padding(.horizontal, 12).frame(minHeight: 32)
                            .foregroundStyle(cat == c ? s.onPill : s.muted)
                            .background(Capsule().fill(cat == c ? AnyShapeStyle(LinearGradient(colors: [s.pill, s.pillDeep], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Theme.fg.opacity(0.05))))
                            .overlay(Capsule().stroke(cat == c ? .clear : Theme.fg.opacity(0.1)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if cat == "Up next" {
                Text("The badges you're closest to. Tap one for details.").font(.gw(14)).foregroundStyle(s.muted)
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.fg.opacity(0.04)))
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(list) { b in
                    Button { picked = b } label: { tile(b) }.buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(
            ZStack {
                LinearGradient(colors: [s.card, s.card2], startPoint: .top, endPoint: .bottom)
                if !s.isLight { RadialGradient(colors: [Color(hex: 0xe23b3b, alpha: 0.25), .clear], center: .topLeading, startRadius: 0, endRadius: 260) }
            }
            .clipShape(RoundedRectangle(cornerRadius: min(22, s.cardRadius), style: .continuous))
        )
        .overlay(RoundedRectangle(cornerRadius: min(22, s.cardRadius), style: .continuous).stroke(s.cardBorder))
        .sheet(item: $picked) { b in
            VStack(spacing: 12) {
                Text(b.emoji).font(.system(size: 70)).grayscale(b.earned ? 0 : 1).opacity(b.earned ? 1 : 0.5)
                Text(b.name).font(.gwTitle(30)).gwTitleCase()
                Text(b.desc).font(.gw(16)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                if b.earned {
                    Text("✓ Earned").font(.gw(16, .bold)).foregroundStyle(Theme.good)
                } else {
                    ProgressView(value: min(1, b.current / max(1, b.goal))).tint(Theme.accent).padding(.horizontal, 30)
                    Text("\(Units.formatBig(b.current)) of \(Units.formatBig(b.goal))").font(.gw(14)).foregroundStyle(Theme.muted)
                }
            }
            .padding(30)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .gwScreen()
            .presentationDetents([.medium])
        }
    }

    private func tile(_ b: Arena.Badge) -> some View {
        let s = Theme.skin
        let pct = min(1, b.current / max(1, b.goal))
        return VStack(spacing: 6) {
            ZStack {
                Circle().stroke(Theme.fg.opacity(0.08), lineWidth: 4)
                Circle().trim(from: 0, to: b.earned ? 1 : pct).stroke(b.earned ? Color(hex: 0xf3d27a) : s.accent, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
                Text(b.emoji).font(.system(size: 24)).grayscale(b.earned ? 0 : 0.9).opacity(b.earned ? 1 : 0.6)
            }
            .frame(width: 54, height: 54)
            Text(b.name).font(.gw(12.5, .bold)).foregroundStyle(s.ink).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
            Text(b.earned ? "Earned" : "\(Units.formatBig(b.current)) / \(Units.formatBig(b.goal))").font(.gw(11)).foregroundStyle(s.muted).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.vertical, 12).padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: 132)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.fg.opacity(0.03)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.fg.opacity(0.07)))
    }
}
