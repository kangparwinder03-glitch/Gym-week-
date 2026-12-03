import SwiftUI
import UIKit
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
    private var color: Color { Theme.groupColor(info.group) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if let last = Coach.lastLog(planned.name, before: date, sessions: store.data.sessions) {
                        (Text("Last time ").font(.gw(16, .bold)) +
                         Text("(\(last.0.day.formatted(.dateTime.weekday(.abbreviated).day().month()))): ").font(.gw(16)) +
                         Text(last.1.sets.map { "\(store.show($0.kg)) \(store.unit) × \($0.reps)" }.joined(separator: ", ")).font(.gw(16)))
                            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card2))
                    }
                    targetBox
                    HStack {
                        (Text("\(sets.count) of \(planned.sets)").font(.gw(16, .bold)) + Text(" sets · \(planned.repLo)–\(planned.repHi) reps").font(.gw(16)).foregroundColor(Theme.muted))
                        Spacer()
                        if let b = Coach.bests(planned.name, sessions: store.data.sessions), b.e1rm > 0 {
                            Text("1RM ≈ \(store.show(b.e1rm)) \(store.unit)").font(.gwLabel(13)).tracking(1).foregroundStyle(Theme.gold)
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .overlay(Capsule().stroke(Theme.gold.opacity(0.7)))
                        }
                    }
                    if !sets.isEmpty { setChips }
                    logger
                }
                .card(tint: color)
                SegmentPills(options: ["History", "How to"], selection: $tab)
                if tab == 0 { ExerciseHistory(name: planned.name) } else { howTo }
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .gwScreen()
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: prime)
    }

    private var header: some View {
        HStack(spacing: 14) {
            ExerciseIcon(group: info.group, equipment: info.equipment, size: 60)
            VStack(alignment: .leading, spacing: 3) {
                Text(planned.name).font(.gwTitle(26)).textCase(Theme.female ? nil : .uppercase).lineLimit(2).minimumScaleFactor(0.7)
                Text("\(ExerciseLibrary.groupName(info.group)) · \(info.equipment.capitalized)").font(.gw(13, .semibold)).foregroundStyle(color)
            }
            Spacer()
            Button { tab = 1 } label: {
                HStack(spacing: 6) {
                    Image(systemName: "play.circle.fill").foregroundStyle(Theme.accent)
                    Text("How to").font(.gw(15, .semibold))
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .overlay(Capsule().stroke(Color.white.opacity(0.12)))
            }
            .buttonStyle(.plain)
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

    private var targetBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "scope").foregroundStyle(Theme.accent)
                Text(target == nil ? "FIRST TIME" : "TODAY'S TARGET").font(.gwButton(16)).tracking(1.2).foregroundStyle(Theme.muted)
                Spacer()
                if let t = target { Text("\(store.show(t.kg)) \(store.unit)").font(.gwTitle(26)) }
            }
            if let t = target {
                HStack(spacing: 8) {
                    ForEach(0..<planned.sets, id: \.self) { k in
                        let doneSet = k < sets.count ? sets[k] : nil
                        let hit = doneSet.map { $0.reps >= t.reps && Units.display($0.kg, unit: store.unit) >= Units.display(t.kg, unit: store.unit) - 0.01 } ?? false
                        Text(doneSet.map { "\($0.reps)" } ?? "\(t.reps)")
                            .font(.gwButton(20))
                            .strikethrough(doneSet != nil && hit)
                            .foregroundStyle(doneSet == nil ? Theme.ink : (hit ? Theme.good : Theme.muted))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.25)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(k == sets.count ? Theme.accent : Color.white.opacity(0.1), lineWidth: k == sets.count ? 2 : 1))
                    }
                }
                Text(t.why).font(.gw(15)).foregroundStyle(Theme.muted)
            } else {
                Text("Pick a weight you can lift \(planned.repLo)–\(planned.repHi) times with 1–2 reps left in the tank. From next time, Gym Week sets your target for you.")
                    .font(.gw(15)).foregroundStyle(Theme.muted)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.accent.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.accent.opacity(0.45)))
    }

    private var setChips: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let b = Coach.bests(planned.name, sessions: store.data.sessions) {
                Label("PB \(store.show(b.kg)) \(store.unit)", systemImage: "star.fill").font(.gw(15, .bold)).foregroundStyle(Theme.good)
            }
            FlowLayout(spacing: 8) {
                ForEach(Array(sets.enumerated()), id: \.element.id) { i, s in
                    HStack(spacing: 8) {
                        Text("\(i + 1)").font(.gw(13, .bold)).frame(width: 24, height: 24).background(Circle().fill(Color.white.opacity(0.1)))
                        Text("\(store.show(s.kg)) \(store.unit) × \(s.reps)").font(.gw(16, .semibold))
                        if s.fromWatch { Image(systemName: "applewatch").font(.gw(12)).foregroundStyle(Theme.muted) }
                    }
                    .padding(.leading, 6).padding(.trailing, 14).padding(.vertical, 7)
                    .background(Capsule().fill(i == 0 ? Theme.accent.opacity(0.14) : Color.white.opacity(0.04)))
                    .overlay(Capsule().stroke(i == 0 ? Theme.accent.opacity(0.6) : Color.white.opacity(0.1)))
                    .contextMenu {
                        Button(role: .destructive) { store.deleteSet(exercise: planned.name, setID: s.id, on: date) } label: { Label("Delete set", systemImage: "trash") }
                    }
                    .accessibilityAction(named: "Delete set") { store.deleteSet(exercise: planned.name, setID: s.id, on: date) }
                }
            }
            Text("Hold a set to delete it.").font(.gw(13)).foregroundStyle(Theme.muted)
        }
    }

    private var logger: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                stepper(value: Units.format(weight), label: store.unit, minus: { weight = max(0, weight - step) }, plus: { weight += step })
                stepper(value: "\(reps)", label: "reps", minus: { reps = max(1, reps - 1) }, plus: { reps += 1 })
            }
            HStack(spacing: 12) {
                if let last = sets.last {
                    Button {
                        weight = Units.display(last.kg, unit: store.unit); reps = last.reps; log()
                    } label: {
                        Label("\(store.show(last.kg))×\(last.reps)", systemImage: "arrow.counterclockwise").font(.gwButton(18))
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card2))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Repeat last set")
                }
                Button(action: log) { Text("Add set") }.buttonStyle(BigButtonStyle(height: 54))
            }
        }
    }

    private func log() {
        let kg = Units.toKg(weight, unit: store.unit)
        store.logSet(exercise: planned.name, kg: kg, reps: reps, on: date)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let n = sets.count
        let next = n >= planned.sets ? "Next exercise" : "\(planned.name), set \(n + 1)"
        if date.dayStart == Date().dayStart {
            timer.start(seconds: info.rest > 0 ? info.rest : store.data.profile.restSeconds, next: next)
        }
    }

    private func stepper(value: String, label: String, minus: @escaping () -> Void, plus: @escaping () -> Void) -> some View {
        HStack(spacing: 0) {
            Button(action: minus) { Image(systemName: "minus").font(.system(size: 18, weight: .bold)).frame(width: 46, height: 60) }
                .buttonStyle(.plain).accessibilityLabel("Less \(label)")
            VStack(spacing: -2) {
                Text(value).font(.gwNumber(28)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                Text(label.uppercased()).font(.gwLabel(10)).tracking(1).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(Color.black.opacity(0.25))
            Button(action: plus) { Image(systemName: "plus").font(.system(size: 18, weight: .bold)).frame(width: 46, height: 60) }
                .buttonStyle(.plain).accessibilityLabel("More \(label)")
        }
        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.inset))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.05)))
    }

    private var howTo: some View {
        VStack(alignment: .leading, spacing: 12) {
            if info.steps.isEmpty {
                Text("No how-to steps for this one yet.").foregroundStyle(Theme.muted)
            } else {
                ForEach(Array(info.steps.enumerated()), id: \.offset) { i, s in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(i + 1)").font(.gwButton(18)).foregroundStyle(.white)
                            .frame(width: 28, height: 28).background(Circle().fill(Theme.gradient))
                        Text(s).font(.gw(16))
                    }
                }
            }
            if !info.primary.isEmpty {
                Divider().overlay(Theme.line)
                (Text("Works: ").font(.gw(15, .bold)) + Text(info.primary.map(ExerciseLibrary.muscleName).joined(separator: ", ")).font(.gw(15)))
                if !info.secondary.isEmpty {
                    (Text("Helpers: ").font(.gw(15, .bold)) + Text(info.secondary.map(ExerciseLibrary.muscleName).joined(separator: ", ")).font(.gw(15))).foregroundStyle(Theme.muted)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

/// Two or more choices as orange pills, like the website's segmented switches.
struct SegmentPills: View {
    let options: [String]
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(options.enumerated()), id: \.offset) { i, o in
                Button { selection = i } label: {
                    Text(o.uppercased()).font(.gwButton(15)).tracking(0.8)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .foregroundStyle(selection == i ? Color.white : Theme.muted)
                        .background { if selection == i { Capsule().fill(Theme.gradient).shadow(color: Theme.accent.opacity(0.5), radius: 8, y: 3) } }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Capsule().fill(Theme.inset))
        .overlay(Capsule().stroke(Color.white.opacity(0.06)))
    }
}

/// Lays chips out in rows that wrap.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 360
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, widest: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > 0 && x + sz.width > maxW { x = 0; y += rowH + spacing; rowH = 0 }
            x += sz.width + spacing; rowH = max(rowH, sz.height); widest = max(widest, x)
        }
        return CGSize(width: min(maxW, widest), height: y + rowH)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > bounds.minX && x + sz.width > bounds.maxX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing; rowH = max(rowH, sz.height)
        }
    }
}

/// Best estimated max over time for one exercise.
struct ExerciseHistory: View {
    @EnvironmentObject var store: Store
    let name: String

    var body: some View {
        let points: [(Date, Double)] = store.data.sessions
            .compactMap { s in
                guard let e = s.exercises.first(where: { $0.name == name }), !e.sets.isEmpty else { return nil }
                let best = e.sets.map { Coach.e1rm($0.kg, $0.reps) }.max() ?? 0
                return (s.day, Units.display(best, unit: store.unit))
            }
            .sorted { $0.0 < $1.0 }
        VStack(alignment: .leading, spacing: 12) {
            GWLabel("Estimated max")
            if points.count < 2 {
                Text(points.isEmpty ? "Log this exercise to start your graph." : "One more session and your graph appears.")
                    .font(.gw(15)).foregroundStyle(Theme.muted)
            } else {
                Chart {
                    ForEach(points, id: \.0) { p in
                        AreaMark(x: .value("Date", p.0), y: .value("Max", p.1))
                            .foregroundStyle(LinearGradient(colors: [Theme.accent.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom))
                            .interpolationMethod(.catmullRom)
                        LineMark(x: .value("Date", p.0), y: .value("Max", p.1)).interpolationMethod(.catmullRom).foregroundStyle(Theme.accent)
                            .lineStyle(StrokeStyle(lineWidth: 3))
                        PointMark(x: .value("Date", p.0), y: .value("Max", p.1)).foregroundStyle(Theme.accent)
                    }
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 180)
                if let b = Coach.bests(name, sessions: store.data.sessions) {
                    HStack(spacing: 24) {
                        VStack(alignment: .leading) { Text("\(store.show(b.kg)) \(store.unit)").font(.gwNumber(22)); GWLabel("Heaviest") }
                        VStack(alignment: .leading) { Text("\(store.show(b.e1rm)) \(store.unit)").font(.gwNumber(22)); GWLabel("Estimated 1-rep max") }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}
