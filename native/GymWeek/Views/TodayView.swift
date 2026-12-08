import SwiftUI
import UIKit

struct TodayView: View {
    @EnvironmentObject var store: Store
    @State private var showOrder = false
    @State private var showEdit = false
    @State private var showAdd = false
    @State private var finishing = false
    @State private var showSummary: Session?
    @State private var autoOpen: PlannedExercise?
    @State private var focus = false
    @State private var swapping: PlannedExercise?
    @State private var howTo: LibraryExercise?
    @State private var showWeek = false

    private var dayIndex: Int { store.selectedDay }
    private var date: Date { store.date(ofWeekday: dayIndex) }
    private var plan: PlanDay { store.planDay(dayIndex) }
    private var session: Session? { store.session(on: date) }

    /// Planned exercises plus any extras you logged that day.
    private var rows: [PlannedExercise] {
        var r = plan.exercises
        for e in session?.exercises ?? [] where !r.contains(where: { $0.name == e.name }) {
            let i = ExerciseLibrary.shared.info(e.name)
            r.append(PlannedExercise(name: e.name, sets: i.sets, repLo: i.repLo, repHi: i.repHi))
        }
        return r
    }
    private var plannedSets: Int { rows.reduce(0) { $0 + $1.sets } }
    private var doneSets: Int { session?.setCount ?? 0 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                GWHeader()
                HeroCard(go: { store.selectedDay = Date().weekdayIndex; autoOpen = todayNext })
                PlateStrip()
                SpinBanner()
                dayHeader
                if !rows.isEmpty {
                    VStack(spacing: 14) {
                        ForEach(Array(rows.enumerated()), id: \.element.id) { i, p in
                            ExerciseCard(index: i + 1, planned: p, date: date,
                                         open: { autoOpen = p },
                                         howTo: { howTo = ExerciseLibrary.shared.info(p.name) },
                                         edit: { showEdit = true },
                                         swap: { swapping = p })
                        }
                    }
                }
                Button { showAdd = true } label: { Label("Add exercise", systemImage: "plus") }
                    .buttonStyle(BigButtonStyle(filled: false))
                finishArea
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .gwScreen()
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: PlannedExercise.self) { p in ExerciseLogView(planned: p, date: date) }
        .navigationDestination(item: $autoOpen) { p in ExerciseLogView(planned: p, date: date) }
        .sheet(isPresented: $showOrder) { SmartOrderSheet(dayIndex: dayIndex) }
        .sheet(isPresented: $showEdit) { NavigationStack { DayEditorView(dayIndex: dayIndex) } }
        .sheet(isPresented: $showAdd) {
            LibraryPicker(title: "Add to \(dayNamesLong[dayIndex])") { e in
                var d = plan
                d.isRest = false
                if d.title == "Rest" { d.title = "Workout" }
                if !d.exercises.contains(where: { $0.name == e.name }) {
                    d.exercises.append(PlannedExercise(name: e.name, sets: e.sets, repLo: e.repLo, repHi: e.repHi))
                }
                store.updatePlanDay(d)
            }
        }
        .sheet(item: $showSummary) { s in SessionSummary(session: s) }
        .sheet(item: $howTo) { e in NavigationStack { ExerciseInfoView(info: e) } }
        .sheet(isPresented: $showWeek) { NavigationStack { PlanView() } }
        .sheet(item: $swapping) { old in
            LibraryPicker(title: "Swap \(old.name)", startGroup: ExerciseLibrary.shared.info(old.name).group) { e in
                var d = plan
                if let i = d.exercises.firstIndex(where: { $0.id == old.id }) {
                    d.exercises[i] = PlannedExercise(name: e.name, sets: old.sets, repLo: e.repLo, repHi: e.repHi)
                    store.updatePlanDay(d)
                }
            }
        }
        .fullScreenCover(isPresented: $focus) { FocusMode(rows: rows, date: date, start: nextExercise) }
        .onAppear {
            let u = UserDefaults.standard
            if u.bool(forKey: "openExercise") { u.set(false, forKey: "openExercise"); autoOpen = rows.first }
            if u.bool(forKey: "showOrder") { u.set(false, forKey: "showOrder"); showOrder = true }
            if u.bool(forKey: "showPB") {
                u.set(false, forKey: "showPB")
                store.celebration = Celebration(exercise: "Chest press", headline: "New heaviest weight", detail: "62.5 kg × 8, beating 60 kg")
            }
            if u.bool(forKey: "showRest") { u.set(false, forKey: "showRest"); RestTimer.shared.start(seconds: 95, next: "Chest press, set 3") }
        }
    }

    private var todayNext: PlannedExercise? {
        let d = Date()
        let p = store.planDay(d.weekdayIndex)
        return p.exercises.first { store.sets(for: $0.name, on: d).count < $0.sets } ?? p.exercises.first
    }

    private var nextExercise: PlannedExercise? {
        rows.first { store.sets(for: $0.name, on: date).count < $0.sets } ?? rows.first
    }

    private var dayHeader: some View {
        let isRest = plan.isRest && rows.isEmpty
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                Circle().fill(Theme.dayColor(plan)).frame(width: 9, height: 9)
                Text(dayNamesShort[dayIndex].uppercased()).font(.gwLabel(13)).tracking(1.5).foregroundStyle(Theme.muted)
            }
            Text(isRest ? "Rest day" : plan.title)
                .font(.gwDisplay(32)).gwDayCase().modifier(Lean())
                .foregroundStyle(Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.55)
            Text(isRest ? "Recover, eat well and sleep. Add an exercise if you want to train anyway."
                 : "\(Units.formatBig(Units.display(session?.volumeKg ?? 0, unit: store.unit))) \(store.unit) lifted this day · \(doneSets)/\(plannedSets) sets")
                .font(.gw(14)).foregroundStyle(Theme.muted)
            if !isRest {
                HStack(spacing: 10) {
                    if rows.count >= 2 {
                        Button { showOrder = true } label: { Label("Reorder", systemImage: "arrow.up.arrow.down") }.buttonStyle(PillButtonStyle())
                    }
                    Button { focus = true } label: { Label("Focus mode", systemImage: "scope") }.buttonStyle(PillButtonStyle())
                }
                .padding(.top, 4).padding(.leading, 4)
            }
            DayMenu(dayIndex: dayIndex, showEdit: { showEdit = true }, showWeek: { showWeek = true })
                .padding(.top, 6)
        }
    }

    @ViewBuilder private var finishArea: some View {
        if let s = session, s.setCount > 0 {
            if s.isFinished {
                Label("Workout saved\(s.savedToHealth ? " to Apple Health" : "")", systemImage: "checkmark.seal.fill")
                    .font(.gw(16, .bold)).foregroundStyle(Theme.good).frame(maxWidth: .infinity).padding(.vertical, 8)
            } else {
                Button {
                    finishing = true
                    Task {
                        await store.finishWorkout(on: date)
                        finishing = false
                        showSummary = store.session(on: date)
                    }
                } label: { Text(finishing ? "Saving…" : "Finish workout") }
                    .buttonStyle(BigButtonStyle(hot: true))
                    .disabled(finishing)
            }
        }
    }
}

// MARK: - Today's card, like the website's hero: greeting, today's workout, progress ring and the big outlined day name

struct HeroCard: View {
    @EnvironmentObject var store: Store
    var go: () -> Void

    var body: some View {
        let s = Theme.skin
        let today = Date()
        let plan = store.planDay(today.weekdayIndex)
        let sets = store.session(on: today)?.setCount ?? 0
        let planned = plan.exercises.reduce(0) { $0 + $1.sets }
        let rest = plan.isRest || plan.exercises.isEmpty
        let pct = planned > 0 ? min(1, Double(sets) / Double(planned)) : 0
        let c = Theme.dayColor(plan)
        let name = store.data.profile.name.split(separator: " ").first.map(String.init) ?? ""
        let hour = Calendar.current.component(.hour, from: today)
        let hi = hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening"
        let shape = RoundedRectangle(cornerRadius: s.heroRadius, style: .continuous)

        ZStack(alignment: .topLeading) {
            // the big outlined workout name along the bottom
            HeroWord(text: rest ? "Rest" : plan.title, color: c)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    (Text(hi.uppercased() + (name.isEmpty ? "" : ", ")).foregroundStyle(s.id == "comic" || s.id == "news" ? s.who : s.muted)
                     + Text(name.uppercased()).foregroundStyle(s.ink))
                        .font(.gwLabel(12.5)).tracking(1.2)
                    heroLine(rest: rest, title: plan.title, count: plan.exercises.count, planned: planned, done: sets, color: c)
                        .fixedSize(horizontal: false, vertical: true)
                    if !rest && sets < planned {
                        Button(sets == 0 ? "Let's go" : "Keep going", action: go).buttonStyle(GoButtonStyle()).padding(.top, 6)
                    }
                }
                Spacer(minLength: 6)
                ZStack {
                    Circle().stroke(Theme.fg.opacity(0.08), lineWidth: 5)
                    Circle().trim(from: 0, to: pct).stroke(s.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack(spacing: -1) {
                        Text("\(Int((pct * 100).rounded()))%").font(.gwNumber(19))
                        Text("TODAY").font(.gwLabel(8.5)).tracking(0.8).foregroundStyle(s.muted)
                    }
                }
                .frame(width: 60, height: 60)
                .accessibilityElement(children: .ignore).accessibilityLabel("\(Int(pct * 100)) percent of today's sets done")
            }
            .padding(.leading, 18).padding(.trailing, 16).padding(.top, 16).padding(.bottom, 58)
        }
        .frame(maxWidth: .infinity, minHeight: 176, alignment: .topLeading)
        .background {
            ZStack {
                shape.fill(LinearGradient(colors: [s.heroTop, s.heroBottom], startPoint: .top, endPoint: .bottom))
                if !s.isLight && s.id != "bp" {
                    RadialGradient(colors: [c.opacity(0.22), .clear], center: .topLeading, startRadius: 0, endRadius: 300)
                }
                if s.heroDiagonal {
                    GeometryReader { g in
                        Path { p in
                            p.move(to: CGPoint(x: g.size.width * 0.74, y: 0))
                            p.addLine(to: CGPoint(x: g.size.width, y: 0))
                            p.addLine(to: CGPoint(x: g.size.width, y: g.size.height))
                            p.addLine(to: CGPoint(x: g.size.width * 0.62, y: g.size.height))
                        }
                        .fill(s.hot.opacity(0.09))
                    }
                }
            }
            .clipShape(shape)
        }
        .clipShape(shape)
        .overlay(shape.stroke(s.heroBorder, lineWidth: s.heroBorderWidth))
        .background { if let h = s.hardShadow { shape.fill(h).offset(x: 5, y: 5) } }
        .shadow(color: .black.opacity(s.isLight ? 0.08 : 0.6), radius: 16, y: 12)
    }

    private func heroLine(rest: Bool, title: String, count: Int, planned: Int, done: Int, color: Color) -> Text {
        let s = Theme.skin
        if rest { return Text("Today is a rest day. Recovery is where muscle grows.").font(.gw(16.5)).foregroundStyle(s.ink) }
        let name = Text(s.exTitleUpper ? title.uppercased() : title).font(.spec(s.exTitle, 18.5)).foregroundStyle(s.dayInk ?? color)
        let tail: String
        if done == 0 { tail = " · \(count) exercise\(count == 1 ? "" : "s") · \(planned) sets" }
        else if done >= planned { tail = " done · \(done) sets. Great work." }
        else { tail = " · \(done) of \(planned) sets done" }
        return (Text("Today is ").font(.gw(16.5)).foregroundStyle(s.ink) + name + Text(tail).font(.gw(16.5)).foregroundStyle(s.ink))
    }
}

/// The website's huge, tilted, outlined workout name along the bottom of the hero card.
struct HeroWord: View {
    let text: String
    let color: Color

    var body: some View {
        let s = Theme.skin
        let word = s.dayTitleUpper || s.titleUpper ? text.uppercased() : text
        let font = Font.custom(s.heroWord.name, size: 99 * s.heroWord.scale)
        ZStack(alignment: .bottomTrailing) {
            if s.heroWordOutline {
                // a darker band behind the word, like the website's
                Rectangle().fill(Color.black.opacity(s.isLight ? 0.06 : 0.3)).frame(height: 78)
                    .frame(maxWidth: .infinity)
                    .rotationEffect(.degrees(-4))
                    .offset(y: 6)
            }
            ZStack {
                if s.heroWordOutline {
                    // thin outline: the word drawn around itself in the day's colour, then filled with the card colour
                    ForEach(0..<12, id: \.self) { i in
                        let a = Double(i) / 12 * 2 * .pi
                        Text(word).font(font).foregroundStyle(color.opacity(0.9))
                            .offset(x: cos(a) * 0.8, y: sin(a) * 0.8)
                    }
                    .shadow(color: color.opacity(0.35), radius: 2)
                    Text(word).font(font).foregroundStyle(s.isLight ? s.heroBottom : Color(hex: 0x16161a))
                    Text(word).font(font).foregroundStyle(color.opacity(0.07))
                } else {
                    Text(word).font(font).foregroundStyle(color.opacity(s.isLight ? 0.18 : 0.13))
                }
            }
            .lineLimit(1)
            .fixedSize()
            .rotationEffect(.degrees(-4))
            .offset(x: 10, y: 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }
}

// MARK: - The week as weight plates, like the website

struct PlateStrip: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let s = Theme.skin
        let shape = RoundedRectangle(cornerRadius: s.stripRadius, style: .continuous)
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { i in
                let d = store.date(ofWeekday: i)
                let p = store.planDay(i)
                let sets = store.session(on: d)?.setCount ?? 0
                let planned = max(1, p.exercises.reduce(0) { $0 + $1.sets })
                let sel = store.selectedDay == i
                let isToday = d.dayStart == Date().dayStart
                Button { store.selectedDay = i; UISelectionFeedbackGenerator().selectionChanged() } label: {
                    VStack(spacing: 7) {
                        PlateView(color: Theme.dayColor(p), fill: min(1, Double(sets) / Double(planned)), rest: p.isRest && sets == 0, selected: sel)
                            .frame(width: 44, height: 44)
                        Text(isToday ? "TODAY" : dayNamesShort[i].uppercased())
                            .font(.gw(12.5, .semibold)).tracking(0.7)
                            .foregroundStyle(isToday ? s.who : s.ink)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(dayNamesLong[i]), \(p.isRest ? "rest" : p.title), \(sets) sets done")
            }
        }
        .padding(.top, 10).padding(.bottom, 8).padding(.horizontal, 4)
        .background(shape.fill(s.strip))
        .overlay(shape.stroke(s.stripBorder ?? Theme.fg.opacity(0.03), lineWidth: s.stripBorder == nil ? 1 : (s.hardShadow != nil ? 2 : 1)))
        .shadow(color: (s.stripBorder != nil && s.glow > 0.5) ? s.accent.opacity(0.5) : .clear, radius: 10)
    }
}

/// A weight plate: dark disc with grooves in the day's colour, and a rim that fills as you do the day's sets.
struct PlateView: View {
    let color: Color
    let fill: Double
    let rest: Bool
    let selected: Bool

    var body: some View {
        let tint = rest ? Color(white: 0.5) : color
        ZStack {
            Circle().fill(RadialGradient(colors: [tint.opacity(0.32), Color(white: 0.06)], center: .center, startRadius: 4, endRadius: 24))
            Circle().fill(Color.black.opacity(0.55)).padding(0.5).mask(Circle().stroke(lineWidth: 2.2))
            ForEach([4.0, 7.0, 10.0], id: \.self) { inset in
                Circle().stroke(tint.opacity(0.22), lineWidth: 1).padding(inset)
            }
            if !rest && fill > 0 {
                Circle().trim(from: 0, to: fill).stroke(color, style: StrokeStyle(lineWidth: 2.5, lineCap: .round)).rotationEffect(.degrees(-90)).padding(1.5)
            }
            Circle().fill(RadialGradient(colors: [Color(white: 0.85), Color(white: 0.55)], center: .topLeading, startRadius: 1, endRadius: 8)).frame(width: 12, height: 12)
            Circle().fill(Color(white: 0.08)).frame(width: 5, height: 5)
        }
        .overlay { if selected { Circle().stroke(Theme.skin.accent, lineWidth: 2.5).padding(-3).shadow(color: Theme.skin.accent.opacity(0.8), radius: 5) } }
    }
}

// MARK: - The day dropdown: do a different workout today, or edit the day or week

struct DayMenu: View {
    static func workouts(_ plan: [PlanDay]) -> [PlanDay] {
        var seen = Set<String>()
        var out: [PlanDay] = []
        for d in plan where !d.isRest && !d.exercises.isEmpty && !seen.contains(d.title) { seen.insert(d.title); out.append(d) }
        return out
    }
    @EnvironmentObject var store: Store
    let dayIndex: Int
    var showEdit: () -> Void
    var showWeek: () -> Void

    var body: some View {
        let s = Theme.skin
        let plan = store.planDay(dayIndex)
        let workouts = Self.workouts(store.data.plan)
        let shape = RoundedRectangle(cornerRadius: min(s.menuRadius, 16), style: .continuous)
        Menu {
            Section("Do this workout on \(dayNamesLong[dayIndex])") {
                ForEach(workouts) { w in
                    Button { var d = plan; d.title = w.title; d.isRest = false; d.exercises = w.exercises; store.updatePlanDay(d) } label: {
                        Label(w.title, systemImage: w.title == plan.title ? "checkmark" : "dumbbell")
                    }
                }
                Button { var d = plan; d.title = "Rest"; d.isRest = true; d.exercises = []; store.updatePlanDay(d) } label: { Label("Rest day", systemImage: "bed.double") }
            }
            Button(action: showEdit) { Label("Edit this day", systemImage: "slider.horizontal.3") }
            Button(action: showWeek) { Label("Edit my week", systemImage: "calendar") }
        } label: {
            HStack(spacing: 10) {
                Circle().fill(Theme.dayColor(plan)).frame(width: 10, height: 10).shadow(color: Theme.dayColor(plan).opacity(0.8), radius: 4)
                Text(s.exTitleUpper ? plan.title.uppercased() : plan.title).font(.gwTitle(16)).foregroundStyle(s.ink).lineLimit(1)
                Spacer()
                Text("▾").font(.system(size: 13, weight: .bold)).foregroundStyle(s.muted)
            }
            .padding(.horizontal, 14).frame(height: 46)
            .background(shape.fill(s.menu))
            .overlay(shape.stroke(s.menuBorder, lineWidth: s.hardShadow != nil ? 2 : 1))
        }
        .accessibilityLabel("\(plan.title). Change the workout or edit the day")
    }
}

// MARK: - Exercise card, like the website's: icon, name, How to / Edit / Swap and the big number behind

struct ExerciseCard: View {
    @EnvironmentObject var store: Store
    let index: Int
    let planned: PlannedExercise
    let date: Date
    var open: () -> Void = {}
    var howTo: () -> Void = {}
    var edit: () -> Void = {}
    var swap: () -> Void = {}

    var body: some View {
        let s = Theme.skin
        let info = ExerciseLibrary.shared.info(planned.name)
        let done = store.sets(for: planned.name, on: date).count
        let t = Coach.nextTarget(planned.name, plannedSets: planned.sets, repLo: planned.repLo, repHi: planned.repHi, on: date, sessions: store.data.sessions, unit: store.unit)
        let c = Theme.groupColor(info.group)
        let finished = done >= planned.sets

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ExerciseIcon(group: info.group, equipment: info.equipment, size: 48)
                Text(s.exTitleUpper ? planned.name.uppercased() : planned.name)
                    .font(.gwTitle(19.5)).tracking(s.exTitleUpper ? 0.6 : 0)
                    .foregroundStyle(s.ink)
                    .lineLimit(2).minimumScaleFactor(0.8)
                    .padding(.top, 4)
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 6) {
                    Button(action: howTo) {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill").font(.system(size: 8, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 18, height: 18).background(Circle().fill(Color(hex: 0xe8262b)))
                            Text("How to").font(.gw(12.5, .semibold)).foregroundStyle(s.ink)
                        }
                        .padding(.leading, 4).padding(.trailing, 10).padding(.vertical, 4)
                        .background(Capsule().fill(s.isLight ? s.inset : Color(hex: 0x1c1c21)))
                        .overlay(Capsule().stroke(Theme.fg.opacity(0.08)))
                    }
                    textButton("Edit", action: edit)
                    textButton("⇄ Swap", action: swap)
                }
                .buttonStyle(.plain)
            }
            VStack(alignment: .leading, spacing: 6) {
                if finished {
                    Text("Done · \(done) sets").font(.gw(14, .semibold)).foregroundStyle(Theme.good)
                }
                if let sp = store.todaySpin, date.dayStart == Date().dayStart, let c = Spin.byId(sp.id),
                   let txt = Spin.target(c, planned, index: index - 1, data: store.data, unit: store.unit) {
                    Text("\(c.emoji) \(txt)").font(.gw(13.5, .semibold)).foregroundStyle(s.hot)
                }
                if !finished, let t {
                    (Text("TODAY'S TARGET  ").font(.gwLabel(11.5)).foregroundStyle(s.labelColor)
                     + Text("\(store.show(t.kg)) \(store.unit) × \(t.reps)").font(.gw(15, .bold)).foregroundStyle(s.ink))
                } else if !finished {
                    Text("\(planned.sets) sets · \(planned.repLo)–\(planned.repHi) reps").font(.gw(14)).foregroundStyle(s.muted)
                }
                HStack(spacing: 4) {
                    ForEach(0..<max(planned.sets, done), id: \.self) { k in
                        Capsule().fill(k < done ? c : Theme.fg.opacity(0.12)).frame(width: 20, height: 5)
                    }
                    Spacer()
                    Text("\(done) of \(planned.sets) sets").font(.gw(12.5)).foregroundStyle(s.muted)
                }
            }
            .padding(.trailing, 60)
        }
        .padding(.leading, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .bottomTrailing) {
            Text(String(format: "%02d", index))
                .font(.custom(s.number.name, size: 80 * s.number.scale))
                .foregroundStyle(Theme.fg.opacity(s.isLight ? 0.06 : 0.05))
                .modifier(Lean())
                .offset(x: 6, y: 22)
                .allowsHitTesting(false).accessibilityHidden(true)
        }
        .card(tint: c, padding: 18)
        .clipShape(RoundedRectangle(cornerRadius: min(s.cardRadius, 26), style: .continuous).inset(by: s.hardShadow != nil ? -8 : 0))
        .overlay(alignment: .leading) {
            if s.cardDayRing && !s.cardTopBar { Capsule().fill(c).frame(width: 3.5).padding(.vertical, 18).offset(x: -1) }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(planned.name), \(done) of \(planned.sets) sets done")
    }

    private func textButton(_ t: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(t.uppercased()).font(.gw(12, .semibold)).tracking(0.7).foregroundStyle(Theme.muted)
                .padding(.vertical, 3)
                .overlay(alignment: .bottom) { Rectangle().fill(Theme.fg.opacity(0.15)).frame(height: 1) }
        }
    }
}

// MARK: - Focus mode: one exercise at a time, swipe to the next

struct FocusMode: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let rows: [PlannedExercise]
    let date: Date
    var start: PlannedExercise?
    @State private var index = 0

    var body: some View {
        NavigationStack {
            TabView(selection: $index) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { i, p in
                    ExerciseLogView(planned: p, date: date).tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .background(GWBackground())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        Image(systemName: "scope").foregroundStyle(Theme.accent)
                        Text("Focus · \(min(index + 1, rows.count)) of \(rows.count)").font(.gwLabel(14))
                    }
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button { withAnimation { index = max(0, index - 1) } } label: { Label("Previous", systemImage: "chevron.left") }.disabled(index == 0)
                    Spacer()
                    Text(rows.indices.contains(index) ? rows[index].name : "").font(.gw(14, .semibold)).lineLimit(1)
                    Spacer()
                    Button { withAnimation { index = min(rows.count - 1, index + 1) } } label: { Label("Next", systemImage: "chevron.right") }.disabled(index >= rows.count - 1)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear { if let s = start, let i = rows.firstIndex(of: s) { index = i } }
    }
}


/// The rounded icon tile on each exercise card, tinted in the muscle group's colour like the website's.
struct ExerciseIcon: View {
    let group: String
    let equipment: String
    var size: CGFloat = 54

    var body: some View {
        let c = Theme.groupColor(group)
        let s = Theme.skin
        let symbol: String = {
            switch group {
            case "chest": return "figure.strengthtraining.traditional"
            case "back": return "figure.rower"
            case "shoulders": return "figure.arms.open"
            case "biceps", "triceps", "forearms": return "dumbbell.fill"
            case "quads", "hams", "glutes", "calves": return "figure.step.training"
            case "abs": return "figure.core.training"
            default: return "figure.mixed.cardio"
            }
        }()
        let r = min(12, s.cardRadius)
        RoundedRectangle(cornerRadius: r, style: .continuous)
            .fill(s.isLight ? AnyShapeStyle(s.card) : AnyShapeStyle(RadialGradient(colors: [c.opacity(0.32), s.heroBottom], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 1, endRadius: size)))
            .overlay(RoundedRectangle(cornerRadius: r, style: .continuous).stroke(s.hardShadow != nil || s.isLight ? s.line : Color.white.opacity(0.08), lineWidth: s.hardShadow != nil ? 2 : 1))
            .overlay(Image(systemName: symbol).font(.system(size: size * 0.46, weight: .semibold)).foregroundStyle(s.isLight ? s.ink : c))
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(s.isLight ? 0.1 : 0.6), radius: 5, y: 4)
    }
}

struct SessionSummary: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let session: Session

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "flame.fill").font(.system(size: 56)).foregroundStyle(Theme.gradient).shadow(color: Theme.accent.opacity(0.7), radius: 16)
                Text("Workout done").font(.gwTitle(40)).gwTitleCase()
                HStack(spacing: 12) {
                    big("\(session.setCount)", "sets")
                    big(Units.formatBig(Units.display(session.volumeKg, unit: store.unit)), "\(store.unit) lifted")
                    big("\(Int((session.end ?? Date()).timeIntervalSince(session.start) / 60))", "min")
                }
                if session.savedToHealth {
                    Label("Saved to Apple Health", systemImage: "heart.fill").font(.gw(15, .semibold)).foregroundStyle(.pink)
                }
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(session.exercises) { e in
                        HStack(alignment: .firstTextBaseline) {
                            Text(e.name).font(.gw(16, .semibold))
                            Spacer()
                            Text(e.sets.map { "\(store.show($0.kg))×\($0.reps)" }.joined(separator: "  ")).font(.gw(13)).foregroundStyle(Theme.muted)
                        }
                    }
                }
                .card()
                Button("Done") { dismiss() }.buttonStyle(BigButtonStyle())
            }
            .padding(20).padding(.top, 20)
        }
        .gwScreen()
    }

    private func big(_ v: String, _ l: String) -> some View {
        VStack(spacing: 2) {
            Text(v).font(.gwNumber(30)).minimumScaleFactor(0.6).lineLimit(1)
            GWLabel(l)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 12)
    }
}
