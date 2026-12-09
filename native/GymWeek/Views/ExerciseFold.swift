import SwiftUI
import UIKit

// MARK: - The website's folding exercise card
//
// Closed: icon, name, How to / Edit / Swap, set dots, last time and OPEN.
// Open (one at a time, the one you're on opens by itself): last time, today's target with
// your ladder, the ghost to beat, warm-up, sets and 1RM, plates on the bar, PB, steppers,
// ADD SET, rest and strength graph. All inside the card, like the website.

struct ExerciseCard: View {
    @EnvironmentObject var store: Store
    let index: Int
    let planned: PlannedExercise
    let date: Date
    var dayColor: Color = Theme.accent
    var isOpen = false
    var toggle: () -> Void = {}
    var howTo: () -> Void = {}
    var edit: () -> Void = {}
    var swap: () -> Void = {}

    var body: some View {
        let s = Theme.skin
        let info = ExerciseLibrary.shared.info(planned.name)
        let done = store.sets(for: planned.name, on: date)
        let c = dayColor
        let shape = RoundedRectangle(cornerRadius: min(s.cardRadius, 26), style: .continuous)

        VStack(alignment: .leading, spacing: 12) {
            // head
            HStack(alignment: .top, spacing: 12) {
                ExerciseIcon(group: info.group, equipment: info.equipment, size: 46, tint: c)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(s.exTitleUpper ? planned.name.uppercased() : planned.name)
                            .font(.gwTitle(19.5)).tracking(s.exTitleUpper ? 0.7 : 0)
                            .foregroundStyle(s.ink)
                            .lineLimit(2).minimumScaleFactor(0.8)
                        RoundBadge(done: done.count, target: planned.sets)
                    }
                    if let ss = store.supersetInfo(planned.name, day: store.planDay(date.weekdayIndex)) {
                        Text("\(ss.letter)\(ss.n) · SUPERSET WITH \(ss.partner.uppercased())").font(.gwLabel(10.5)).tracking(0.8)
                            .foregroundStyle(s.onAccent).lineLimit(1).minimumScaleFactor(0.7)
                            .padding(.horizontal, 7).padding(.vertical, 3)
                            .background(Capsule().fill(s.accent))
                    }
                }
                .padding(.top, isOpen ? 12 : 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture(perform: toggle)
                VStack(alignment: .trailing, spacing: 6) {
                    Button(action: howTo) { HowToPill() }
                    if isOpen {
                        LinkButton(text: "Edit", action: edit)
                        LinkButton(text: "⇄ Swap", action: swap)
                    }
                }
                .buttonStyle(.plain)
            }

            if isOpen {
                ExercisePanel(planned: planned, date: date, dayColor: c)
            } else {
                // summary row
                HStack(spacing: 10) {
                    HStack(spacing: 5) {
                        ForEach(0..<max(planned.sets, done.count), id: \.self) { k in
                            Circle().fill(k < done.count ? c : Theme.fg.opacity(0.14)).frame(width: 9, height: 9)
                        }
                    }
                    Text(summary(done: done)).font(.gw(14)).foregroundStyle(s.muted).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    Text(done.count >= planned.sets ? "DONE ✓" : "OPEN ›").font(.gwButton(14)).tracking(0.8)
                        .foregroundStyle(done.count >= planned.sets ? Theme.good : (s.isLight ? s.ink : c))
                }
                .padding(.leading, 58)
                .contentShape(Rectangle())
                .onTapGesture(perform: toggle)
            }
        }
        .padding(.top, 18).padding(.horizontal, 18).padding(.bottom, isOpen ? 14 : 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .bottomTrailing) {
            Text(String(format: "%02d", index))
                .font(.custom(s.number.name, size: 86 * s.number.scale))
                .foregroundStyle(Theme.fg.opacity(s.isLight ? 0.05 : 0.045))
                .modifier(Lean())
                .offset(x: 4, y: 20)
                .allowsHitTesting(false).accessibilityHidden(true)
        }
        .background {
            ZStack {
                if let h = s.hardShadow { shape.fill(h).offset(x: 5, y: 5) }
                shape.fill(LinearGradient(stops: [.init(color: s.card, location: 0), .init(color: s.card.mix(s.card2, 0.5), location: 0.6), .init(color: s.card2, location: 1)], startPoint: .top, endPoint: .bottom))
                if !s.isLight { RadialGradient(colors: [Color.white.opacity(0.05), .clear], center: .topLeading, startRadius: 0, endRadius: 280).clipShape(shape) }
            }
        }
        .clipShape(shape.inset(by: s.hardShadow != nil ? -8 : 0))
        .overlay(alignment: .leading) {
            // the day-coloured strip down the left edge
            if !s.cardTopBar {
                Rectangle().fill(c).frame(width: 4).padding(.vertical, 18).opacity(s.cardDayRing || isOpen ? 1 : 0.85)
            }
        }
        .overlay(alignment: .top) { if s.cardTopBar { Rectangle().fill(c).frame(height: 3) } }
        .overlay(shape.stroke(isOpen && s.cardDayRing ? c.opacity(0.45) : s.cardBorder, style: StrokeStyle(lineWidth: s.cardBorderWidth, dash: s.dashed ? [7, 4] : [])))
        .overlay(alignment: .top) {
            if !s.isLight && s.hardShadow == nil { shape.stroke(LinearGradient(colors: [.white.opacity(0.07), .clear], startPoint: .top, endPoint: .center), lineWidth: 1) }
        }
        .shadow(color: .black.opacity(s.isLight ? 0.08 : 0.8), radius: s.isLight ? 6 : 12, y: s.isLight ? 3 : 8)
        .animation(.spring(duration: 0.35), value: isOpen)
        .accessibilityElement(children: .contain)
    }

    private func summary(done: [LoggedSet]) -> String {
        if let l = done.last { return "Today \(store.show(l.kg)) \(store.unit) × \(l.reps)" }
        if let last = Coach.lastLog(planned.name, before: date, sessions: store.data.sessions), let top = last.1.sets.max(by: { ($0.kg, $0.reps) < ($1.kg, $1.reps) }) {
            return "Last time \(store.show(top.kg)) \(store.unit) × \(top.reps)"
        }
        return "\(planned.sets) sets · \(planned.repLo)–\(planned.repHi) reps"
    }
}

extension Color {
    /// A mix of two colours.
    func mix(_ other: Color, _ t: Double) -> Color {
        let a = UIColor(self), b = UIColor(other)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0, r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1); b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let f = CGFloat(t)
        return Color(.sRGB, red: Double(r1 + (r2 - r1) * f), green: Double(g1 + (g2 - g1) * f), blue: Double(b1 + (b2 - b1) * f), opacity: Double(a1 + (a2 - a1) * f))
    }
}

struct HowToPill: View {
    var body: some View {
        let s = Theme.skin
        HStack(spacing: 7) {
            ZStack {
                Circle().fill(Color(hex: 0xe8262b))
                Image(systemName: "play.fill").font(.system(size: 8, weight: .bold)).foregroundStyle(.white).offset(x: 0.5)
            }
            .frame(width: 20, height: 20)
            Text("How to").font(.gw(13.5, .semibold)).foregroundStyle(s.ink)
        }
        .padding(.leading, 5).padding(.trailing, 11).padding(.vertical, 4)
        .background(Capsule().fill(s.isLight ? s.inset : Color(hex: 0x1c1c21)))
        .overlay(Capsule().stroke(Theme.fg.opacity(0.08)))
    }
}

struct LinkButton: View {
    let text: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text.uppercased()).font(.gw(12.5, .semibold)).tracking(0.8).foregroundStyle(Theme.muted)
                .padding(.vertical, 4)
                .overlay(alignment: .bottom) { Rectangle().fill(Theme.fg.opacity(0.16)).frame(height: 1) }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - The open card's logging panel

struct ExercisePanel: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var timer: RestTimer
    let planned: PlannedExercise
    let date: Date
    var dayColor: Color

    @State private var weight: Double = 20      // in the display unit
    @State private var reps: Int = 10
    @State private var primed = false
    @State private var showPlates = true
    @State private var showGraph = false
    @State private var warmUp = false
    @State private var warmDone: Set<Int> = []
    @State private var showMax = false

    private var info: LibraryExercise { ExerciseLibrary.shared.info(planned.name) }
    private var sets: [LoggedSet] { store.sets(for: planned.name, on: date) }
    private var warms: [LoggedSet] { store.warmSets(planned.name, on: date) }
    private var target: Coach.Target? {
        Coach.nextTarget(planned.name, plannedSets: planned.sets, repLo: planned.repLo, repHi: planned.repHi, on: date, sessions: store.data.sessions, unit: store.unit)
    }
    /// Your gym's real weight step for this machine, in the display unit.
    private var step: Double {
        let kg = GearKit.step(planned.name, data: store.data)
        if store.unit == "lb" { return kg >= 4 ? 10 : 5 }
        return kg > 0 ? kg : 2.5
    }
    private var restSeconds: Int { info.rest > 0 ? info.rest : store.data.profile.restSeconds }

    var body: some View {
        let s = Theme.skin
        VStack(alignment: .leading, spacing: 12) {
            // Last time + today's target, in one well like the website
            VStack(alignment: .leading, spacing: 12) {
                if let last = Coach.lastLog(planned.name, before: date, sessions: store.data.sessions) {
                    (Text("Last time ").font(.gw(15, .bold)) +
                     Text("(\(last.0.day.formatted(.dateTime.weekday(.abbreviated).day().month()))): ").font(.gw(15)) +
                     Text(last.1.sets.map { "\(store.show($0.kg)) \(store.unit) × \($0.reps)" }.joined(separator: ", ")).font(.gw(15)))
                        .foregroundStyle(s.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                targetBox
            }
            .padding(.horizontal, 13).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: min(14, s.wellRadius), style: .continuous).fill(s.inset))

            if let g = ghost {
                HStack(spacing: 8) {
                    Text("👻").font(.system(size: 17))
                    (Text("\(g.0.day.formatted(.dateTime.month(.abbreviated).day())): ").foregroundStyle(s.muted)
                     + Text(g.1.sets.map { "\(store.show($0.kg))×\($0.reps)" }.joined(separator: " · ")).font(.gw(14, .bold)).foregroundStyle(s.ink))
                        .font(.gw(14)).lineLimit(1).minimumScaleFactor(0.75)
                    Spacer(minLength: 4)
                    Text(beatGhost(g.1) ? "BEATEN ✓" : "TO BEAT").font(.gwButton(12)).tracking(0.8)
                        .foregroundStyle(beatGhost(g.1) ? Theme.good : s.muted)
                        .padding(.horizontal, 9).padding(.vertical, 3)
                        .background(Capsule().fill(Theme.fg.opacity(0.06)))
                }
                .padding(.horizontal, 12).padding(.vertical, 9)
                .overlay(RoundedRectangle(cornerRadius: min(12, s.wellRadius), style: .continuous).stroke(s.muted.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
            }

            PlateauBox(exercise: planned, step: Units.toKg(step, unit: store.unit))
            if let n = RepRec.nudge(planned.name, lo: planned.repLo, hi: planned.repHi, sessions: store.data.sessions.filter { $0.day < date.dayStart }) {
                Label(n, systemImage: "arrow.up.arrow.down").font(.gw(13)).foregroundStyle(s.ink)
                    .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10).fill(s.accent.opacity(0.08)))
            }

            if sets.isEmpty, let t = target, t.kg >= (store.unit == "kg" ? 20 : 45) { warmUpCard(t) }

            // sets · rep range · 1RM · plates
            HStack(spacing: 8) {
                (Text("\(sets.count) of \(planned.sets)").font(.gw(15.5, .bold)) + Text(" sets · \(planned.repLo)–\(planned.repHi) reps").font(.gw(15.5)).foregroundColor(s.muted))
                    .lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                if let b = MaxCalc.best(planned.name, store.data) {
                    Button { showMax = true } label: {
                        Text("1RM ≈ \(store.show(b.v)) \(store.unit)").font(.gwButton(12)).tracking(0.6).foregroundStyle(Theme.gold)
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .overlay(Capsule().stroke(Theme.gold.opacity(0.8)))
                            .lineLimit(1)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Estimated max \(store.show(b.v)) \(store.unit). Open max calculator")
                }
                Button { withAnimation { showPlates.toggle() } } label: {
                    Text("PLATES").font(.gwButton(12)).tracking(0.8).foregroundStyle(s.muted)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .overlay(Capsule().stroke(Theme.fg.opacity(0.14)))
                }
                .buttonStyle(.plain)
            }
            if showPlates && info.equipment != "bodyweight" && weight > 0 { BarbellView(weight: weight, unit: store.unit, hasBar: ["barbell", "smith"].contains(info.equipment)) }

            if let b = Coach.bests(planned.name, sessions: store.data.sessions) {
                (Text("PB ").foregroundStyle(s.muted) + Text("\(store.show(b.kg)) \(store.unit)").font(.gw(15, .bold)).foregroundStyle(s.ink)).font(.gw(15))
            }

            if !warms.isEmpty { warmRows }
            if !sets.isEmpty { setRows }
            if !sets.isEmpty && !UserDefaults.standard.bool(forKey: "setTypeHint") {
                Text("Tip: press and hold a set to mark it warm-up, drop set or to failure.").font(.gw(12)).foregroundStyle(s.muted)
            }

            HStack(spacing: 10) {
                stepper(value: Units.format(weight), label: store.unit, minus: { weight = stepped(-1) }, plus: { weight = stepped(1) })
                stepper(value: "\(reps)", label: "reps", minus: { reps = max(1, reps - 1) }, plus: { reps += 1 })
            }
            Button(action: log) { Text("Add set") }.buttonStyle(BigButtonStyle(height: 50))
            if let last = sets.last {
                Button { weight = Units.display(last.kg, unit: store.unit); reps = last.reps; log() } label: {
                    Label("Same again: \(store.show(last.kg)) × \(last.reps)", systemImage: "arrow.counterclockwise").font(.gw(14, .semibold)).foregroundStyle(s.ink)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(RoundedRectangle(cornerRadius: min(14, s.wellRadius), style: .continuous).fill(s.inset))
                }
                .buttonStyle(.plain)
            }
            HStack {
                LinkButton(text: "Start \(restText) rest") {
                    if date.dayStart == Date().dayStart { timer.start(seconds: restSeconds, next: "\(planned.name), set \(sets.count + 1)") }
                }
                Spacer()
                LinkButton(text: showGraph ? "Hide strength graph" : "Show strength graph") { withAnimation { showGraph.toggle() } }
            }
            if showGraph { ExerciseHistory(name: planned.name) }
        }
        .onAppear(perform: prime)
        .sheet(isPresented: $showMax) { MaxCalculator(exercise: planned.name) }
    }

    private var restText: String { "\(restSeconds / 60):\(String(format: "%02d", restSeconds % 60)) min" }

    // The same weekday's session before this one: your "ghost" for this lift
    private var ghost: (Session, ExerciseLog)? {
        store.data.sessions
            .filter { $0.day < date.dayStart && $0.day.weekdayIndex == date.weekdayIndex }
            .sorted { $0.day > $1.day }
            .lazy.compactMap { s in s.exercises.first { $0.name == planned.name && !$0.sets.isEmpty }.map { (s, $0) } }
            .first
    }
    private func beatGhost(_ g: ExerciseLog) -> Bool {
        !sets.isEmpty && Coach.bestE1(sets) > Coach.bestE1(g.sets) * 1.005
    }

    private var targetBox: some View {
        let s = Theme.skin
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: "scope").font(.system(size: 14, weight: .semibold)).foregroundStyle(s.labelColor)
                Text(target == nil ? "FIRST TIME" : "TODAY'S TARGET").font(.gwButton(13)).tracking(1.3).foregroundStyle(s.muted)
                Spacer()
                if let t = target { Text("\(store.show(t.kg)) \(store.unit)").font(.gwTitle(23)).foregroundStyle(s.ink) }
            }
            if let t = target {
                HStack(spacing: 7) {
                    ForEach(0..<planned.sets, id: \.self) { k in
                        let doneSet = k < sets.count ? sets[k] : nil
                        let hit = doneSet.map { $0.reps >= t.reps } ?? false
                        Text(doneSet.map { "\($0.reps)" } ?? "\(t.reps)")
                            .font(.gwButton(18))
                            .foregroundStyle(doneSet == nil ? s.ink : (hit ? Theme.good : s.muted))
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.fg.opacity(0.05)))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(k == sets.count ? s.labelColor : (doneSet != nil && hit ? Theme.good.opacity(0.7) : Theme.fg.opacity(0.1)), lineWidth: k == sets.count ? 2 : 1))
                            .shadow(color: k == sets.count ? s.labelColor.opacity(0.6) : .clear, radius: 6)
                    }
                }
                ladder(t)
                Text(t.why).font(.gw(14)).foregroundStyle(s.muted).fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Pick a weight you can lift \(planned.repLo)–\(planned.repHi) times with 1–2 reps left in the tank. From next time, Gym Week sets your target for you.")
                    .font(.gw(14)).foregroundStyle(s.muted)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: min(14, s.wellRadius), style: .continuous).fill(s.labelColor.opacity(0.07)))
        .overlay(RoundedRectangle(cornerRadius: min(14, s.wellRadius), style: .continuous).stroke(s.labelColor.opacity(0.3)))
    }

    /// Your ladder: last time's reps (done), today's, the rungs left, then the next weight.
    @ViewBuilder private func ladder(_ t: Coach.Target) -> some View {
        let s = Theme.skin
        let lo = planned.repLo, hi = planned.repHi
        let cur = min(max(t.reps, lo), hi)
        let steps = max(0, hi - cur)
        let nextKg = t.kg + Units.toKg(step, unit: store.unit)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("YOUR LADDER").font(.gwLabel(11)).tracking(1.2).foregroundStyle(s.muted)
                Spacer()
                Text(steps == 0 ? "TOP OF THE RANGE" : "\(steps) STEP\(steps == 1 ? "" : "S") TO A WEIGHT JUMP").font(.gwLabel(11)).tracking(1.1).foregroundStyle(s.ink)
            }
            HStack(spacing: 3) {
                if cur > lo { rung("\(cur - 1)", .done) ; chevron }
                rung("\(cur)", .now)
                ForEach(Array((cur + 1)..<max(cur + 1, hi + 1)), id: \.self) { r in chevron; rung("\(r)", .future) }
                chevron
                rung(store.show(nextKg), .weight)
            }
        }
    }
    private enum Rung { case done, now, future, weight }
    private var chevron: some View { Text("›").font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.muted.opacity(0.6)) }
    private func rung(_ t: String, _ k: Rung) -> some View {
        let s = Theme.skin
        let color: Color = k == .done ? Theme.good : k == .now ? s.labelColor : k == .weight ? Theme.gold : Theme.fg.opacity(0.25)
        return Text(t).font(.gwButton(14)).foregroundStyle(k == .weight ? Color.black : k == .future ? s.muted : (k == .done ? Theme.good : s.ink))
            .padding(.horizontal, 6).frame(minWidth: 30, minHeight: 26)
            .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(k == .weight ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xffe08a), Color(hex: 0xe0a92e)], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(color.opacity(k == .future ? 0 : 0.12))))
            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(color, style: StrokeStyle(lineWidth: 1, dash: k == .future ? [3, 2] : [])))
    }

    private func warmUpCard(_ t: Coach.Target) -> some View {
        let s = Theme.skin
        let inc = Units.toKg(step, unit: store.unit)
        let w1 = max(inc, (t.kg * 0.4 / inc).rounded() * inc), w2 = max(inc, (t.kg * 0.7 / inc).rounded() * inc)
        let warm = [(w1, 10), (w2, 5)]
        let gold = Color(hex: 0xffd43b)
        return VStack(alignment: .leading, spacing: 10) {
            Button { withAnimation { warmUp.toggle() } } label: {
                HStack(spacing: 14) {
                    ZStack { Circle().fill(gold); Image(systemName: warmUp ? "checkmark" : "play.fill").font(.system(size: 17, weight: .bold)).foregroundStyle(.black) }
                        .frame(width: 44, height: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(warmUp ? "WARM-UP" : "START").font(.gwTitle(19)).foregroundStyle(s.ink)
                        Text("Warm-up first: \(store.show(w1)) \(store.unit) × 10, then \(store.show(w2)) \(store.unit) × 5").font(.gw(13.5)).foregroundStyle(s.muted)
                    }
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(.plain)
            if warmUp {
                HStack(spacing: 8) {
                    ForEach(Array(warm.enumerated()), id: \.offset) { i, w in
                        Button { if warmDone.contains(i) { warmDone.remove(i) } else { warmDone.insert(i); UIImpactFeedbackGenerator(style: .light).impactOccurred() } } label: {
                            HStack(spacing: 6) {
                                Image(systemName: warmDone.contains(i) ? "checkmark.circle.fill" : "circle").foregroundStyle(warmDone.contains(i) ? Theme.good : s.muted)
                                Text("\(store.show(w.0)) × \(w.1)").font(.gw(14, .semibold)).foregroundStyle(s.ink)
                            }
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.fg.opacity(0.05)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: min(16, s.wellRadius + 2), style: .continuous).fill(LinearGradient(colors: [gold.opacity(0.16), gold.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing)))
        .overlay(RoundedRectangle(cornerRadius: min(16, s.wellRadius + 2), style: .continuous).stroke(gold.opacity(0.55), lineWidth: 1.2))
        .shadow(color: gold.opacity(0.15), radius: 10)
    }

    private var setRows: some View {
        let s = Theme.skin
        return VStack(spacing: 6) {
            ForEach(Array(sets.enumerated()), id: \.element.id) { i, st in
                HStack(spacing: 10) {
                    if s.id == "chalk" {
                        Text(LookKit.tally(i + 1)).font(.custom("CabinSketch-Bold", size: 14)).foregroundStyle(s.ink).frame(minWidth: 22, minHeight: 22)
                    } else {
                        Text("\(i + 1)").font(.gwButton(13)).foregroundStyle(s.onPill).frame(width: 22, height: 22)
                            .background(Circle().fill(s.pill))
                    }
                    Text("\(store.show(st.kg)) \(store.unit) × \(st.reps)").font(.gw(15, .semibold)).foregroundStyle(s.ink)
                    if let k = st.k, k == "d" || k == "f" {
                        Text(k == "d" ? "DROP" : "FAIL").font(.gwLabel(10)).tracking(0.8).foregroundStyle(.white)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Capsule().fill(k == "d" ? Color(hex: 0x4dabf7) : Color(hex: 0xe5484d)))
                    }
                    if st.fromWatch { Image(systemName: "applewatch").font(.system(size: 12)).foregroundStyle(s.muted) }
                    Spacer()
                    Button(role: .destructive) { store.deleteSetUndoable(planned.name, setID: st.id, index: i, on: date) } label: {
                        Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(s.muted).frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Delete set \(i + 1)")
                }
                .padding(.leading, 8).padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.fg.opacity(0.04)))
                .contentShape(RoundedRectangle(cornerRadius: 10))
                .contextMenu {
                    Text("Set \(i + 1) · \(store.show(st.kg)) \(store.unit) × \(st.reps)")
                    Button("💪 Working set" + (st.k == nil || st.k == "n" ? " ✓" : "")) { kind(st, nil) }
                    Button("🔥 Warm-up (doesn't count towards PBs or volume)") { kind(st, "w") }
                    Button("📉 Drop set" + (st.k == "d" ? " ✓" : "")) { kind(st, "d") }
                    Button("🛑 To failure" + (st.k == "f" ? " ✓" : "")) { kind(st, "f") }
                    Divider()
                    Button(role: .destructive) { store.deleteSetUndoable(planned.name, setID: st.id, index: i, on: date) } label: { Label("Delete set", systemImage: "trash") }
                    Button(role: .destructive) { store.resetExercise(planned.name, on: date) } label: { Label("Reset this exercise for the day", systemImage: "arrow.counterclockwise") }
                }
            }
        }
    }

    private func kind(_ st: LoggedSet, _ k: String?) {
        UserDefaults.standard.set(true, forKey: "setTypeHint")
        store.setKind(planned.name, setID: st.id, kind: k, on: date)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private var warmRows: some View {
        let s = Theme.skin
        return VStack(spacing: 6) {
            ForEach(warms) { st in
                HStack(spacing: 10) {
                    Text("W").font(.gwButton(12)).foregroundStyle(.black).frame(width: 22, height: 22).background(Circle().fill(Color(hex: 0xffd43b)))
                    Text("\(store.show(st.kg)) \(store.unit) × \(st.reps)").font(.gw(14.5, .semibold)).foregroundStyle(s.muted)
                    Text("WARM-UP").font(.gwLabel(10)).tracking(0.8).foregroundStyle(s.muted)
                    Spacer()
                }
                .padding(.leading, 8).padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.fg.opacity(0.1), style: StrokeStyle(lineWidth: 1, dash: [3, 3])))
                .contentShape(RoundedRectangle(cornerRadius: 10))
                .contextMenu {
                    Button { store.unwarm(planned.name, setID: st.id, delete: false, on: date) } label: { Label("Move back to working sets", systemImage: "arrow.uturn.left") }
                    Button(role: .destructive) { store.unwarm(planned.name, setID: st.id, delete: true, on: date) } label: { Label("Delete warm-up", systemImage: "trash") }
                }
            }
        }
    }

    private func prime() {
        guard !primed else { return }
        primed = true
        if let last = sets.last {
            weight = Units.display(last.kg, unit: store.unit); reps = last.reps
        } else if let t = target {
            weight = Units.display(t.kg, unit: store.unit); reps = t.reps
        } else {
            weight = info.equipment == "bodyweight" ? 0 : (store.unit == "lb" ? 45 : 20); reps = planned.repLo
        }
        weight = (weight * 10).rounded() / 10
    }

    private func log() {
        let kg = Units.toKg(weight, unit: store.unit)
        let pb = store.logSet(exercise: planned.name, kg: kg, reps: reps, on: date)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let n = sets.count
        if LookKit.id == "extra" { store.extraFX = pb != nil }
        if LookKit.id == "fight" && n == planned.sets {
            let card = store.scorecard(planned.name, on: date)
            DispatchQueue.main.asyncAfter(deadline: .now() + (pb != nil ? 4 : 0.35)) { store.fightCard = card }
        }
        // supersets: go straight to the partner, rest after the pair
        if let ss = store.supersetInfo(planned.name, day: store.planDay(date.weekdayIndex)),
           let partner = store.dayRows(date).first(where: { $0.name == ss.partner }) {
            let np = store.sets(for: partner.name, on: date).count
            if np < partner.sets && (np < n || n >= planned.sets) {
                timer.stop()
                store.toast = "Superset · straight to \(partner.name)"
                store.jump = partner.name
                return
            }
        }
        let next = n >= planned.sets ? "Next exercise" : "\(planned.name), set \(n + 1)"
        if date.dayStart == Date().dayStart { timer.start(seconds: restSeconds, next: next) }
    }

    /// Moves along the machine's real stack numbers when we know them, else by the plate step.
    private func stepped(_ dir: Int) -> Double {
        if let L = GearKit.ladder(planned.name, data: store.data), !L.isEmpty {
            if dir > 0 { return L.first { $0 > weight + 0.01 } ?? L.last! }
            return L.last { $0 < weight - 0.01 } ?? 0
        }
        return max(0, ((weight + Double(dir) * step) * 100).rounded() / 100)
    }

    /// The website's three-part stepper: − | value | +
    private func stepper(value: String, label: String, minus: @escaping () -> Void, plus: @escaping () -> Void) -> some View {
        let s = Theme.skin
        let r = min(14, s.wellRadius)
        return HStack(spacing: 0) {
            Button(action: minus) { Image(systemName: "minus").font(.system(size: 16, weight: .bold)).foregroundStyle(s.ink).frame(width: 44, height: 50) }
                .buttonStyle(.plain).accessibilityLabel("Less \(label)")
            Rectangle().fill(Color.black.opacity(s.isLight ? 0.08 : 0.45)).frame(width: 1)
            VStack(spacing: -3) {
                Text(value).font(.gw(19, .semibold)).foregroundStyle(s.ink).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                Text(label.uppercased()).font(.gwLabel(9)).tracking(1).foregroundStyle(s.muted)
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.black.opacity(s.isLight ? 0.03 : 0.18))
            Rectangle().fill(Color.black.opacity(s.isLight ? 0.08 : 0.45)).frame(width: 1)
            Button(action: plus) { Image(systemName: "plus").font(.system(size: 16, weight: .bold)).foregroundStyle(s.ink).frame(width: 44, height: 50) }
                .buttonStyle(.plain).accessibilityLabel("More \(label)")
        }
        .background(RoundedRectangle(cornerRadius: r, style: .continuous).fill(s.inset))
        .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: r, style: .continuous).stroke(Theme.fg.opacity(0.05)))
        .shadow(color: .black.opacity(s.isLight ? 0.05 : 0.35), radius: 3, y: 2)
    }
}

/// The bar with today's plates on it, like the website's.
struct BarbellView: View {
    let weight: Double
    let unit: String
    let hasBar: Bool

    var body: some View {
        let s = Theme.skin
        let plates = Self.perSide(weight, unit: unit, bar: hasBar)
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            ZStack {
                Capsule().fill(LinearGradient(colors: [Color(white: 0.85), Color(white: 0.5)], startPoint: .top, endPoint: .bottom)).frame(height: 6)
                HStack(spacing: 0) {
                    collar
                    HStack(spacing: 1.5) { ForEach(Array(plates.reversed().enumerated()), id: \.offset) { _, p in plate(p) } }
                    Spacer()
                    HStack(spacing: 1.5) { ForEach(Array(plates.enumerated()), id: \.offset) { _, p in plate(p) } }
                    collar
                }
                .padding(.horizontal, 14)
            }
            .frame(width: 290, height: 44)
            Spacer(minLength: 0)
        }
        .overlay(alignment: .bottom) {
            Text(plates.isEmpty ? (hasBar ? "Empty bar" : "") : "Each side: " + plates.map { Units.format($0) }.joined(separator: " + ") + " \(unit)")
                .font(.gw(11.5)).foregroundStyle(s.muted).offset(y: 14)
        }
        .padding(.bottom, 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(plates.isEmpty ? "No plates" : "Plates each side: " + plates.map { Units.format($0) }.joined(separator: ", "))
    }

    private var collar: some View {
        RoundedRectangle(cornerRadius: 1.5).fill(Color(white: 0.75)).frame(width: 5, height: 18)
    }
    private func plate(_ p: Double) -> some View {
        let big: [Double: (Color, CGFloat)] = unit == "kg"
            ? [25: (Color(hex: 0xe5484d), 40), 20: (Color(hex: 0x4dabf7), 38), 15: (Color(hex: 0xffd43b), 34), 10: (Color(hex: 0x69db7c), 30), 5: (Color(white: 0.9), 24), 2.5: (Color(white: 0.35), 20), 1.25: (Color(white: 0.6), 16)]
            : [45: (Color(hex: 0x4dabf7), 40), 35: (Color(hex: 0xffd43b), 36), 25: (Color(hex: 0x69db7c), 32), 10: (Color(white: 0.9), 24), 5: (Color(white: 0.35), 20), 2.5: (Color(white: 0.6), 16)]
        let v = big[p] ?? (Color.gray, 20)
        return RoundedRectangle(cornerRadius: 2).fill(v.0).frame(width: p >= 10 ? 7 : 5, height: v.1)
            .overlay(RoundedRectangle(cornerRadius: 2).stroke(Color.black.opacity(0.35), lineWidth: 0.5))
    }

    static func perSide(_ w: Double, unit: String, bar: Bool) -> [Double] {
        let sizes: [Double] = unit == "kg" ? [25, 20, 15, 10, 5, 2.5, 1.25] : [45, 35, 25, 10, 5, 2.5]
        var left = (w - (bar ? (unit == "kg" ? 20 : 45) : 0)) / 2
        var out: [Double] = []
        for p in sizes { while left >= p - 0.001 && out.count < 8 { out.append(p); left -= p } }
        return out
    }
}
