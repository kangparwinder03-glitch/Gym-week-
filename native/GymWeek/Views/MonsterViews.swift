import SwiftUI

// MARK: - Muscle Monsters, from the website: every set feeds that muscle's monster.

enum Monsters {
    static let groupColor: [String: UInt32] = ["chest": 0xe5484d, "shoulders": 0x7dbb3a, "back": 0x4f7fe0, "arms": 0xd055b0, "core": 0xe6c430, "legs": 0xef8f2f]
    // muscle: group, feature, four stage names, little line
    static let mon: [String: (String, String, [String], String)] = [
        "chest": ("chest", "horns", ["Pecling", "Brawnbuck", "Ironplate", "Chestodon"], "Loves presses and flys."),
        "upperChest": ("chest", "horns", ["Shelfy", "Ledgehorn", "Crestguard", "Summit Titan"], "Grows on incline work."),
        "frontDelt": ("shoulders", "horns", ["Bumpkin", "Cannonette", "Boulderhorn", "Atlas Prime"], "Fed by every press."),
        "sideDelt": ("shoulders", "wings", ["Capling", "Broadwing", "Yokebeast", "Colossus Cap"], "Lateral raises make it wider."),
        "rearDelt": ("shoulders", "wings", ["Shadowpip", "Backhook", "Rearguard", "Phantom Delt"], "Face pulls and reverse flys."),
        "traps": ("back", "spikes", ["Hunchie", "Slopeback", "Ridgeback", "Trapzilla"], "Shrugs and heavy pulls."),
        "rhomboids": ("back", "spikes", ["Diamini", "Bladekin", "Squeezer", "Rhombolith"], "Squeeze those rows."),
        "rotator": ("back", "halo", ["Twirl", "Pivot", "Gyrostone", "Orbit Warden"], "Light face pulls keep it happy."),
        "lats": ("back", "wings", ["Wingling", "Glider", "Skyspan", "Lat Dragon"], "Pulldowns and rows. Elbows to hips."),
        "lowerBack": ("back", "spikes", ["Pillarpup", "Spinekeep", "Columnar", "Erector Rex"], "Romanian deadlifts and back extensions."),
        "biceps": ("arms", "fists", ["Pump Imp", "Curlhorn", "Peakfist", "Peak Golem"], "Curls, curls, curls."),
        "triceps": ("arms", "horns", ["Horseshoe", "Trident", "Hammerhoof", "Tri-Titan"], "Pushdowns and overhead extensions."),
        "forearms": ("arms", "fists", ["Gripsy", "Clampjaw", "Vicegrip", "Forgehand"], "Hammer curls and heavy holds."),
        "abs": ("core", "plates", ["Cubelet", "Plately", "Sixgrid", "Core Kraken"], "Weighted crunches and leg raises."),
        "obliques": ("core", "plates", ["Twistle", "Coilback", "Serpentine", "Torque Serpent"], "Woodchops and side work."),
        "glutes": ("legs", "tail", ["Bounce", "Peachling", "Drivehaunch", "Glute Goliath"], "Hip thrusts and deep lunges."),
        "quads": ("legs", "horns", ["Thumper", "Stomper", "Quadhorn", "Quadzilla"], "Leg press and squats."),
        "adductors": ("legs", "tail", ["Pincer", "Clasp", "Scissorkin", "Inner Warden"], "Deep squats and the adductor machine."),
        "hams": ("legs", "tail", ["Snaplet", "Hookleg", "Sprintfang", "Hamstring Hydra"], "Curls and Romanian deadlifts."),
        "calves": ("legs", "tail", ["Hopper", "Springer", "Diamondhoof", "Calf Kaiju"], "Full-stretch calf raises.")
    ]
    static let order = ["chest", "upperChest", "frontDelt", "sideDelt", "rearDelt", "traps", "lats", "rhomboids", "lowerBack", "rotator",
                        "biceps", "triceps", "forearms", "abs", "obliques", "glutes", "quads", "hams", "adductors", "calves"]
    static let step: [Double] = [0, 10, 60, 160, 320]   // lifetime sets to hatch, then evolve

    enum Mood: String { case happy, hungry, sleepy, egg, close }

    struct Info: Identifiable {
        var id: String { m }
        let m: String
        let x: Double, stage: Int, mood: Mood, days: Int, week: Double, level: Int
        var name: String { stage > 0 ? (mon[m]?.2[stage - 1] ?? m) : "\(ExerciseLibrary.muscleName(m)) egg" }
        var color: Color { Color(hex: groupColor[mon[m]?.0 ?? "chest"] ?? 0xe5484d) }
        var moodText: String {
            switch mood {
            case .happy: return "Happy and well fed."
            case .hungry: return "Hungry. Not trained for \(days) days."
            case .sleepy: return days >= 999 ? "Fast asleep. Never trained yet." : "Fast asleep. \(days) days without training."
            case .close: return "The egg is wobbling. Nearly ready to hatch!"
            case .egg: return "Still an egg. \(Int((step[1] - x).rounded(.up))) sets to hatch."
            }
        }
    }

    static func stage(_ x: Double) -> Int { x >= step[4] ? 4 : x >= step[3] ? 3 : x >= step[2] ? 2 : x >= step[1] ? 1 : 0 }

    /// Sets for each muscle: a working set counts 1 for its main muscles and ½ for helpers.
    static func all(_ data: AppData) -> [Info] {
        var tot: [String: Double] = [:], wk: [String: Double] = [:], last: [String: Date] = [:]
        let ws = Date().weekStart
        for s in data.sessions {
            var day: [String: Double] = [:]
            for e in s.exercises where !e.sets.isEmpty {
                let info = ExerciseLibrary.shared.info(e.name)
                let n = Double(e.sets.count)
                for m in info.primary { day[m, default: 0] += n }
                for m in info.secondary { day[m, default: 0] += n * 0.5 }
            }
            for (m, v) in day {
                tot[m, default: 0] += v
                if s.day >= ws { wk[m, default: 0] += v }
                if v >= 1 { last[m] = max(last[m] ?? .distantPast, s.day) }
            }
        }
        let today = Date().dayStart
        return order.map { m in
            let x = tot[m] ?? 0
            let st = stage(x)
            let days = last[m].map { Calendar.gym.dateComponents([.day], from: $0, to: today).day ?? 0 } ?? 999
            let mood: Mood = st == 0 ? (step[1] - x <= 3 ? .close : .egg) : days <= 4 ? .happy : days <= 9 ? .hungry : .sleepy
            return Info(m: m, x: x, stage: st, mood: mood, days: days, week: wk[m] ?? 0, level: Int(x / 5) + 1)
        }
    }
}

/// The creature, drawn like the website's (egg, then four stages with wings, horns, tails…).
struct MonsterView: View {
    let m: String
    let stage: Int
    let mood: Monsters.Mood

    var body: some View {
        Canvas { ctx, size in
            let sc = min(size.width, size.height) / 120
            ctx.scaleBy(x: sc, y: sc)
            let c = Color(hex: Monsters.groupColor[Monsters.mon[m]?.0 ?? "chest"] ?? 0xe5484d)
            let dk = c.mix(.black, 0.45), lt = c.mix(.white, 0.5)
            let feat = Monsters.mon[m]?.1 ?? "horns"
            var h: UInt64 = 7
            for u in m.unicodeScalars { h = (h &* 31 &+ UInt64(u.value)) & 0xffffffff }
            let st = CGFloat(stage)
            ctx.fill(Path(ellipseIn: CGRect(x: 60 - (stage > 0 ? 16 + st * 5 : 20), y: 101, width: (stage > 0 ? 16 + st * 5 : 20) * 2, height: 10)), with: .color(.black.opacity(0.25)))
            let grad = GraphicsContext.Shading.radialGradient(Gradient(colors: [c.mix(.white, 0.35), c, c.mix(.black, 0.35)]), center: CGPoint(x: 50, y: 45), startRadius: 0, endRadius: 70)
            if stage == 0 {
                var egg = Path()
                egg.move(to: CGPoint(x: 60, y: 26))
                egg.addCurve(to: CGPoint(x: 86, y: 74), control1: CGPoint(x: 76, y: 26), control2: CGPoint(x: 86, y: 54))
                egg.addCurve(to: CGPoint(x: 60, y: 104), control1: CGPoint(x: 86, y: 92), control2: CGPoint(x: 74, y: 104))
                egg.addCurve(to: CGPoint(x: 34, y: 74), control1: CGPoint(x: 46, y: 104), control2: CGPoint(x: 34, y: 92))
                egg.addCurve(to: CGPoint(x: 60, y: 26), control1: CGPoint(x: 34, y: 54), control2: CGPoint(x: 44, y: 26))
                ctx.fill(egg, with: grad)
                ctx.stroke(egg, with: .color(c.mix(.black, 0.45)), lineWidth: 1.5)
                for i in 0..<4 {
                    let x = 44 + CGFloat((h >> UInt64(i * 3)) % 32), y = 50 + CGFloat((h >> UInt64(i * 4 + 2)) % 40), r = CGFloat(3 + (i % 3) * 2)
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(c.mix(.white, 0.55).opacity(0.7)))
                }
                if mood == .close {
                    var cr = Path(); cr.move(to: CGPoint(x: 48, y: 60)); cr.addLine(to: CGPoint(x: 54, y: 66)); cr.addLine(to: CGPoint(x: 50, y: 71)); cr.addLine(to: CGPoint(x: 57, y: 77))
                    ctx.stroke(cr, with: .color(.white.opacity(0.85)), lineWidth: 2)
                }
                return
            }
            let k: CGFloat = [0, 0.62, 0.76, 0.9, 1][stage]
            let rx = 30 * k, ry = 27 * k, cy = 104 - ry, cx: CGFloat = 60
            if stage >= 4 { ctx.fill(Path(ellipseIn: CGRect(x: cx - rx - 18, y: cy - rx - 18, width: (rx + 18) * 2, height: (rx + 18) * 2)), with: .color(c.opacity(0.18))) }
            // back features
            if feat == "wings" {
                let w = 18 + st * 7
                for side in [-1.0, 1.0] as [CGFloat] {
                    var p = Path()
                    p.move(to: CGPoint(x: cx + side * (rx - 4), y: cy - 4))
                    p.addQuadCurve(to: CGPoint(x: cx + side * (rx + w * 0.6), y: cy + 4), control: CGPoint(x: cx + side * (rx + w), y: cy - ry - w * 0.6))
                    p.addQuadCurve(to: CGPoint(x: cx + side * (rx - 6), y: cy + 8), control: CGPoint(x: cx + side * (rx + w * 0.3), y: cy - 2))
                    p.closeSubpath()
                    ctx.fill(p, with: .color(c.mix(.black, 0.2))); ctx.stroke(p, with: .color(dk), lineWidth: 1.2)
                }
            }
            if feat == "tail" {
                let L = 10 + st * 8
                var p = Path(); p.move(to: CGPoint(x: cx + rx - 6, y: cy + ry * 0.5))
                p.addQuadCurve(to: CGPoint(x: cx + rx + L * 0.7, y: cy - ry * 0.3), control: CGPoint(x: cx + rx + L, y: cy + ry * 0.6))
                ctx.stroke(p, with: .color(c.mix(.black, 0.15)), style: StrokeStyle(lineWidth: 3 + st * 1.5, lineCap: .round))
            }
            if feat == "halo" {
                ctx.stroke(Path(ellipseIn: CGRect(x: cx - (10 + st * 4), y: cy - ry - 4 - (3 + st), width: (10 + st * 4) * 2, height: (3 + st) * 2)), with: .color(Color(hex: 0xffd36b).opacity(0.9)), lineWidth: 1.5 + st * 0.5)
            }
            // feet and body
            for side in [-1.0, 1.0] as [CGFloat] {
                ctx.fill(Path(ellipseIn: CGRect(x: cx + side * rx * 0.45 - (6 + st * 1.5), y: 103 - (3 + st * 0.6), width: (6 + st * 1.5) * 2, height: (3 + st * 0.6) * 2)), with: .color(dk))
            }
            let body = Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
            ctx.fill(body, with: grad); ctx.stroke(body, with: .color(dk), lineWidth: 1.6)
            ctx.fill(Path(ellipseIn: CGRect(x: cx - rx * 0.6, y: cy + ry * 0.35 - ry * 0.45, width: rx * 1.2, height: ry * 0.9)), with: .color(lt.opacity(0.45)))
            // front features
            if feat == "plates" {
                for r in 0..<min(3, stage) { for q in 0..<2 {
                    ctx.fill(Path(roundedRect: CGRect(x: cx - 9 + CGFloat(q) * 10, y: cy - 2 + CGFloat(r) * 7 * k, width: 8, height: 6 * k), cornerRadius: 2), with: .color(lt.opacity(0.55)))
                } }
            }
            if feat == "spikes" {
                for i in 0..<(2 + stage) {
                    let a = Double.pi * (1.15 + 0.7 * Double(i) / Double(1 + stage))
                    let x = cx + CGFloat(cos(a)) * rx * 0.92, y = cy + CGFloat(sin(a)) * ry * 0.92
                    var p = Path(); p.move(to: CGPoint(x: x - 4, y: y + 2)); p.addLine(to: CGPoint(x: x, y: y - 6 - st * 2)); p.addLine(to: CGPoint(x: x + 4, y: y + 2)); p.closeSubpath()
                    ctx.fill(p, with: .color(dk))
                }
            }
            if feat == "horns" {
                let H = 5 + st * 4
                for side in [-1.0, 1.0] as [CGFloat] {
                    let bx = cx + side * rx * 0.45, by = cy - ry * 0.8
                    var p = Path(); p.move(to: CGPoint(x: bx, y: by))
                    p.addQuadCurve(to: CGPoint(x: bx + side * (-2 - st), y: by - H - 4), control: CGPoint(x: bx + side * -4, y: by - H))
                    p.addQuadCurve(to: CGPoint(x: bx + side * 6, y: by + 2), control: CGPoint(x: bx + side * (4 - st), y: by - H * 0.6))
                    p.closeSubpath()
                    ctx.fill(p, with: .color(Color(hex: 0xf1e6c8))); ctx.stroke(p, with: .color(dk), lineWidth: 1)
                }
            }
            if feat == "fists" {
                let F = 4 + st * 2.6
                for side in [-1.0, 1.0] as [CGFloat] {
                    let f = Path(ellipseIn: CGRect(x: cx + side * (rx + F * 0.4) - F, y: cy + ry * 0.15 - F, width: F * 2, height: F * 2))
                    ctx.fill(f, with: .color(c.mix(.white, 0.1))); ctx.stroke(f, with: .color(dk), lineWidth: 1.4)
                }
            }
            // face
            let ey = cy - ry * 0.18, ex = rx * 0.32, er = 2.6 + st * 0.7
            if mood == .sleepy {
                for side in [-1.0, 1.0] as [CGFloat] {
                    var p = Path(); p.move(to: CGPoint(x: cx + side * ex - er, y: ey)); p.addQuadCurve(to: CGPoint(x: cx + side * ex + er, y: ey), control: CGPoint(x: cx + side * ex, y: ey + er))
                    ctx.stroke(p, with: .color(Color(white: 0.1)), lineWidth: 1.6)
                }
                ctx.draw(Text("z").font(.system(size: 8 + st, weight: .bold)).foregroundColor(Color(hex: 0xbfc7ff)), at: CGPoint(x: cx + rx - 2, y: cy - ry))
                ctx.draw(Text("z").font(.system(size: 6 + st, weight: .bold)).foregroundColor(Color(hex: 0xbfc7ff)), at: CGPoint(x: cx + rx + 6, y: cy - ry - 8))
            } else {
                for side in [-1.0, 1.0] as [CGFloat] {
                    ctx.fill(Path(ellipseIn: CGRect(x: cx + side * ex - er - 1.4, y: ey - er - 1.4, width: (er + 1.4) * 2, height: (er + 1.4) * 2)), with: .color(.white))
                    ctx.fill(Path(ellipseIn: CGRect(x: cx + side * ex + 0.6 - er * 0.6, y: ey + 0.5 - er * 0.6, width: er * 1.2, height: er * 1.2)), with: .color(Color(white: 0.08)))
                }
                if stage >= 3 {
                    var b = Path()
                    b.move(to: CGPoint(x: cx - ex - er - 1, y: ey - er - 2)); b.addLine(to: CGPoint(x: cx - ex + er - 1, y: ey - er - 0.5))
                    b.move(to: CGPoint(x: cx + ex + er + 1, y: ey - er - 2)); b.addLine(to: CGPoint(x: cx + ex - er + 1, y: ey - er - 0.5))
                    ctx.stroke(b, with: .color(Color(white: 0.08)), lineWidth: 1.6)
                }
            }
            let my = cy + ry * 0.2
            if mood == .hungry {
                ctx.fill(Path(ellipseIn: CGRect(x: cx - (2.5 + st * 0.5), y: my + 1 - (2 + st * 0.5), width: (2.5 + st * 0.5) * 2, height: (2 + st * 0.5) * 2)), with: .color(Color(hex: 0x3a1414)))
            } else if mood == .sleepy {
                var p = Path(); p.move(to: CGPoint(x: cx - 3, y: my)); p.addLine(to: CGPoint(x: cx + 3, y: my))
                ctx.stroke(p, with: .color(Color(white: 0.08)), lineWidth: 1.4)
            } else {
                var p = Path(); p.move(to: CGPoint(x: cx - 4 - st, y: my)); p.addQuadCurve(to: CGPoint(x: cx + 4 + st, y: my), control: CGPoint(x: cx, y: my + 6 + st * 2))
                if stage >= 4 { ctx.fill(p, with: .color(Color(hex: 0x3a1414))) }
                ctx.stroke(p, with: .color(Color(white: 0.08)), lineWidth: 1.6)
            }
            if stage >= 4 {
                var cr = Path()
                cr.move(to: CGPoint(x: cx - 9, y: cy - ry - 2))
                for (dx, dy) in [(3.0, -8.0), (3, 5), (3, -7), (3, 7), (3, -5), (3, 8)] as [(CGFloat, CGFloat)] { cr.addLine(to: CGPoint(x: cr.currentPoint!.x + dx, y: cr.currentPoint!.y + dy)) }
                cr.closeSubpath()
                ctx.fill(cr, with: .color(Color(hex: 0xffd36b))); ctx.stroke(cr, with: .color(Color(hex: 0xa87b10)), lineWidth: 1)
            }
        }
        .accessibilityHidden(true)
    }
}

struct MonstersCard: View {
    @EnvironmentObject var store: Store
    @State private var picked: Monsters.Info?

    var body: some View {
        let s = Theme.skin
        let all = Monsters.all(store.data)
        let hatched = all.filter { $0.stage > 0 }.count
        let legends = all.filter { $0.stage == 4 }.count
        let hungry = all.filter { $0.mood == .hungry || $0.mood == .sleepy }.count
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Muscle Monsters").font(.gwDisplay(26)).gwDayCase().modifier(Lean()).foregroundStyle(s.ink)
                Spacer()
                Text("\(hatched)/20 HATCHED").font(.gwLabel(12)).tracking(1).foregroundStyle(s.muted)
            }
            HStack {
                (Text("\(legends)").bold() + Text(" legendary · ") + Text("\(hungry)").bold() + Text(" hungry or asleep")).font(.gw(14)).foregroundStyle(s.ink)
                Spacer()
                Text("Tap one").font(.gw(13)).foregroundStyle(s.muted)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(all) { i in
                    Button { picked = i } label: { cell(i) }.buttonStyle(.plain)
                }
            }
            Text("Every set feeds that muscle's monster. Train a muscle to hatch it, then evolve it to legendary. Skip it and it gets hungry, then falls asleep. The bar under each one is this week's food: 10 sets fills it.")
                .font(.gw(13)).foregroundStyle(s.muted)
        }
        .card()
        .sheet(item: $picked) { i in MonsterSheet(info: i).presentationDetents([.medium, .large]) }
    }

    private func cell(_ i: Monsters.Info) -> some View {
        let s = Theme.skin
        return VStack(spacing: 2) {
            HStack {
                Text(i.stage > 0 ? "L\(i.level)" : "").font(.gw(9.5, .bold)).foregroundStyle(s.muted)
                Spacer()
                Text(["happy": "😊", "hungry": "🍖", "sleepy": "💤", "egg": "", "close": "✨"][i.mood.rawValue] ?? "").font(.system(size: 9))
            }
            MonsterView(m: i.m, stage: i.stage, mood: i.mood).frame(width: 56, height: 56)
            Text(i.name.uppercased()).font(.gw(9.5, .bold)).foregroundStyle(s.ink).lineLimit(1).minimumScaleFactor(0.6)
            Text(ExerciseLibrary.muscleName(i.m)).font(.gw(9)).foregroundStyle(s.muted).lineLimit(1).minimumScaleFactor(0.7)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.fg.opacity(0.08))
                    Capsule().fill(i.color).frame(width: g.size.width * min(1, i.week / 10))
                }
            }
            .frame(height: 3)
        }
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 10).fill(LinearGradient(colors: [i.color.opacity(0.14), Theme.fg.opacity(0.02)], startPoint: .top, endPoint: .bottom)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.fg.opacity(0.07)))
        .opacity(i.mood == .sleepy ? 0.7 : 1)
        .accessibilityLabel("\(i.name), \(ExerciseLibrary.muscleName(i.m)). \(i.moodText)")
    }
}

struct MonsterSheet: View {
    @EnvironmentObject var store: Store
    let info: Monsters.Info

    var body: some View {
        let s = Theme.skin
        let mine = Set(store.data.plan.flatMap { $0.exercises.map(\.name) })
        let ex = ExerciseLibrary.shared.all.filter { $0.primary.contains(info.m) }.sorted { mine.contains($0.name) && !mine.contains($1.name) }.prefix(4)
        let next: Double? = info.stage < 4 ? Monsters.step[info.stage + 1] : nil
        ScrollView {
            VStack(spacing: 12) {
                MonsterView(m: info.m, stage: info.stage, mood: info.mood).frame(width: 150, height: 150)
                Text(info.name).font(.gwDisplay(30)).gwDayCase().modifier(Lean())
                Text("\(ExerciseLibrary.muscleName(info.m))\(info.stage > 0 ? " · level \(info.level)" : "")").font(.gw(15, .semibold)).foregroundStyle(info.color)
                Text(info.moodText).font(.gw(15)).foregroundStyle(s.muted)
                if let n = next {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(info.stage == 0 ? "To hatch" : "To evolve").font(.gwLabel(12)).foregroundStyle(s.muted)
                            Spacer()
                            Text("\(Units.format(info.x)) / \(Int(n)) sets").font(.gw(13, .semibold))
                        }
                        ProgressView(value: min(1, info.x / n)).tint(info.color)
                    }
                    .padding(12).background(RoundedRectangle(cornerRadius: 12).fill(Theme.fg.opacity(0.04)))
                } else {
                    Text("Legendary. Keep it fed.").font(.gw(15, .bold)).foregroundStyle(Theme.gold)
                }
                Text(Monsters.mon[info.m]?.3 ?? "").font(.gw(15)).foregroundStyle(s.ink)
                VStack(alignment: .leading, spacing: 6) {
                    GWLabel("Feed it with")
                    ForEach(Array(ex)) { e in
                        HStack {
                            Text(e.name).font(.gw(15, .semibold))
                            Spacer()
                            if mine.contains(e.name) { Text("In your plan").font(.gw(12)).foregroundStyle(Theme.good) }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
            }
            .padding(20)
        }
        .gwScreen()
    }
}
