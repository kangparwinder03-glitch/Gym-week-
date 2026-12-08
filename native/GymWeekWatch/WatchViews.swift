import SwiftUI
import WatchKit

// MARK: - Style B · Big and bold
// One huge thing per screen. Today fills with the workout's colour; resting turns the screen red;
// a PB or a finished workout gets its own full screen.

enum WStyle {
    static let red = Color(red: 1, green: 0.239, blue: 0.239)
    static let redDeep = Color(red: 0.85, green: 0.078, blue: 0.165)
    static let gold = Color(red: 1, green: 0.83, blue: 0.23)
    static let muted = Color(red: 0.553, green: 0.553, blue: 0.588)
    static func hex(_ h: String?) -> Color {
        guard let h, let v = UInt32(h.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) else { return gold }
        return Color(red: Double((v >> 16) & 0xff) / 255, green: Double((v >> 8) & 0xff) / 255, blue: Double(v & 0xff) / 255)
    }
    /// Dark text on light workout colours, white on dark ones.
    static func ink(on h: String?) -> Color {
        guard let h, let v = UInt32(h.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) else { return .black }
        let l = 0.299 * Double((v >> 16) & 0xff) + 0.587 * Double((v >> 8) & 0xff) + 0.114 * Double(v & 0xff)
        return l > 150 ? Color(white: 0.07) : .white
    }
}

extension Font {
    static func anton(_ s: CGFloat) -> Font { .custom("Anton-Regular", size: s) }
    static func cond(_ s: CGFloat) -> Font { .custom("BarlowCondensed-Bold", size: s) }
    static func condItalic(_ s: CGFloat) -> Font { .custom("BarlowCondensed-BlackItalic", size: s) }
    static func barlow(_ s: CGFloat) -> Font { .custom("Barlow-SemiBold", size: s) }
}

struct WatchTodayView: View {
    @EnvironmentObject var model: WatchModel
    @EnvironmentObject var workout: WorkoutManager
    @State private var open: WatchExercise?

    var body: some View {
        Group {
            if let t = model.today {
                ScrollView {
                    VStack(spacing: 8) {
                        hero(t)
                        if !t.isRest {
                            ForEach(t.exercises) { e in
                                Button { open = e } label: { row(e, color: WStyle.hex(t.color)) }.buttonStyle(.plain)
                            }
                            workoutButton
                        }
                    }
                }
                .navigationDestination(item: $open) { e in WatchSetView(exercise: e) }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("GYM WEEK").font(.condItalic(24)).foregroundStyle(WStyle.red)
                    Text("Open Gym Week on your iPhone").font(.barlow(15))
                    Text("Today's workout appears here once your iPhone has sent it.").font(.barlow(12)).foregroundStyle(WStyle.muted)
                    Button("Try again") { model.refresh() }.tint(WStyle.red)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            let u = UserDefaults.standard
            if u.string(forKey: "watchScreen") == "log" {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { if let e = model.today?.exercises.first { open = e } }
            }
        }
    }

    private func hero(_ t: WatchToday) -> some View {
        let c = WStyle.hex(t.color), ink = WStyle.ink(on: t.color)
        let done = t.exercises.reduce(0) { $0 + $1.setsDone }, planned = t.exercises.reduce(0) { $0 + $1.setsPlanned }
        let finished = planned > 0 && done >= planned
        let next = t.exercises.first { $0.setsDone < $0.setsPlanned }
        return VStack(alignment: .leading, spacing: 2) {
            Text(Date().formatted(.dateTime.weekday(.wide)).uppercased()).font(.cond(13)).tracking(1.4)
            Text(finished ? "DONE!" : t.dayTitle.uppercased())
                .font(.anton(t.dayTitle.count > 10 ? 34 : 42)).lineLimit(2).minimumScaleFactor(0.6)
                .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.14, d: 1, tx: 6, ty: 0))
            Text(t.isRest ? "Rest day. Recover well." : finished ? "\(done) sets. Great work." : "\(t.exercises.count) exercises · \(done)/\(planned) sets")
                .font(.barlow(13))
            if let n = next, !t.isRest {
                Button { open = n } label: {
                    Text(done == 0 ? "GO" : "NEXT").font(.anton(19)).tracking(1)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .foregroundStyle(c)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color(white: 0.07)))
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
            }
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 20).fill(finished ? WStyle.gold : c))
    }

    private func row(_ e: WatchExercise, color: Color) -> some View {
        let done = e.setsDone >= e.setsPlanned
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(e.name.uppercased()).font(.condItalic(16)).lineLimit(2)
                Spacer(minLength: 2)
                Text("\(e.setsDone)/\(e.setsPlanned)").font(.anton(17)).foregroundStyle(done ? color : WStyle.muted)
            }
            if let kg = e.targetKg, !done {
                Text("\(Units.format(Units.display(kg, unit: model.unit))) \(model.unit) × \(e.targetReps ?? 0)").font(.barlow(12)).foregroundStyle(WStyle.muted)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(white: 0.1)))
        .overlay(alignment: .leading) { if !done { Capsule().fill(color).frame(width: 3).padding(.vertical, 8) } }
        .opacity(done ? 0.6 : 1)
    }

    private var workoutButton: some View {
        Button {
            if workout.running { workout.end() } else { workout.start() }
        } label: {
            HStack {
                Image(systemName: workout.running ? "stop.fill" : "heart.fill")
                Text(workout.running ? "♥ \(Int(workout.heartRate)) · \(Int(workout.calories)) kcal" : "Track heart rate").font(.barlow(13))
            }
            .frame(maxWidth: .infinity, minHeight: 36)
        }
        .tint(workout.running ? .gray : WStyle.red)
    }
}

/// Resting: the whole screen goes red and fills darker from the top as the time runs down.
struct RestScreen: View {
    @EnvironmentObject var model: WatchModel
    @EnvironmentObject var workout: WorkoutManager
    let end: Date
    let total: TimeInterval

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let left = max(0, end.timeIntervalSince(ctx.date))
            let gone = total > 0 ? 1 - left / total : 1
            GeometryReader { g in
                ZStack(alignment: .top) {
                    WStyle.red
                    Rectangle().fill(WStyle.redDeep).frame(height: g.size.height * gone)
                    VStack(spacing: 0) {
                        Text("REST").font(.cond(15)).tracking(3)
                        Text(String(format: "%d:%02d", Int(left) / 60, Int(left) % 60)).font(.anton(66)).monospacedDigit().minimumScaleFactor(0.6)
                        if !model.restNext.isEmpty { Text("Next: \(model.restNext)").font(.barlow(13)).lineLimit(1).opacity(0.92) }
                        if workout.running { Text("♥ \(Int(workout.heartRate)) bpm").font(.barlow(12)).opacity(0.85).padding(.top, 2) }
                        HStack(spacing: 8) {
                            Button("+15") { model.addRest(15) }.font(.anton(15))
                            Button("Skip") { model.stopRest() }.font(.anton(15))
                        }
                        .buttonStyle(.bordered).tint(.white)
                        .padding(.top, 8)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .ignoresSafeArea()
            .onChange(of: left <= 0) { _, done in
                if done { WKInterfaceDevice.current().play(.notification); model.stopRest() }
            }
        }
    }
}

/// A new personal best: its own big screen.
struct PBScreen: View {
    let pb: WatchModel.PB
    var close: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("PB!").font(.anton(68)).foregroundStyle(WStyle.gold)
                .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.14, d: 1, tx: 8, ty: 0))
            Text(pb.exercise.uppercased()).font(.condItalic(20)).lineLimit(2)
            Text(pb.text).font(.anton(28))
            Spacer(minLength: 4)
            Text(pb.detail).font(.cond(13)).tracking(1.2).foregroundStyle(WStyle.gold)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(white: 0.07).ignoresSafeArea())
        .onTapGesture(perform: close)
    }
}

/// Log a set: weight huge, reps under it, turn the Digital Crown, tap the other number to switch, LOG IT along the bottom.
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
    private var color: Color { WStyle.hex(model.today?.color) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(exercise.name.uppercased()) · SET \(min(live.setsDone + 1, max(live.setsPlanned, live.setsDone + 1)))/\(live.setsPlanned)")
                .font(.cond(13)).tracking(1).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
            Group {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(Units.format(weight)).font(.anton(56)).minimumScaleFactor(0.5).lineLimit(1)
                    Text(model.unit.uppercased()).font(.anton(16)).foregroundStyle(WStyle.muted)
                }
                .opacity(editingReps ? 0.45 : 1)
                .onTapGesture { editingReps = false }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("×").font(.anton(26)).foregroundStyle(WStyle.muted)
                    Text("\(Int(reps))").font(.anton(30))
                    Text(editingReps ? "← crown" : "tap for reps").font(.barlow(11)).foregroundStyle(WStyle.muted).padding(.leading, 4)
                }
                .opacity(editingReps ? 1 : 0.7)
                .onTapGesture { editingReps = true }
            }
            .focusable()
            .digitalCrownRotation(editingReps ? $reps : $weight,
                                  from: editingReps ? 1 : 0, through: editingReps ? 50 : 500,
                                  by: editingReps ? 1 : step, sensitivity: .medium, isContinuous: false, isHapticFeedbackEnabled: true)
            Spacer(minLength: 4)
            Button {
                model.logSet(exercise: exercise.name, kg: Units.toKg(weight, unit: model.unit), reps: Int(reps))
                dismiss()
            } label: {
                Text("LOG IT").font(.anton(22)).tracking(1.5).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(LinearGradient(colors: [WStyle.red, WStyle.redDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, -12)
        }
        .padding(.horizontal, 12).padding(.top, 4)
        .ignoresSafeArea(edges: .bottom)
        .toolbar(.visible, for: .navigationBar)
        .onAppear {
            guard !primed else { return }
            primed = true
            if let kg = exercise.targetKg { weight = (Units.display(kg, unit: model.unit) * 2).rounded() / 2 }
            if let r = exercise.targetReps { reps = Double(r) }
        }
    }
}
