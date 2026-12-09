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
    @State private var openID: UUID?
    @State private var userPicked = false
    @State private var focus = false
    @State private var swapping: PlannedExercise?
    @State private var howTo: LibraryExercise?
    @State private var showWeek = false
    @State private var swapForGood: PlannedExercise?
    @State private var showPacks = false
    @State private var finishSheet = false
    @State private var dropping = false

    private var dayIndex: Int { store.selectedDay }
    private var date: Date { store.date(ofWeekday: dayIndex) }
    private var plan: PlanDay { store.planDay(dayIndex) }
    private var session: Session? { store.session(on: date) }

    /// Your plan with today's swaps and extras, superset pairs together, then anything else you logged.
    private var rows: [PlannedExercise] { store.dayRows(date) }
    private var plannedSets: Int { rows.reduce(0) { $0 + $1.sets } }
    private var doneSets: Int { session?.setCount ?? 0 }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                GWHeader()
                HeroCard(go: { store.selectedDay = Date().weekdayIndex; autoOpen = todayNext })
                PlateStrip()
                OneTimeTip(id: "days", text: "Long-press a day to change its workout or make it a rest day.")
                TodayTopCards()
                SpinBanner()
                dayHeader
                if !plan.isRest { CreedLine(date: date) }
                if rows.count > 1 { OneTimeTip(id: "fold", text: "Tap an exercise to open it. The one you're on opens by itself.") }
                if !rows.isEmpty {
                    VStack(spacing: 14) {
                        ForEach(Array(rows.enumerated()), id: \.element.id) { i, p in
                            let open = currentOpen == p.id
                            VStack(spacing: 6) {
                                TodayNote(exercise: p.name, date: date)
                                if CardioKit.isCardio(p.name) {
                                    CardioCard(index: i + 1, name: p.name, date: date)
                                } else {
                                    ExerciseCard(index: i + 1, planned: p, date: date, dayColor: Theme.dayColor(plan), isOpen: open,
                                                 toggle: { withAnimation(.spring(duration: 0.35)) { userPicked = true; openID = open ? nil : p.id } },
                                                 howTo: { howTo = ExerciseLibrary.shared.info(p.name) },
                                                 edit: { showEdit = true },
                                                 swap: { swapping = p })
                                }
                            }
                            .id(p.id)
                        }
                    }
                }
                finishEarlyButton
                HStack(spacing: 10) {
                    Button { showAdd = true } label: { Label("Add exercise", systemImage: "plus") }
                        .buttonStyle(BigButtonStyle(filled: false))
                    Button { showPacks = true } label: { Label("Add-on packs", systemImage: "square.stack.3d.up") }
                        .buttonStyle(BigButtonStyle(filled: false))
                }
                finishArea
                TreadmillCard(date: date).id("tread\(dayIndex)")
                BeatLastWeekCard()
                WeekArchive()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .gwScreen()
        .onChange(of: autoOpen) { _, p in
            guard let p else { return }
            userPicked = true; openID = p.id
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { withAnimation { proxy.scrollTo(p.id, anchor: .top) } }
            autoOpen = nil
        }
        .onChange(of: store.selectedDay) { _, _ in userPicked = false; openID = nil }
        .onChange(of: store.jump) { _, j in
            guard let j, let p = rows.first(where: { $0.name == j }) else { return }
            store.jump = nil
            withAnimation(.spring(duration: 0.35)) { userPicked = true; openID = p.id }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { withAnimation { proxy.scrollTo(p.id, anchor: .top) } }
        }
        }
        .toolbar(.hidden, for: .navigationBar)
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
            SwapSheet(exercise: old, date: date) { swapForGood = old }
        }
        .sheet(isPresented: $showPacks) { PacksSheet(date: date) }
        .sheet(isPresented: $finishSheet) { FinishDaySheet(rows: rows.filter { !CardioKit.isCardio($0.name) }, date: date) { finish() }.presentationDetents([.medium, .large]) }
        .overlay { if dropping { PlateDrop { dropping = false; showSummary = store.session(on: date) }.transition(.opacity) } }
        .sheet(item: $swapForGood) { old in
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
            if u.object(forKey: "openIndex") != nil { let k = u.integer(forKey: "openIndex"); u.removeObject(forKey: "openIndex"); if rows.indices.contains(k) { autoOpen = rows[k] } }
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

    /// The card that's open: the one you picked, else the one you're on.
    private var currentOpen: UUID? { userPicked ? openID : nextExercise?.id }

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
            if let ses = session, let t = store.sessionTime(ses) {
                let live = date.dayStart == Date().dayStart && !ses.isFinished && Date().timeIntervalSince(t.end) < 75 * 60
                if live {
                    TimelineView(.periodic(from: .now, by: 1)) { tl in
                        let secs = Int(tl.date.timeIntervalSince(t.start))
                        Label("\(secs / 60):\(String(format: "%02d", secs % 60)) in the gym", systemImage: "clock").font(.gw(13.5, .semibold)).foregroundStyle(Theme.skin.labelColor)
                    }
                } else {
                    Label("\(t.min) min session", systemImage: "clock").font(.gw(13.5)).foregroundStyle(Theme.muted)
                }
            }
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

    /// Started, but some exercises still open: offer to end the session here, like the website.
    @ViewBuilder private var finishEarlyButton: some View {
        let lifts = rows.filter { !CardioKit.isCardio($0.name) }
        let started = lifts.contains { !store.sets(for: $0.name, on: date).isEmpty }
        let open = lifts.filter { store.sets(for: $0.name, on: date).count < $0.sets }
        let done = lifts.count - open.count
        if started && !open.isEmpty && !(session?.isFinished ?? false) && date.dayStart <= Date().dayStart {
            Button { finishSheet = true } label: {
                HStack(spacing: 12) {
                    Text("🏁").font(.system(size: 26))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Finish today's workout").font(.gw(16, .bold)).foregroundStyle(Theme.ink)
                        Text("\(done) of \(lifts.count) exercises done · end the session here").font(.gw(13)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16).fill(Theme.fg.opacity(0.04)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.skin.line, style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder private var finishArea: some View {
        if let s = session, s.setCount > 0 {
            if s.isFinished {
                VStack(spacing: 6) {
                    Label("Workout saved\(s.savedToHealth ? " to Apple Health" : "")", systemImage: "checkmark.seal.fill")
                        .font(.gw(16, .bold)).foregroundStyle(Theme.good)
                    HStack(spacing: 16) {
                        Button("Session summary") { showSummary = s }.font(.gw(14, .bold)).foregroundStyle(Theme.accent)
                        Button("Reopen") { store.reopenWorkout(on: date) }.font(.gw(14, .bold)).foregroundStyle(Theme.muted)
                    }
                }
                .frame(maxWidth: .infinity).padding(.vertical, 8)
            } else {
                Button {
                    let lifts = rows.filter { !CardioKit.isCardio($0.name) }
                    if lifts.contains(where: { store.sets(for: $0.name, on: date).count < $0.sets }) { finishSheet = true } else { finish() }
                } label: { Text(finishing ? "Saving…" : "Finish workout") }
                    .buttonStyle(BigButtonStyle(hot: true))
                    .disabled(finishing)
            }
        }
    }

    private func finish() {
        finishing = true
        Task {
            await store.finishWorkout(on: date)
            finishing = false
            withAnimation { dropping = true }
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
                    HeroDeco()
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
                .contextMenu {
                    Text("\(dayNamesLong[i]): change the workout")
                    ForEach(DayMenu.workouts(store.data.plan)) { w in
                        Button(w.title + (w.title == p.title ? " ✓" : "")) { var d = store.planDay(i); d.title = w.title; d.isRest = false; d.exercises = w.exercises; store.updatePlanDay(d) }
                    }
                    Button("Rest day" + (p.isRest ? " ✓" : "")) { var d = store.planDay(i); d.title = "Rest"; d.isRest = true; d.exercises = []; store.updatePlanDay(d) }
                }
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
            if store.session(on: store.date(ofWeekday: dayIndex)) != nil {
                Button(role: .destructive) { store.resetDay(store.date(ofWeekday: dayIndex)) } label: { Label("Reset this day's sets", systemImage: "arrow.counterclockwise") }
            }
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
                    ScrollView {
                        ExerciseCard(index: i + 1, planned: p, date: date, dayColor: Theme.dayColor(store.planDay(date.weekdayIndex)), isOpen: true)
                            .padding(16)
                    }
                    .tag(i)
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
    var tint: Color? = nil

    var body: some View {
        let c = tint ?? Theme.groupColor(group)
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
