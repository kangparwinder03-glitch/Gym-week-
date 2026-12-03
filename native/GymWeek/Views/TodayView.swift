import UIKit
import SwiftUI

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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                WeekStrip()
                dayCard
                if !rows.isEmpty {
                    VStack(spacing: 10) {
                        ForEach(Array(rows.enumerated()), id: \.element.id) { i, p in
                            NavigationLink(value: p) { ExerciseRow(index: i + 1, planned: p, date: date) }
                                .buttonStyle(.plain)
                        }
                    }
                }
                Button { showAdd = true } label: { Label("Add exercise", systemImage: "plus") }
                    .buttonStyle(BigButtonStyle(filled: false))
                if let s = session, s.setCount > 0 {
                    if s.isFinished {
                        Label("Workout saved\(s.savedToHealth ? " to Apple Health" : "")", systemImage: "checkmark.seal.fill")
                            .font(.headline).foregroundStyle(Theme.good).frame(maxWidth: .infinity).padding(.vertical, 8)
                    } else {
                        Button {
                            finishing = true
                            Task {
                                await store.finishWorkout(on: date)
                                finishing = false
                                showSummary = store.session(on: date)
                            }
                        } label: { Text(finishing ? "Saving…" : "Finish workout") }
                            .buttonStyle(BigButtonStyle())
                            .disabled(finishing)
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 80)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Gym Week")
        .navigationDestination(for: PlannedExercise.self) { p in ExerciseLogView(planned: p, date: date) }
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
        .navigationDestination(item: $autoOpen) { p in ExerciseLogView(planned: p, date: date) }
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

    private var header: some View {
        let name = store.data.profile.name
        let hour = Calendar.current.component(.hour, from: Date())
        let hi = hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening"
        let streak = Coach.weekStreak(sessions: store.data.sessions)
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(name.isEmpty ? hi : "\(hi), \(name)").font(.subheadline).foregroundStyle(Theme.muted)
                Text(date.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.title3.weight(.bold))
            }
            Spacer()
            if streak > 0 {
                VStack(spacing: 0) {
                    Text("🔥 \(streak)").font(.title3.weight(.heavy))
                    Text(streak == 1 ? "week" : "weeks").font(.caption2).foregroundStyle(Theme.muted)
                }
                .accessibilityLabel("\(streak) week streak")
            }
        }
    }

    private var dayCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(plan.isRest && rows.isEmpty ? "Rest day" : plan.title)
                    .font(.system(size: 34, weight: .black, design: .rounded))
                Spacer()
                Button { showEdit = true } label: { Image(systemName: "slider.horizontal.3") }
                    .buttonStyle(.bordered).accessibilityLabel("Edit this day")
            }
            if plan.isRest && rows.isEmpty {
                Text("Recover, eat well and sleep. Tap Add exercise if you want to train anyway.").foregroundStyle(Theme.muted)
            } else {
                let done = session?.setCount ?? 0
                let planned = rows.reduce(0) { $0 + $1.sets }
                HStack(spacing: 18) {
                    stat("\(rows.count)", "exercises")
                    stat("\(done)/\(planned)", "sets")
                    stat("~\(max(15, planned * 3))", "min")
                }
                ProgressView(value: planned > 0 ? min(1, Double(done) / Double(planned)) : 0).tint(Theme.accent)
                if rows.count >= 3 {
                    Button { showOrder = true } label: { Label("Sort my workout", systemImage: "sparkles") }
                        .buttonStyle(.borderedProminent)
                }
            }
        }
        .card()
    }

    private func stat(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(v).font(.title3.weight(.heavy).monospacedDigit())
            Text(l).font(.caption).foregroundStyle(Theme.muted)
        }
    }
}

struct WeekStrip: View {
    @EnvironmentObject var store: Store

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<7, id: \.self) { i in
                let d = store.date(ofWeekday: i)
                let p = store.planDay(i)
                let done = (store.session(on: d)?.setCount ?? 0) > 0
                let sel = store.selectedDay == i
                let isToday = d.dayStart == Date().dayStart
                Button { store.selectedDay = i } label: {
                    VStack(spacing: 4) {
                        Text(dayNamesShort[i]).font(.caption2.weight(.bold)).foregroundStyle(sel ? .white : Theme.muted)
                        ZStack {
                            Circle().fill(done ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.card2))
                            if done { Image(systemName: "checkmark").font(.caption.weight(.black)) }
                            else { Text(p.isRest ? "–" : String(p.title.prefix(1))).font(.caption.weight(.bold)).foregroundStyle(Theme.muted) }
                        }
                        .frame(width: 36, height: 36)
                        .overlay(Circle().stroke(sel ? Theme.accent : .clear, lineWidth: 2.5).padding(-3))
                        Circle().fill(isToday ? Theme.accent : .clear).frame(width: 5, height: 5)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(dayNamesLong[i]), \(p.isRest ? "rest" : p.title)\(done ? ", done" : "")")
            }
        }
    }
}

struct ExerciseRow: View {
    @EnvironmentObject var store: Store
    let index: Int
    let planned: PlannedExercise
    let date: Date

    var body: some View {
        let info = ExerciseLibrary.shared.info(planned.name)
        let done = store.sets(for: planned.name, on: date).count
        let t = Coach.nextTarget(planned.name, plannedSets: planned.sets, repLo: planned.repLo, repHi: planned.repHi, on: date, sessions: store.data.sessions, unit: store.unit)
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(Theme.groupColor(info.group).opacity(0.18))
                Text("\(index)").font(.headline.weight(.heavy)).foregroundStyle(Theme.groupColor(info.group))
            }
            .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(planned.name).font(.headline)
                if let t {
                    Text("Target \(store.show(t.kg)) \(store.unit) × \(t.reps)").font(.subheadline).foregroundStyle(Theme.accent)
                } else {
                    Text("\(planned.sets) sets of \(planned.repLo)–\(planned.repHi)").font(.subheadline).foregroundStyle(Theme.muted)
                }
            }
            Spacer()
            HStack(spacing: 3) {
                ForEach(0..<max(planned.sets, done), id: \.self) { k in
                    Circle().fill(k < done ? Theme.accent : Color.white.opacity(0.15)).frame(width: 8, height: 8)
                }
            }
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
        }
        .card()
        .accessibilityElement(children: .combine)
    }
}

struct SessionSummary: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let session: Session

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Image(systemName: "flame.fill").font(.system(size: 56)).foregroundStyle(Theme.gradient)
                Text("Workout done").font(.largeTitle.weight(.black))
                HStack(spacing: 24) {
                    big("\(session.setCount)", "sets")
                    big(Units.formatBig(Units.display(session.volumeKg, unit: store.unit)), "\(store.unit) lifted")
                    big("\(Int((session.end ?? Date()).timeIntervalSince(session.start) / 60))", "min")
                }
                if session.savedToHealth {
                    Label("Saved to Apple Health", systemImage: "heart.fill").foregroundStyle(.pink)
                }
                List(session.exercises) { e in
                    HStack {
                        Text(e.name)
                        Spacer()
                        Text(e.sets.map { "\(store.show($0.kg))×\($0.reps)" }.joined(separator: "  ")).font(.caption.monospacedDigit()).foregroundStyle(Theme.muted)
                    }
                }
                .scrollContentBackground(.hidden)
                Button("Done") { dismiss() }.buttonStyle(BigButtonStyle()).padding(.horizontal)
            }
            .padding(.top, 30)
            .background(Theme.bg.ignoresSafeArea())
        }
    }

    private func big(_ v: String, _ l: String) -> some View {
        VStack { Text(v).font(.title.weight(.heavy)); Text(l).font(.caption).foregroundStyle(Theme.muted) }
    }
}
