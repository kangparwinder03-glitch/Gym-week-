import SwiftUI
import UIKit

// MARK: - What each look adds beyond colours, from the website:
// hero headers (Arcade 1UP/score, Comic issue number, Chalk date, Gazette masthead), CRT glass,
// chalk tally marks, the Golden Era creed, Fight Night rounds and scorecards, and PB pop-ups dressed for each look.

enum LookKit {
    static var id: String { Theme.skin.id }
    static func roman(_ n: Int) -> String {
        var n = n, s = ""
        for (v, r) in [(10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")] { while n >= v { s += r; n -= v } }
        return s
    }
    static func weekNo(_ d: Date = Date()) -> Int { Calendar(identifier: .iso8601).component(.weekOfYear, from: d) }
    static let creeds = ["Earn the pump.", "Heavy is a feeling. Lift through it.", "Chalk up. Show up.", "Discipline outlasts motivation.", "Every rep is a vote for the body you want.",
                         "Lift with intent. Rest with patience.", "The bar doesn't care how you feel. Lift it anyway.", "Today's warm-up was last year's max.", "Strong is built one Monday at a time.", "Leave the excuses in the locker room."]
    static let bursts = ["POW!", "KA-BOOM!", "WHAM!", "BOOM!", "KA-POW!", "BAM!"]

    static func tally(_ n: Int) -> String {
        var s = ""
        for _ in 0..<(n / 5) { s += "𝍸 " }
        s += String(repeating: "|", count: n % 5)
        return s.trimmingCharacters(in: .whitespaces)
    }
}

/// The strip at the top of the hero card for Arcade, Comic, Chalk and Gazette.
struct HeroDeco: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let s = Theme.skin
        let first = store.data.profile.name.split(separator: " ").first.map(String.init) ?? ""
        let now = Date()
        switch LookKit.id {
        case "arcade":
            let score = String(format: "%06d", Int(Coach.weekVolume(store.data.sessions, weekStart: now.weekStart)))
            let streak = max(1, min(5, Arena.streakWeeks(store.data)))
            HStack {
                cell("1UP", (first.isEmpty ? "PLAYER" : first.uppercased()).prefix(10).description)
                Spacer()
                cell("SCORE", score)
                Spacer()
                cell("STREAK", String(repeating: "♥", count: streak))
            }
            .padding(.horizontal, 12).padding(.vertical, 6)
            .overlay(Rectangle().stroke(s.accent.opacity(0.4)))
        case "comic":
            HStack(spacing: 6) {
                Text("ISSUE #\(LookKit.weekNo())").font(.custom("Bangers-Regular", size: 16)).foregroundStyle(.black)
                    .padding(.horizontal, 8).padding(.vertical, 2).background(Color(hex: 0xffd400)).overlay(Rectangle().stroke(.black, lineWidth: 2))
                Text(now.formatted(.dateTime.weekday(.wide)).uppercased() + (first.isEmpty ? "" : " · STARRING \(first.uppercased())"))
                    .font(.custom("Bangers-Regular", size: 13)).foregroundStyle(.black)
                    .padding(.horizontal, 8).padding(.vertical, 2).background(Color(hex: 0xfff4cf)).overlay(Rectangle().stroke(.black, lineWidth: 2))
                Spacer()
            }
        case "chalk":
            Text(now.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))).font(.custom("Caveat-Bold", size: 18)).foregroundStyle(s.muted)
        case "news":
            let doy = Calendar.current.ordinality(of: .day, in: .year, for: now) ?? 1
            let started = store.data.sessions.map(\.day).min() ?? now
            let vol = max(1, Calendar.current.component(.year, from: now) - Calendar.current.component(.year, from: started) + 1)
            VStack(spacing: 3) {
                Text("The Gym Week Gazette").font(.custom("UnifrakturMaguntia-Book", size: 30)).foregroundStyle(s.ink).lineLimit(1).minimumScaleFactor(0.6)
                Rectangle().fill(s.ink).frame(height: 1)
                HStack {
                    Text("VOL. \(LookKit.roman(min(vol, 39))) · NO. \(doy)")
                    Spacer()
                    Text(now.formatted(.dateTime.weekday(.wide).day().month(.wide).year()).uppercased()).lineLimit(1).minimumScaleFactor(0.6)
                    Spacer()
                    Text("PRICE: ONE REP")
                }
                .font(.custom("OldStandard-Regular", size: 9.5)).foregroundStyle(s.ink)
                Rectangle().fill(s.ink).frame(height: 2)
            }
        default:
            EmptyView()
        }
    }

    private func cell(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(k).font(.custom("PressStart2P-Regular", size: 7)).foregroundStyle(Theme.skin.accent)
            Text(v).font(.custom("VT323-Regular", size: 20)).foregroundStyle(Theme.skin.ink)
        }
    }
}

/// Arcade: faint CRT scan lines over everything.
struct CRTOverlay: View {
    var body: some View {
        if LookKit.id == "arcade" {
            Canvas { ctx, size in
                var y: CGFloat = 0
                while y < size.height { ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(.black.opacity(0.18))); y += 3 }
            }
            .overlay(RadialGradient(colors: [.clear, .black.opacity(0.35)], center: .center, startRadius: 200, endRadius: 600))
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// Golden Era: an original line to start each workout.
struct CreedLine: View {
    let date: Date
    var body: some View {
        if LookKit.id == "golden" {
            let i = abs(Int(date.timeIntervalSince1970 / 86400)) % LookKit.creeds.count
            VStack(spacing: 3) {
                Text("★ TODAY'S CREED ★").font(.custom("Oswald-SemiBold", size: 11)).tracking(2).foregroundStyle(Theme.skin.accent)
                Text(LookKit.creeds[i]).font(.custom("AlfaSlabOne-Regular", size: 17)).foregroundStyle(Theme.skin.ink).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 10)
            .overlay(Rectangle().stroke(Theme.skin.accent.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [6, 3])))
        }
    }
}

/// Fight Night: "Rd 2/3" next to each exercise name.
struct RoundBadge: View {
    let done: Int, target: Int
    var body: some View {
        if LookKit.id == "fight" {
            Text(done >= target ? "\(target) RDS ✓" : "RD \(min(done + 1, target))/\(target)")
                .font(.custom("Teko-SemiBold", size: 15)).foregroundStyle(.white)
                .padding(.horizontal, 7).padding(.vertical, 1)
                .background(Rectangle().fill(done >= target ? Theme.good : Theme.skin.accent))
        }
    }
}

// MARK: Fight Night scorecard: the judges score this session against your last one

struct Scorecard: Identifiable { let id = UUID(); let exercise: String; let rows: [(String, Double, Double, String)]; let hasPrev: Bool }

extension Store {
    func scorecard(_ e: String, on day: Date) -> Scorecard? {
        let now = sets(for: e, on: day)
        guard !now.isEmpty else { return nil }
        let prev = Coach.lastLog(e, before: day, sessions: data.sessions)?.1.sets ?? []
        let vol = { (a: [LoggedSet]) in a.reduce(0) { $0 + $1.kg * Double($1.reps) } }
        let top = { (a: [LoggedSet]) in a.map(\.kg).max() ?? 0 }
        let reps = { (a: [LoggedSet]) in Double(a.reduce(0) { $0 + $1.reps }) }
        return Scorecard(exercise: e, rows: [("Volume", vol(now), vol(prev), "kg"), ("Top weight", top(now), top(prev), unit), ("Total reps", reps(now), reps(prev), "reps")], hasPrev: !prev.isEmpty)
    }
}

struct ScorecardView: View {
    let card: Scorecard
    var close: () -> Void

    var body: some View {
        let wins = card.rows.filter { !card.hasPrev || $0.1 >= $0.2 }.count
        let verdict = !card.hasPrev ? "Debut win" : wins == 3 ? "Unanimous decision" : wins == 2 ? "Split decision" : wins == 1 ? "Split decision (loss)" : "Lost on the cards"
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea().onTapGesture(perform: close)
            VStack(spacing: 10) {
                Text(wins >= 2 || !card.hasPrev ? "YOU WIN" : "REMATCH").font(.custom("Teko-SemiBold", size: 26)).foregroundStyle(.white)
                    .padding(.horizontal, 12).background(Theme.skin.accent)
                Text("\(wins) – \(3 - wins)").font(.custom("Teko-SemiBold", size: 72)).foregroundStyle(.white)
                Text("\(verdict) · \(card.exercise)").font(.custom("Teko-SemiBold", size: 20)).foregroundStyle(.white.opacity(0.85))
                HStack(spacing: 8) {
                    ForEach(card.rows, id: \.0) { r in
                        let w = !card.hasPrev || r.1 >= r.2
                        VStack(spacing: 2) {
                            Text(r.0.uppercased()).font(.gwLabel(9.5)).foregroundStyle(.white.opacity(0.6))
                            Text(w ? "10–9" : "9–10").font(.custom("Teko-SemiBold", size: 24)).foregroundStyle(w ? .white : Theme.skin.accent)
                            Text(Units.formatBig(r.1) + (card.hasPrev ? " vs " + Units.formatBig(r.2) : "") + " \(r.3)").font(.gw(10)).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).padding(8)
                        .background(Rectangle().fill(.white.opacity(0.06)))
                        .overlay(alignment: .top) { Rectangle().fill(w ? Color.white : Theme.skin.accent).frame(height: 2) }
                    }
                }
                Text(card.hasPrev ? "Against your last session · tap to close" : "First time on record · tap to close").font(.gw(12)).foregroundStyle(.white.opacity(0.55))
            }
            .padding(22)
            .background(Rectangle().fill(Color(hex: 0x111114)))
            .overlay(Rectangle().stroke(Theme.skin.accent, lineWidth: 2))
            .padding(24)
            .onTapGesture(perform: close)
        }
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            DispatchQueue.main.asyncAfter(deadline: .now() + 6.5, execute: close)
        }
    }
}

// MARK: PB pop-up dressed for each look (the website's pr-pop)

struct PopCard: View {
    @EnvironmentObject var store: Store
    let tag: String
    let big: String
    let ex: String
    let sub: String
    var emoji: String? = nil
    var isRep = false
    var close: () -> Void
    @State private var pop = false
    @State private var burst = LookKit.bursts.randomElement()!

    var body: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea().onTapGesture(perform: close)
            card
                .scaleEffect(pop ? 1 : 0.6).opacity(pop ? 1 : 0)
                .onTapGesture(perform: close)
        }
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(duration: 0.5, bounce: 0.45)) { pop = true }
        }
    }

    private var first: String { store.data.profile.name.split(separator: " ").first.map(String.init) ?? "" }

    @ViewBuilder private var card: some View {
        switch LookKit.id {
        case "arcade":
            VStack(spacing: 12) {
                Text(isRep ? "NEW REP RECORD!" : (tag == "New PB" ? "NEW HIGH SCORE!" : tag.uppercased())).font(.custom("PressStart2P-Regular", size: 11)).foregroundStyle(Color(hex: 0xffe600))
                FlipBoard(text: big).environment(\.colorScheme, .dark).foregroundStyle(Color(hex: 0xff3d6e))
                Text(ex.uppercased()).font(.custom("PressStart2P-Regular", size: 8)).foregroundStyle(Color(hex: 0x3df5ff))
                Text(sub).font(.custom("VT323-Regular", size: 22)).foregroundStyle(Color(hex: 0xb9a7ff)).multilineTextAlignment(.center)
                Text("1UP \((first.isEmpty ? "PLAYER" : first).uppercased())").font(.custom("PressStart2P-Regular", size: 7)).foregroundStyle(Color(hex: 0xff3d6e))
                Text("▶ PRESS TO CONTINUE").font(.custom("PressStart2P-Regular", size: 7)).foregroundStyle(Color(hex: 0xff3d6e)).opacity(pop ? 1 : 0.2)
                    .animation(.easeInOut(duration: 0.6).repeatForever(), value: pop)
            }
            .padding(22).frame(maxWidth: 300)
            .background(Color(hex: 0x07040f))
            .overlay(Rectangle().stroke(Color(hex: 0xff3df0), lineWidth: 3).padding(4))
            .overlay(Rectangle().stroke(Color(hex: 0xffe600), lineWidth: 3))
        case "comic":
            VStack(spacing: 10) {
                Text(burst).font(.custom("Bangers-Regular", size: 34)).foregroundStyle(Color(hex: 0xe5242b))
                    .padding(.horizontal, 26).padding(.vertical, 16)
                    .background(Starburst().fill(Color(hex: 0xffd400)).overlay(Starburst().stroke(.black, lineWidth: 3)))
                    .rotationEffect(.degrees(-8)).offset(y: -18)
                if let emoji { Text(emoji).font(.system(size: 40)) }
                Text(isRep ? "REP RECORD!" : (tag == "New PB" ? "NEW PERSONAL BEST!" : tag.uppercased())).font(.custom("Bangers-Regular", size: 20)).foregroundStyle(Color(hex: 0xffd400))
                    .padding(.horizontal, 10).background(Color.black)
                FlipBoard(text: big)
                Text(ex.uppercased()).font(.custom("Bangers-Regular", size: 18)).foregroundStyle(.black)
                Text(sub).font(.custom("ComicNeue-Bold", size: 16)).foregroundStyle(.black).multilineTextAlignment(.center)
                Text("Tap to close").font(.custom("ComicNeue-Bold", size: 13)).foregroundStyle(.black)
                    .padding(.horizontal, 12).padding(.vertical, 4).overlay(Capsule().stroke(.black, lineWidth: 2))
            }
            .padding(20).frame(maxWidth: 300)
            .background(Color.white)
            .overlay(Rectangle().stroke(.black, lineWidth: 4))
            .background(Rectangle().fill(.black).offset(x: 8, y: 8))
        case "news":
            VStack(spacing: 6) {
                Text("The Gym Week Gazette").font(.custom("UnifrakturMaguntia-Book", size: 26)).foregroundStyle(.black)
                if let emoji { Text(emoji).font(.system(size: 34)) }
                HStack {
                    Text(Date().formatted(.dateTime.weekday(.wide).day().month(.wide).year()).uppercased())
                    Spacer()
                    Text("LATE EDITION")
                }
                .font(.custom("OldStandard-Regular", size: 8.5)).foregroundStyle(.black)
                Rectangle().fill(.black).frame(height: 2)
                Text("EXTRA! EXTRA!").font(.custom("OldStandard-Bold", size: 12)).tracking(2).foregroundStyle(Color(hex: 0xa1121a))
                Text("\(first.isEmpty ? "LOCAL LIFTER" : first.uppercased()) \(isRep ? "SETS" : "SMASHES") \(ex.uppercased()) \(isRep ? "REP RECORD" : "RECORD")")
                    .font(.custom("OldStandard-Bold", size: 22)).foregroundStyle(.black).multilineTextAlignment(.center)
                Rectangle().fill(.black).frame(height: 1)
                Text(big).font(.custom("PlayfairDisplay-BlackItalic", size: 34)).foregroundStyle(.black)
                Rectangle().fill(.black).frame(height: 1)
                Text("Tap to close, " + (sub.isEmpty ? "sources confirm." : sub.prefix(1).uppercased() + sub.dropFirst() + ", sources confirm.")).font(.custom("OldStandard-Regular", size: 13).italic()).foregroundStyle(.black).multilineTextAlignment(.center)
            }
            .padding(18).frame(maxWidth: 310)
            .background(Color(hex: 0xf2eee3))
            .shadow(color: .black.opacity(0.5), radius: 18, y: 8)
            .rotationEffect(.degrees(-1.5))
        case "chalk":
            VStack(spacing: 8) {
                Text(isRep ? "Most reps ever!" : "New best!").font(.custom("Caveat-Bold", size: 26)).foregroundStyle(Color(hex: 0xfff3a6))
                Text(big).font(.custom("CabinSketch-Bold", size: 44)).foregroundStyle(.white)
                    .padding(.horizontal, 24).padding(.vertical, 10)
                    .overlay(Ellipse().stroke(Color(hex: 0xff8fa3), style: StrokeStyle(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-4)))
                Text(ex).font(.custom("CabinSketch-Bold", size: 20)).foregroundStyle(.white)
                Text(sub).font(.custom("Caveat-Bold", size: 20)).foregroundStyle(.white.opacity(0.8)).multilineTextAlignment(.center)
                Text("★ well done ★").font(.custom("Caveat-Bold", size: 20)).foregroundStyle(Color(hex: 0xfff3a6))
            }
            .padding(22).frame(maxWidth: 300)
            .background(Color(hex: 0x26332d))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(hex: 0x8a6a3e), lineWidth: 8))
        default:
            VStack(spacing: 10) {
                if let emoji { Text(emoji).font(.system(size: 50)) } else {
                    Image(systemName: "trophy.fill").font(.system(size: 56)).foregroundStyle(Theme.gold).shadow(color: Theme.gold.opacity(0.6), radius: 18)
                }
                Text(tag.uppercased()).font(.gwLabel(14)).tracking(2).foregroundStyle(Theme.skin.labelColor)
                FlipBoard(text: big)
                Text(ex).font(.gwTitle(24)).gwTitleCase().foregroundStyle(Theme.skin.ink).multilineTextAlignment(.center)
                Text(sub).font(.gw(15, .semibold)).foregroundStyle(Theme.skin.muted).multilineTextAlignment(.center)
                Text("Tap to close").font(.gw(13)).foregroundStyle(Theme.skin.muted).padding(.top, 2)
            }
            .padding(24).frame(maxWidth: 320)
            .card(tint: Theme.accent)
        }
    }
}

struct Starburst: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY), n = 14
        for i in 0..<(n * 2) {
            let a: CGFloat = CGFloat(i) / CGFloat(n * 2) * 2 * .pi
            let rad: CGFloat = i % 2 == 0 ? 1.0 : 0.72
            let hw: CGFloat = r.width / 2 * rad, hh: CGFloat = r.height / 2 * rad
            let pt = CGPoint(x: c.x + cos(a) * hw, y: c.y + sin(a) * hh)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

// MARK: Extra look: the bar slams, sparks fly, the screen shakes; PBs get fireworks

struct ExtraFX: View {
    let pb: Bool
    var done: () -> Void
    @State private var t0 = Date()

    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSince(t0)
            Canvas { ctx, size in
                let n = pb ? 140 : 40
                for i in 0..<n {
                    let seed = Double(i) * 12.9898
                    let ang = (sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1) * 2 * .pi
                    let sp = 180 + abs((sin(seed * 2) * 9999).truncatingRemainder(dividingBy: 1)) * (pb ? 420 : 260)
                    let burst = pb ? Double(i % 3) : 0
                    let ox = pb ? size.width * (0.25 + 0.25 * burst) : size.width / 2
                    let oy = pb ? size.height * (0.3 + 0.08 * burst) : size.height * 0.62
                    let tt = max(0, t - burst * 0.25)
                    let x = ox + cos(ang) * sp * tt, y = oy + sin(ang) * sp * tt + 300 * tt * tt
                    let a = max(0, 1 - tt / 1.4)
                    let hue = pb ? Double(i % 6) / 6 : 0.08
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 2, y: y - 2, width: 4, height: 4)), with: .color(Color(hue: hue, saturation: 0.9, brightness: 1).opacity(a)))
                }
                if t < 0.12 { ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white.opacity(0.25 * (1 - t / 0.12)))) }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            DispatchQueue.main.asyncAfter(deadline: .now() + (pb ? 2.2 : 1.4), execute: done)
        }
    }
}

extension Arena {
    /// Weeks in a row with training, counting this one if it has sets.
    static func streakWeeks(_ data: AppData) -> Int {
        var n = 0
        var w = Date().weekStart
        if !data.sessions.contains(where: { $0.day >= w && $0.setCount > 0 }) { w = w.adding(days: -7) }
        while data.sessions.contains(where: { $0.day >= w && $0.day < w.adding(days: 7) && $0.setCount > 0 }) { n += 1; w = w.adding(days: -7) }
        return n
    }
}

extension String {
    var capitalizedFirst: String { isEmpty ? self : prefix(1).uppercased() + dropFirst() }
}
