import UIKit
import SwiftUI
import Charts

struct ExerciseLogView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var timer: RestTimer
    let planned: PlannedExercise
    let date: Date

    @State private var weight: Double = 20      // in the display unit
    @State private var reps: Int = 10
    @State private var primed = false
    @State private var tab = 0

    private var info: LibraryExercise { ExerciseLibrary.shared.info(planned.name) }
    private var sets: [LoggedSet] { store.sets(for: planned.name, on: date) }
    private var target: Coach.Target? {
        Coach.nextTarget(planned.name, plannedSets: planned.sets, repLo: planned.repLo, repHi: planned.repHi, on: date, sessions: store.data.sessions, unit: store.unit)
    }
    private var step: Double {
        if store.unit == "lb" { return info.increment >= 5 ? 10 : 5 }
        return info.increment > 0 ? info.increment : 2.5
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    Text(ExerciseLibrary.groupName(info.group).uppercased()).font(.caption.weight(.heavy)).tracking(1.5)
                        .foregroundStyle(Theme.groupColor(info.group))
                    Text("· \(info.equipment.capitalized) · \(planned.sets) × \(planned.repLo)–\(planned.repHi)").font(.caption).foregroundStyle(Theme.muted)
                }
                targetCard
                logger
                if !sets.isEmpty { todaySets }
                Picker("", selection: $tab) {
                    Text("History").tag(0)
                    Text("How to").tag(1)
                }
                .pickerStyle(.segmented)
                if tab == 0 { ExerciseHistory(name: planned.name) } else { howTo }
            }
            .padding(16)
            .padding(.bottom, 90)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle(planned.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: prime)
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

    private var targetCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let t = target {
                Text("TODAY'S TARGET").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.accent)
                Text("\(store.show(t.kg)) \(store.unit) × \(t.reps)").font(.system(size: 36, weight: .black, design: .rounded))
                Text(t.why).font(.subheadline).foregroundStyle(Theme.muted)
                if let last = Coach.lastLog(planned.name, before: date, sessions: store.data.sessions) {
                    Text("Last time (\(last.0.day.formatted(.dateTime.day().month()))): " + last.1.sets.map { "\(store.show($0.kg))×\($0.reps)" }.joined(separator: ", "))
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            } else {
                Text("FIRST TIME").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.accent)
                Text("Pick a weight you can lift \(planned.repLo)–\(planned.repHi) times with 1–2 reps left in the tank.")
                    .font(.subheadline)
                Text("From next time, Gym Week sets your target for you.").font(.caption).foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var logger: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                stepper(label: store.unit, value: Units.format(weight),
                        minus: { weight = max(0, weight - step) }, plus: { weight += step })
                stepper(label: "reps", value: "\(reps)",
                        minus: { reps = max(1, reps - 1) }, plus: { reps += 1 })
            }
            Button {
                let kg = Units.toKg(weight, unit: store.unit)
                store.logSet(exercise: planned.name, kg: kg, reps: reps, on: date)
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                let n = sets.count
                let next = n >= planned.sets ? "Next exercise" : "\(planned.name), set \(n + 1)"
                if date.dayStart == Date().dayStart {
                    timer.start(seconds: info.rest > 0 ? info.rest : store.data.profile.restSeconds, next: next)
                }
            } label: { Text("Log set \(sets.count + 1)") }
                .buttonStyle(BigButtonStyle())
        }
        .card()
    }

    private func stepper(label: String, value: String, minus: @escaping () -> Void, plus: @escaping () -> Void) -> some View {
        VStack(spacing: 6) {
            Text(value).font(.system(size: 40, weight: .black, design: .rounded).monospacedDigit()).minimumScaleFactor(0.6).lineLimit(1)
            Text(label.uppercased()).font(.caption2.weight(.bold)).foregroundStyle(Theme.muted)
            HStack {
                Button(action: minus) { Image(systemName: "minus").frame(maxWidth: .infinity, minHeight: 36) }
                Button(action: plus) { Image(systemName: "plus").frame(maxWidth: .infinity, minHeight: 36) }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(Theme.card2, in: RoundedRectangle(cornerRadius: 16))
    }

    private var todaySets: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("TODAY").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.muted)
            ForEach(Array(sets.enumerated()), id: \.element.id) { i, s in
                HStack {
                    Text("Set \(i + 1)").foregroundStyle(Theme.muted)
                    if s.fromWatch { Image(systemName: "applewatch").foregroundStyle(Theme.muted) }
                    Spacer()
                    Text("\(store.show(s.kg)) \(store.unit) × \(s.reps)").font(.headline.monospacedDigit())
                    Button(role: .destructive) { store.deleteSet(exercise: planned.name, setID: s.id, on: date) } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Delete set \(i + 1)")
                }
                .padding(.vertical, 4)
            }
        }
        .card()
    }

    private var howTo: some View {
        VStack(alignment: .leading, spacing: 12) {
            if info.steps.isEmpty {
                Text("No how-to steps for this one yet.").foregroundStyle(Theme.muted)
            } else {
                ForEach(Array(info.steps.enumerated()), id: \.offset) { i, s in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(i + 1)").font(.headline.weight(.heavy)).foregroundStyle(Theme.accent).frame(width: 22)
                        Text(s)
                    }
                }
            }
            if !info.primary.isEmpty {
                Divider()
                Text("Works: " + info.primary.map(ExerciseLibrary.muscleName).joined(separator: ", ")).font(.subheadline.weight(.semibold))
                if !info.secondary.isEmpty {
                    Text("Helpers: " + info.secondary.map(ExerciseLibrary.muscleName).joined(separator: ", ")).font(.subheadline).foregroundStyle(Theme.muted)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

/// Best estimated max over time for one exercise.
struct ExerciseHistory: View {
    @EnvironmentObject var store: Store
    let name: String

    var body: some View {
        let points: [(Date, Double, Double)] = store.data.sessions
            .compactMap { s in
                guard let e = s.exercises.first(where: { $0.name == name }), !e.sets.isEmpty else { return nil }
                let best = e.sets.map { Coach.e1rm($0.kg, $0.reps) }.max() ?? 0
                let top = e.sets.map(\.kg).max() ?? 0
                return (s.day, Units.display(best, unit: store.unit), Units.display(top, unit: store.unit))
            }
            .sorted { $0.0 < $1.0 }
        VStack(alignment: .leading, spacing: 10) {
            if points.count < 2 {
                Text(points.isEmpty ? "Log this exercise to start your graph." : "One more session and your graph appears.")
                    .foregroundStyle(Theme.muted)
            } else {
                Text("ESTIMATED MAX").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.muted)
                Chart {
                    ForEach(points, id: \.0) { p in
                        LineMark(x: .value("Date", p.0), y: .value("Max", p.1)).interpolationMethod(.catmullRom).foregroundStyle(Theme.accent)
                        PointMark(x: .value("Date", p.0), y: .value("Max", p.1)).foregroundStyle(Theme.accent)
                    }
                }
                .frame(height: 180)
                if let b = Coach.bests(name, sessions: store.data.sessions) {
                    HStack(spacing: 24) {
                        VStack(alignment: .leading) { Text("\(store.show(b.kg)) \(store.unit)").font(.headline); Text("heaviest").font(.caption).foregroundStyle(Theme.muted) }
                        VStack(alignment: .leading) { Text("\(store.show(b.e1rm)) \(store.unit)").font(.headline); Text("estimated 1-rep max").font(.caption).foregroundStyle(Theme.muted) }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}
