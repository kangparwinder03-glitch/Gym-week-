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
                HeroCard(title: plan.isRest && rows.isEmpty ? "Rest day" : plan.title, done: doneSets, planned: plannedSets,
                         isToday: date.dayStart == Date().dayStart, go: { autoOpen = nextExercise })
                PlateStrip()
                dayHeader
                if !rows.isEmpty {
                    VStack(spacing: 12) {
                        ForEach(Array(rows.enumerated()), id: \.element.id) { i, p in
                            NavigationLink(value: p) { ExerciseCard(index: i + 1, planned: p, date: date) }
                                .buttonStyle(.plain)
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

    private var nextExercise: PlannedExercise? {
        rows.first { store.sets(for: $0.name, on: date).count < $0.sets } ?? rows.first
    }

    private var dayHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle().fill(Theme.dayColor(plan)).frame(width: 10, height: 10)
                Text(dayNamesShort[dayIndex].uppercased()).font(.gw(15, .semibold)).tracking(1.2).foregroundStyle(Theme.muted)
            }
            Text(plan.isRest && rows.isEmpty ? "Rest day" : plan.title)
                .font(.gwDisplay(40)).textCase(Theme.female ? nil : .uppercase).modifier(Lean())
                .lineLimit(1).minimumScaleFactor(0.6)
            if !(plan.isRest && rows.isEmpty) {
                HStack(spacing: 10) {
                    Text("\(Units.formatBig(Units.display(session?.volumeKg ?? 0, unit: store.unit))) \(store.unit) lifted this day")
                        .font(.gw(15)).foregroundStyle(Theme.muted)
                    Spacer()
                    Text("\(doneSets)/\(plannedSets) sets").font(.gw(14, .bold))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.06)))
                }
            } else {
                Text("Recover, eat well and sleep. Tap Add exercise if you want to train anyway.").font(.gw(15)).foregroundStyle(Theme.muted)
            }
            HStack(spacing: 10) {
                if rows.count >= 3 {
                    Button { showOrder = true } label: { Label("Sort my workout", systemImage: "sparkles") }.buttonStyle(PillButtonStyle())
                }
                Button { showEdit = true } label: { Label("Edit day", systemImage: "slider.horizontal.3") }.buttonStyle(PillButtonStyle(filled: false))
            }
            .padding(.top, 2)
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

// MARK: - Today's card: greeting, progress, streak ring and the big day name behind

struct HeroCard: View {
    @EnvironmentObject var store: Store
    let title: String
    let done: Int
    let planned: Int
    let isToday: Bool
    var go: () -> Void

    var body: some View {
        let name = store.data.profile.name
        let hour = Calendar.current.component(.hour, from: Date())
        let hi = hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening"
        let streak = Coach.weekStreak(sessions: store.data.sessions)
        let rest = planned == 0
        let line = rest ? "Rest day. Recovery is where muscle grows."
            : done == 0 ? "\(title) today · \(planned) sets"
            : done >= planned ? "\(title) done · \(done) sets. Great work."
            : "\(title) in progress · \(done) of \(planned) sets"

        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 0) {
                        Text("\(hi.uppercased())\(name.isEmpty ? "" : ", ")").foregroundStyle(Theme.muted)
                        Text(name.uppercased()).foregroundStyle(Theme.ink)
                    }
                    .font(.gwLabel(14)).tracking(1.3)
                    Text(line).font(.gw(18)).fixedSize(horizontal: false, vertical: true)
                    if !rest && isToday && done < planned {
                        Button(done == 0 ? "Let's go" : "Keep going", action: go).buttonStyle(PillButtonStyle()).padding(.top, 6)
                    }
                }
                Spacer(minLength: 10)
                ZStack {
                    Circle().stroke(Color.white.opacity(0.08), lineWidth: 6)
                    Circle().trim(from: 0, to: min(1, CGFloat(max(streak, 0)) / 8 + (streak > 0 ? 0.1 : 0)))
                        .stroke(Theme.gradient, style: StrokeStyle(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack(spacing: -2) {
                        Text("🔥\(streak)").font(.gwNumber(22))
                        Text("WEEKS").font(.gwLabel(9)).tracking(1).foregroundStyle(Theme.muted)
                    }
                }
                .frame(width: 64, height: 64)
                .accessibilityElement(children: .ignore).accessibilityLabel("\(streak) week streak")
            }
            .padding(.bottom, 54)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .bottomLeading) {
            Text(title)
                .font(.gwDisplay(118)).textCase(Theme.female ? nil : .uppercase)
                .foregroundStyle(Theme.gold.opacity(0.10))
                .lineLimit(1).fixedSize()
                .modifier(Lean())
                .offset(x: -8, y: 40)
                .frame(width: 10, alignment: .leading)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .clipShape(Rectangle())
        .card(tint: Theme.gold, padding: 18)
    }
}

// MARK: - The week as weight plates, like the website

struct PlateStrip: View {
    @EnvironmentObject var store: Store

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { i in
                let d = store.date(ofWeekday: i)
                let p = store.planDay(i)
                let sets = store.session(on: d)?.setCount ?? 0
                let planned = max(1, p.exercises.reduce(0) { $0 + $1.sets })
                let sel = store.selectedDay == i
                let isToday = d.dayStart == Date().dayStart
                Button { store.selectedDay = i; UISelectionFeedbackGenerator().selectionChanged() } label: {
                    VStack(spacing: 8) {
                        PlateView(color: Theme.dayColor(p), fill: p.isRest && sets == 0 ? 0 : min(1, Double(sets) / Double(planned)), rest: p.isRest && sets == 0, selected: sel)
                            .frame(width: 46, height: 46)
                        Text(isToday ? "TODAY" : dayNamesShort[i].uppercased())
                            .font(.gw(12.5, .semibold)).tracking(0.6)
                            .foregroundStyle(sel ? Theme.accent : Theme.ink)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(dayNamesLong[i]), \(p.isRest ? "rest" : p.title), \(sets) sets done")
            }
        }
        .padding(.vertical, 12).padding(.horizontal, 4)
        .well(radius: 20)
    }
}

/// A weight plate: coloured rim that fills up as you do the day's sets.
struct PlateView: View {
    let color: Color
    let fill: Double
    let rest: Bool
    let selected: Bool

    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [Color(white: 0.16), Color(white: 0.05)], center: .center, startRadius: 2, endRadius: 24))
            if !rest {
                Circle().stroke(color.opacity(0.22), lineWidth: 5).padding(3)
                Circle().trim(from: 0, to: fill).stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90)).padding(3)
            }
            Circle().fill(RadialGradient(colors: [Color(white: 0.32), Color(white: 0.12)], center: .topLeading, startRadius: 1, endRadius: 22)).padding(11)
            Circle().stroke(Color.black.opacity(0.5), lineWidth: 1).padding(15)
            Circle().fill(Color(white: 0.85)).frame(width: 9, height: 9)
            Circle().fill(Color.black).frame(width: 4, height: 4)
        }
        .overlay { if selected { Circle().stroke(Theme.accent, lineWidth: 2.5).padding(-4).shadow(color: Theme.accent.opacity(0.8), radius: 6) } }
    }
}

// MARK: - Exercise card

struct ExerciseCard: View {
    @EnvironmentObject var store: Store
    let index: Int
    let planned: PlannedExercise
    let date: Date

    var body: some View {
        let info = ExerciseLibrary.shared.info(planned.name)
        let done = store.sets(for: planned.name, on: date).count
        let t = Coach.nextTarget(planned.name, plannedSets: planned.sets, repLo: planned.repLo, repHi: planned.repHi, on: date, sessions: store.data.sessions, unit: store.unit)
        let c = Theme.groupColor(info.group)
        let finished = done >= planned.sets
        HStack(spacing: 14) {
            ExerciseIcon(group: info.group, equipment: info.equipment)
            VStack(alignment: .leading, spacing: 4) {
                Text(planned.name).font(.gwTitle(21)).textCase(Theme.female ? nil : .uppercase).lineLimit(2).minimumScaleFactor(0.8)
                if finished {
                    Text("Done · \(done) sets").font(.gw(14, .semibold)).foregroundStyle(Theme.good)
                } else if let t {
                    Text("Target \(store.show(t.kg)) \(store.unit) × \(t.reps)").font(.gw(14, .semibold)).foregroundStyle(Theme.accent)
                } else {
                    Text("\(planned.sets) sets · \(planned.repLo)–\(planned.repHi) reps").font(.gw(14)).foregroundStyle(Theme.muted)
                }
                HStack(spacing: 4) {
                    ForEach(0..<max(planned.sets, done), id: \.self) { k in
                        Capsule().fill(k < done ? c : Color.white.opacity(0.12)).frame(width: 18, height: 5)
                    }
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 4)
            Text(String(format: "%02d", index)).font(.gwNumber(16)).foregroundStyle(Theme.muted.opacity(0.7))
        }
        .card(tint: c, padding: 14)
        .overlay(alignment: .leading) {
            Capsule().fill(c).frame(width: 4).padding(.vertical, 22)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The rounded icon square on each exercise card.
struct ExerciseIcon: View {
    let group: String
    let equipment: String
    var size: CGFloat = 54

    var body: some View {
        let c = Theme.groupColor(group)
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
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(LinearGradient(colors: [Color(white: 0.2), Color(white: 0.09)], startPoint: .top, endPoint: .bottom))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.opacity(0.35)))
            .overlay(Image(systemName: symbol).font(.system(size: size * 0.45, weight: .semibold)).foregroundStyle(c).shadow(color: c.opacity(0.7), radius: 6))
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.6), radius: 6, y: 4)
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
                Text("Workout done").font(.gwTitle(40)).textCase(Theme.female ? nil : .uppercase)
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
