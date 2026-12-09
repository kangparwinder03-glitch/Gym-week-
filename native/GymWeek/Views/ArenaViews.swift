import SwiftUI
import UIKit

// MARK: - The Arena tab: rank, ghost race, Gym Bingo, boss fights and badges

struct ArenaTab: View {
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    GWHeader()
                    GWTitle(text: "Arena")
                    ArenaView()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .onAppear {
                if let to = UserDefaults.standard.string(forKey: "arenaScroll") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { proxy.scrollTo(to, anchor: .top) }
                }
            }
        }
        .gwScreen()
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Arena: rank, ghost race, Gym Bingo and boss fights

struct ArenaView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            RankCard()
            MonstersCard()
            MuscleExplorerCard().id("explorer")
            CardioScoreCard()
            SpinWheelCard().id("spin")
            FinisherDiceCard().id("dice")
            BingoCard()
            GhostCard()
            BossCard()
        }
    }
}

struct RankCard: View {
    @EnvironmentObject var store: Store
    @State private var showWeek = true

    var body: some View {
        let s = Theme.skin
        let st = Rank.state(store.data)
        let rp = st.now
        let tier = Rank.tier(rp)
        let ti = Rank.tiers.firstIndex { $0.id == tier.id } ?? 0
        let next: Rank.Tier? = ti + 1 < Rank.tiers.count ? Rank.tiers[ti + 1] : nil
        let into: Double = next.map { Double(rp - tier.rp) / Double($0.rp - tier.rp) } ?? 1
        let lv = Rank.level(store.data)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                ZStack {
                    Hexagon().fill(LinearGradient(colors: [tier.color, tier.color2], startPoint: .top, endPoint: .bottom))
                    Hexagon().stroke(Color.white.opacity(0.35), lineWidth: 1.5).padding(5)
                    Text("\(ti + 1)").font(.custom("Anton-Regular", size: 30)).foregroundStyle(.white)
                }
                .frame(width: 64, height: 70)
                .shadow(color: tier.color.opacity(0.6), radius: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text("YOUR RANK").font(.gwLabel(11)).tracking(1.4).foregroundStyle(s.muted)
                    Text(tier.name.uppercased()).font(.custom("Anton-Regular", size: 34)).foregroundStyle(tier.color)
                    Text("\(Units.formatBig(Double(rp))) RP · Level \(lv.level)").font(.gw(14, .semibold)).foregroundStyle(s.ink)
                }
                Spacer(minLength: 0)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.fg.opacity(0.08))
                    Capsule().fill(LinearGradient(colors: [tier.color, tier.color2], startPoint: .leading, endPoint: .trailing)).frame(width: g.size.width * min(1, max(0, into)))
                }
            }
            .frame(height: 7)
            HStack {
                if let n = next { (Text("\(Units.formatBig(Double(n.rp - rp))) RP").bold() + Text(" to \(n.name)")).font(.gw(13)) } else { Text("Top rank. Defend it.").font(.gw(13, .bold)) }
                Spacer()
                Text(ti > 0 ? "Below \(Units.formatBig(Double(tier.rp))) RP: back to \(Rank.tiers[ti - 1].name)" : "Every session earns RP").font(.gw(12)).foregroundStyle(s.muted)
            }
            .foregroundStyle(s.ink)

            if let w = st.current { weekPanel(w, rp: rp, tierIndex: ti) }

            if !st.history.isEmpty {
                HStack(spacing: 8) {
                    ForEach(Array(st.history.suffix(4).reversed().enumerated()), id: \.offset) { _, h in
                        VStack(spacing: 2) {
                            Text(h.start.formatted(.dateTime.day().month(.abbreviated))).font(.gw(11)).foregroundStyle(s.muted)
                            Text("\(h.delta >= 0 ? "+" : "")\(h.delta)").font(.gwNumber(18)).foregroundStyle(h.delta >= 0 ? Theme.good : s.labelColor)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.fg.opacity(0.04)))
                    }
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(Rank.tiers.enumerated()), id: \.offset) { i, t in
                        VStack(spacing: 3) {
                            Circle().fill(i <= ti ? t.color : Theme.fg.opacity(0.12)).frame(width: 12, height: 12)
                                .shadow(color: i <= ti ? t.color : .clear, radius: 4)
                            Text(t.name.uppercased()).font(.gwLabel(10)).foregroundStyle(i <= ti ? s.ink : s.muted)
                            Text(Units.formatBig(Double(t.rp))).font(.gw(9.5)).foregroundStyle(s.muted)
                        }
                        .frame(width: 66).padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(i == ti ? t.color.opacity(0.14) : Theme.fg.opacity(0.03)))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(i == ti ? t.color : Theme.fg.opacity(0.06)))
                    }
                }
            }
            Text("Level goes up with every kg (1 kg = 1 XP) and never drops. Rank moves with RP each week.").font(.gw(12)).foregroundStyle(s.muted)
            if s.id == "fight" && !st.history.isEmpty {
                let w = st.history.filter { $0.delta >= 0 }.count
                let streak = st.history.reversed().prefix { $0.delta >= 0 }.count
                let avg = st.history.reduce(0) { $0 + $1.delta } / st.history.count
                HStack(spacing: 8) {
                    ForEach([("\(w)–\(st.history.count - w)", "Fight record"), ("\(streak)", "Win streak"), ("\(avg)", "Avg score")], id: \.1) { v, l in
                        VStack(spacing: 0) {
                            Text(v).font(.custom("Teko-SemiBold", size: 28)).foregroundStyle(s.ink)
                            Text(l.uppercased()).font(.gwLabel(9.5)).foregroundStyle(s.muted)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                        .overlay(Rectangle().stroke(s.accent.opacity(0.5)))
                    }
                }
            }
        }
        .card(tint: tier.color)
    }

    @ViewBuilder private func weekPanel(_ w: Rank.Week, rp: Int, tierIndex: Int) -> some View {
        let s = Theme.skin
        let proj = max(0, rp - w.live + w.delta)
        let pt = Rank.tier(proj)
        let move = (Rank.tiers.firstIndex { $0.id == pt.id } ?? 0) - tierIndex
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("THIS WEEK SO FAR").font(.gwLabel(11)).tracking(1.3).foregroundStyle(s.muted)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(w.sessions)").font(.gwNumber(30)).foregroundStyle(s.ink)
                        Text("session\(w.sessions == 1 ? "" : "s")").font(.gw(14, .semibold)).foregroundStyle(s.ink)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(w.delta >= 0 ? "+" : "")\(w.delta) RP").font(.gwNumber(28)).foregroundStyle(w.delta >= 0 ? Theme.good : s.labelColor)
                    Text(move > 0 ? "On track to rank up to \(pt.name)" : move < 0 ? "Heading down to \(pt.name)" : w.delta >= 0 ? "If the week ended now" : "You'd lose ground")
                        .font(.gw(12)).foregroundStyle(s.muted)
                }
            }
            if w.skipped {
                Text("No sessions yet this week. Every session earns RP. A week with none costs 150 RP, and 250 if it's two weeks running.").font(.gw(13.5)).foregroundStyle(s.ink)
            } else {
                ForEach(Array(w.parts.enumerated()), id: \.offset) { _, p in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(p.name).font(.gw(13.5, .semibold)).foregroundStyle(s.ink)
                            Spacer()
                            Text("\(p.value)/\(p.max)").font(.gw(12.5, .bold)).foregroundStyle(s.muted)
                        }
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.fg.opacity(0.07))
                                Capsule().fill(s.accent).frame(width: g.size.width * min(1, Double(p.value) / Double(max(1, p.max))))
                            }
                        }
                        .frame(height: 4)
                        Text(p.note).font(.gw(11.5)).foregroundStyle(s.muted)
                    }
                }
                ForEach(Array(w.pens.enumerated()), id: \.offset) { _, p in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(p.name).font(.gw(13.5, .semibold)).foregroundStyle(s.ink)
                            Text(p.note).font(.gw(11.5)).foregroundStyle(s.muted)
                        }
                        Spacer()
                        Text("\(p.value)").font(.gw(13, .bold)).foregroundStyle(s.labelColor)
                    }
                }
                if w.prevVol > 0 {
                    Text(w.vol > w.prevVol ? "✓ Bigger week than last week's \(Units.formatBig(Units.display(w.prevVol, unit: store.unit))) \(store.unit): +20 RP."
                         : "Lift \(Units.formatBig(Units.display(w.prevVol - w.vol + 1, unit: store.unit))) \(store.unit) more this week than last for +20 RP.")
                        .font(.gw(13)).foregroundStyle(s.ink)
                }
            }
            Text("Session RP counts straight away: 20 for training, up to 20 for time in the gym (30, 45, 60 min), 5 for each lift heavier than last time. You lose RP for lifts weaker than last time (−3), missing your reps (−2), skipping planned exercises (−5), missing a training day (−30), a smaller week, and a week off (−150, then −250).")
                .font(.gw(11.5)).foregroundStyle(s.muted)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: min(14, s.cardRadius)).fill(Color.black.opacity(s.isLight ? 0.04 : 0.25)))
    }
}

struct Hexagon: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        p.move(to: CGPoint(x: r.minX + w / 2, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + h * 0.25))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + h * 0.75))
        p.addLine(to: CGPoint(x: r.minX + w / 2, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + h * 0.75))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + h * 0.25))
        p.closeSubpath()
        return p
    }
}

struct GhostCard: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let rec = Arena.ghostRecord(store.data)
        let stronger = Arena.strongerThanLastMonth(store.data)
        let month = Date().adding(days: -30).formatted(.dateTime.month(.wide))
        let all = Arena.logged(store.data)
        let today = store.session(on: Date())
        let live = today.flatMap { s in Arena.ghost(for: s, in: all).map { (s, Arena.race(s, $0)) } }
        let nextGhost: Session? = {
            guard today == nil else { return nil }
            let p = store.planDay(Date().weekdayIndex)
            guard !p.isRest else { return nil }
            return Arena.ghost(for: Session(day: Date().dayStart, title: p.title, start: Date()), in: all)
        }()

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                GWLabel("Ghost race", color: Theme.accent)
                Spacer()
                Text("\(rec.wins)–\(rec.losses)\(rec.streak > 1 ? " · \(rec.streak) in a row" : "")").font(.gw(13, .bold)).foregroundStyle(Theme.muted)
            }
            HStack(spacing: 0) {
                side("You", rec.wins, Theme.accent)
                VStack(spacing: 2) { Text("👻").font(.system(size: 30)); Text("VS").font(.gwTitle(18)) }.frame(width: 70)
                side("Your ghost", rec.losses, Color(hex: 0x9fb4ff))
            }
            if let st = stronger {
                let word: String = st.pct >= 0 ? "stronger" : "weaker"
                let amount: String = String(format: "%.1f", abs(st.pct))
                HStack(spacing: 0) {
                    Text("You're ").font(.gw(17))
                    Text("\(amount)% \(word)").font(.gw(17, .bold)).foregroundStyle(st.pct >= 0 ? Theme.good : Theme.hot)
                    Text(" than \(month) you").font(.gw(17))
                }
                .lineLimit(1).minimumScaleFactor(0.7)
                Text("Best sets on \(st.lifts) lift\(st.lifts == 1 ? "" : "s"), last 2 weeks against a month before.").font(.gw(12)).foregroundStyle(Theme.muted)
            }
            if let lv = live {
                raceRow(lv.0, lv.1, live: !lv.0.isFinished)
            } else if let g = nextGhost {
                Text("Today's ghost: \(g.day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))). \(g.exercises.count) lifts, \(Units.formatBig(Units.display(g.volumeKg, unit: store.unit))) \(store.unit). Go and beat it.")
                    .font(.gw(14)).padding(10).frame(maxWidth: .infinity, alignment: .leading).well(radius: 12)
            }
            ForEach(Array(rec.recent.prefix(5).enumerated()), id: \.offset) { _, item in
                if item.0.day != Date().dayStart { raceRow(item.0, item.1, live: false) }
            }
            if rec.wins + rec.losses == 0 && live == nil && nextGhost == nil {
                Text("Every workout races the same workout from about a month ago. Your ghost turns up once you've done a workout for 3 weeks or more.")
                    .font(.gw(14)).foregroundStyle(Theme.muted)
            }
            Text("Beat more lifts than your ghost to win: +750 XP.").font(.gw(12)).foregroundStyle(Theme.muted)
        }
        .card()
    }

    private func side(_ who: String, _ n: Int, _ c: Color) -> some View {
        VStack(spacing: 0) {
            Text(who.uppercased()).font(.gwLabel(11)).foregroundStyle(Theme.muted)
            Text("\(n)").font(.gwNumber(40)).foregroundStyle(c)
            Text("races won").font(.gw(11)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .well(radius: 14)
    }

    private func raceRow(_ s: Session, _ r: Arena.Race, live: Bool) -> some View {
        let tot = max(1, r.vol + r.ghostVol)
        let res = live ? "●" : r.won ? "W" : r.lost ? "L" : "D"
        let col = live ? Theme.accent : r.won ? Theme.good : r.lost ? Theme.hot : Theme.muted
        return HStack(spacing: 10) {
            Text(res).font(.gwNumber(18)).foregroundStyle(Theme.onAccent).frame(width: 32, height: 32)
                .background(RoundedRectangle(cornerRadius: min(9, Theme.skin.radius)).fill(col))
            VStack(alignment: .leading, spacing: 3) {
                Text("\(s.day.formatted(.dateTime.weekday(.abbreviated).day())) · \(s.title)").font(.gw(14, .bold)).lineLimit(1)
                Text("vs \(r.ghost.day.formatted(.dateTime.day().month(.abbreviated))) · lifts \(r.wins)–\(r.losses) · \(Units.formatBig(Units.display(r.vol, unit: store.unit))) vs \(Units.formatBig(Units.display(r.ghostVol, unit: store.unit))) \(store.unit)")
                    .font(.gw(12)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
                GeometryReader { g in
                    HStack(spacing: 2) {
                        Capsule().fill(Theme.accent).frame(width: g.size.width * r.vol / tot)
                        Capsule().fill(Color(hex: 0x9fb4ff)).frame(width: max(0, g.size.width * r.ghostVol / tot - 2))
                    }
                }
                .frame(height: 5)
            }
            Spacer(minLength: 0)
            Text(live ? "In play" : r.won ? "+750 XP" : r.lost ? "Lost" : "Draw").font(.gw(12, .bold)).foregroundStyle(col)
        }
    }
}

struct BingoCard: View {
    @EnvironmentObject var store: Store
    @State private var picked: String?

    var body: some View {
        let sq = Arena.bingo(store.data)
        let lines = Arena.bingoLines(sq)
        let inLine = Set(lines.flatMap { $0 })
        let done = sq.filter(\.done).count
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                GWLabel("Gym Bingo", color: Theme.accent)
                Spacer()
                Text("\(done)/16 · \(lines.count) line\(lines.count == 1 ? "" : "s")").font(.gw(13, .bold)).foregroundStyle(Theme.muted)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(Array(sq.enumerated()), id: \.element.id) { i, s in
                    Button { withAnimation(.spring(duration: 0.25)) { picked = picked == s.id ? nil : s.id } } label: {
                        VStack(spacing: 3) {
                            Text(s.emoji).font(.system(size: 20))
                            Text(s.label.uppercased()).font(.gwLabel(9.5)).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center)
                            Text(s.progress).font(.gw(10, .semibold)).foregroundStyle(s.done ? Theme.ink : Theme.muted)
                        }
                        .padding(4)
                        .frame(maxWidth: .infinity)
                        .aspectRatio(1, contentMode: .fit)
                        .background(RoundedRectangle(cornerRadius: min(12, Theme.skin.radius), style: .continuous).fill(s.done ? Theme.accent.opacity(0.16) : Theme.fg.opacity(0.04)))
                        .overlay {
                            if s.done {
                                Circle().fill(Theme.accent.opacity(0.35)).padding(10).rotationEffect(.degrees(-12)).allowsHitTesting(false)
                            }
                        }
                        .overlay(RoundedRectangle(cornerRadius: min(12, Theme.skin.radius), style: .continuous)
                            .stroke(inLine.contains(i) ? Theme.accent : (picked == s.id ? Theme.ink : (s.done ? Theme.accent.opacity(0.6) : Theme.line)), lineWidth: inLine.contains(i) || picked == s.id ? 2 : 1))
                        .shadow(color: inLine.contains(i) ? Theme.accent.opacity(0.5) : .clear, radius: 8)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(s.label): \(s.help). \(s.done ? "Done" : s.progress)")
                }
            }
            if let p = sq.first(where: { $0.id == picked }) {
                HStack(spacing: 10) {
                    Text(p.emoji).font(.system(size: 26))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.label).font(.gw(15, .bold))
                        Text(p.help).font(.gw(13)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(p.done ? "✓ Done" : p.progress).font(.gw(13, .bold)).foregroundStyle(p.done ? Theme.good : Theme.accent)
                }
                .padding(10).well(radius: 12)
            }
            Text("A new card every Monday. Each line is +500 XP; fill the whole card for +2,000.").font(.gw(12)).foregroundStyle(Theme.muted)
        }
        .card()
    }
}

struct BossCard: View {
    @EnvironmentObject var store: Store
    @State private var choosing = false
    @State private var confirmGiveUp = false

    var body: some View {
        let active = store.arenaState.bosses.last { $0.isActive }
        let beaten = store.arenaState.bosses.filter { $0.beaten != nil }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                GWLabel("Boss fight", color: Theme.accent)
                Spacer()
                if !beaten.isEmpty { Text("\(beaten.count) beaten").font(.gw(13, .bold)).foregroundStyle(Theme.muted) }
            }
            if let b = active {
                let p = Arena.bossProgress(b, data: store.data)
                let days = max(0, Calendar.gym.dateComponents([.day], from: Date().dayStart, to: b.until).day ?? 0)
                HStack(spacing: 14) {
                    Text(b.monster).font(.system(size: 58)).scaleEffect(x: -1)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(b.title) of \(b.exercise)").font(.gwTitle(22)).gwTitleCase().lineLimit(2).minimumScaleFactor(0.7)
                        Text("Beat an estimated max of \(store.showWithUnit(b.goalE1)) on \(b.exercise). \(days) day\(days == 1 ? "" : "s") left.")
                            .font(.gw(13)).foregroundStyle(Theme.muted)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("BOSS HP").font(.gwLabel(11)).foregroundStyle(Theme.muted)
                        Spacer()
                        Text("\(Int(((1 - p.pct) * 100).rounded()))%").font(.gwNumber(16)).foregroundStyle(Theme.hot)
                    }
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: min(6, Theme.skin.radius)).fill(Theme.fg.opacity(0.08))
                            RoundedRectangle(cornerRadius: min(6, Theme.skin.radius)).fill(Theme.hotGradient).frame(width: g.size.width * (1 - p.pct))
                        }
                    }
                    .frame(height: 14)
                    Text("Your best since the fight began: \(store.showWithUnit(p.now)) (started at \(store.showWithUnit(b.startE1)))").font(.gw(12)).foregroundStyle(Theme.muted)
                }
                Button("Give up this fight") { confirmGiveUp = true }.font(.gw(13, .bold)).foregroundStyle(Theme.muted)
                    .confirmationDialog("Give up the fight with \(b.title)?", isPresented: $confirmGiveUp, titleVisibility: .visible) {
                        Button("Give up", role: .destructive) { store.giveUpBoss(b.id) }
                    }
            } else {
                let options = Arena.bossCandidates(store.data)
                if options.isEmpty {
                    Text("Pick a lift and a boss appears with a target 5% above your best. Beat it within 4 weeks for +1,500 XP. Log a lift at least twice to unlock a fight.")
                        .font(.gw(14)).foregroundStyle(Theme.muted)
                } else {
                    Text("Pick a lift. A boss appears with a target 5% above your best estimated max. Beat it within 4 weeks for +1,500 XP.")
                        .font(.gw(14)).foregroundStyle(Theme.muted)
                    Button("Choose a boss to fight") { choosing = true }.buttonStyle(BigButtonStyle(hot: true, height: 46))
                        .confirmationDialog("Which lift?", isPresented: $choosing, titleVisibility: .visible) {
                            ForEach(Array(options.prefix(8).enumerated()), id: \.offset) { _, o in
                                Button("\(o.exercise) · best \(store.showWithUnit(o.e1))") { store.startBoss(exercise: o.exercise, e1: o.e1); UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
                            }
                        }
                }
            }
            if !beaten.isEmpty {
                HStack(spacing: 6) {
                    ForEach(beaten.suffix(8)) { b in Text(b.monster).font(.system(size: 22)).opacity(0.85) }
                }
            }
        }
        .card()
    }
}

// MARK: - Badges

struct BadgesView: View {
    @EnvironmentObject var store: Store
    @State private var picked: Arena.Badge?

    var body: some View {
        let all = Arena.badges(store.data)
        let cats = ["Consistency", "Volume", "Strength", "Arena", "Coach"]
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text("\(all.filter(\.earned).count)").font(.gwTitle(54))
                Text("/\(all.count)").font(.gwTitle(26)).foregroundStyle(Theme.muted)
                Spacer()
                GWLabel("Badges earned")
            }
            .card(tint: Theme.gold)
            ForEach(cats, id: \.self) { c in
                let list = all.filter { $0.category == c }
                if !list.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        GWLabel(c, color: Theme.accent)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 10) {
                            ForEach(list) { b in
                                Button { picked = b } label: { tile(b) }.buttonStyle(.plain)
                            }
                        }
                    }
                    .card()
                }
            }
        }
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
        VStack(spacing: 4) {
            Text(b.emoji).font(.system(size: 30)).grayscale(b.earned ? 0 : 1).opacity(b.earned ? 1 : 0.35)
            Text(b.name).font(.gw(12, .bold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                .foregroundStyle(b.earned ? Theme.ink : Theme.muted)
            if !b.earned {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.fg.opacity(0.08))
                        Capsule().fill(Theme.gradient).frame(width: g.size.width * min(1, b.current / max(1, b.goal)))
                    }
                }
                .frame(height: 4)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: 98)
        .background(RoundedRectangle(cornerRadius: min(14, Theme.skin.radius), style: .continuous).fill(b.earned ? Theme.gold.opacity(0.12) : Theme.fg.opacity(0.03)))
        .overlay(RoundedRectangle(cornerRadius: min(14, Theme.skin.radius), style: .continuous).stroke(b.earned ? Theme.gold.opacity(0.6) : Theme.line))
    }
}
