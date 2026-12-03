import SwiftUI
import WatchKit

private let red = Color(red: 1, green: 0.23, blue: 0.23)

struct WatchTodayView: View {
    @EnvironmentObject var model: WatchModel
    @EnvironmentObject var workout: WorkoutManager

    var body: some View {
        List {
            if let t = model.today {
                Section {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t.dayTitle).font(.title3.weight(.heavy))
                        let done = t.exercises.reduce(0) { $0 + $1.setsDone }, planned = t.exercises.reduce(0) { $0 + $1.setsPlanned }
                        if !t.isRest { Text("\(done)/\(planned) sets").font(.footnote).foregroundStyle(.secondary) }
                    }
                    .listRowBackground(Color.clear)
                    if let end = model.restEnds, end > Date() {
                        RestRing(end: end, total: model.restTotal)
                    }
                    if !t.isRest {
                        workoutButton
                    }
                }
                if t.isRest {
                    Text("Rest day. Recover well.").foregroundStyle(.secondary)
                } else {
                    ForEach(t.exercises) { e in
                        NavigationLink(value: e) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.name).font(.headline).lineLimit(2)
                                HStack(spacing: 3) {
                                    ForEach(0..<max(e.setsPlanned, e.setsDone), id: \.self) { k in
                                        Circle().fill(k < e.setsDone ? red : Color.white.opacity(0.2)).frame(width: 6, height: 6)
                                    }
                                }
                            }
                        }
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Open Gym Week on your iPhone").font(.headline)
                    Text("Today's workout appears here once your iPhone has sent it.").font(.footnote).foregroundStyle(.secondary)
                    Button("Try again") { model.refresh() }
                }
            }
        }
        .navigationTitle("Gym Week")
        .navigationDestination(for: WatchExercise.self) { e in WatchSetView(exercise: e) }
    }

    private var workoutButton: some View {
        Button {
            if workout.running { workout.end() } else { workout.start() }
        } label: {
            HStack {
                Image(systemName: workout.running ? "stop.fill" : "play.fill")
                if workout.running {
                    Text("\(Int(workout.heartRate)) bpm · \(Int(workout.calories)) kcal").font(.footnote.monospacedDigit())
                } else {
                    Text("Start workout")
                }
            }
        }
        .tint(workout.running ? .gray : red)
    }
}

struct RestRing: View {
    let end: Date
    let total: TimeInterval
    @EnvironmentObject var model: WatchModel

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let left = max(0, end.timeIntervalSince(ctx.date))
            HStack {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.15), lineWidth: 4)
                    Circle().trim(from: 0, to: total > 0 ? 1 - left / total : 0).stroke(red, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
                }
                .frame(width: 30, height: 30)
                Text(String(format: "%d:%02d", Int(left) / 60, Int(left) % 60)).font(.title3.monospacedDigit().weight(.bold))
                Spacer()
                Button { model.stopRest() } label: { Image(systemName: "xmark") }.buttonStyle(.plain)
            }
            .onChange(of: left <= 0) { _, done in
                if done { WKInterfaceDevice.current().play(.notification); model.stopRest() }
            }
        }
    }
}

/// Log a set with the Digital Crown: turn for weight, tap to switch to reps.
struct WatchSetView: View {
    @EnvironmentObject var model: WatchModel
    @Environment(\.dismiss) var dismiss
    let exercise: WatchExercise
    @State private var weight: Double = 20
    @State private var reps: Double = 10
    @State private var editingReps = false
    @State private var primed = false

    private var live: WatchExercise { model.today?.exercises.first { $0.name == exercise.name } ?? exercise }
    private var step: Double { model.unit == "lb" ? 5 : 2.5 }

    var body: some View {
        VStack(spacing: 6) {
            Text("Set \(live.setsDone + 1) of \(live.setsPlanned)").font(.footnote).foregroundStyle(.secondary)
            HStack(spacing: 8) {
                valueBox(Units.format(weight), model.unit, active: !editingReps).onTapGesture { editingReps = false }
                valueBox("\(Int(reps))", "reps", active: editingReps).onTapGesture { editingReps = true }
            }
            .focusable()
            .digitalCrownRotation(editingReps ? $reps : $weight,
                                  from: editingReps ? 1 : 0, through: editingReps ? 50 : 500,
                                  by: editingReps ? 1 : step, sensitivity: .medium, isContinuous: false, isHapticFeedbackEnabled: true)
            Button {
                model.logSet(exercise: exercise.name, kg: Units.toKg(weight, unit: model.unit), reps: Int(reps))
                dismiss()
            } label: { Text("Log set").font(.headline) }
                .tint(red)
            if !exercise.lastSummary.isEmpty {
                Text("Last: \(exercise.lastSummary)").font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .navigationTitle(exercise.name)
        .onAppear {
            guard !primed else { return }
            primed = true
            if let kg = exercise.targetKg { weight = (Units.display(kg, unit: model.unit) * 2).rounded() / 2 }
            if let r = exercise.targetReps { reps = Double(r) }
        }
    }

    private func valueBox(_ v: String, _ l: String, active: Bool) -> some View {
        VStack(spacing: 0) {
            Text(v).font(.system(size: 30, weight: .heavy, design: .rounded).monospacedDigit()).minimumScaleFactor(0.5).lineLimit(1)
            Text(l).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 10).stroke(active ? red : Color.white.opacity(0.2), lineWidth: active ? 2 : 1))
    }
}
