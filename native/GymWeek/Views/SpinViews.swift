import SwiftUI
import UIKit

// MARK: - Daily spin: a slot machine that changes up today's workout for bonus XP (same challenges as the website)

struct SpinEntry: Codable, Hashable {
    var id: String
    var at: Date
    var done: Bool? = nil
}

enum Spin {
    struct Challenge: Identifiable {
        let id: String, emoji: String, short: String, name: String, detail: String, xp: Int
    }

    static let all: [Challenge] = [
        Challenge(id: "same", emoji: "🙂", short: "Same", name: "Same as usual", detail: "Your normal workout. Finish your sets on 3 exercises.", xp: 1000),
        Challenge(id: "half", emoji: "🪶", short: "½ kg, 2× reps", name: "Half weight, double reps", detail: "Half your usual weight for double the reps, on every set.", xp: 2500),
        Challenge(id: "heavy", emoji: "🏋️", short: "Go heavy", name: "Go heavy: +25% weight, half reps", detail: "About 25% heavier for half the reps, for 2 sets.", xp: 3000),
        Challenge(id: "more", emoji: "➕", short: "+50% reps", name: "Same weight, 50% more reps", detail: "Your usual weight for 50% more reps on your first set.", xp: 3000),
        Challenge(id: "extra", emoji: "🔁", short: "+1 set", name: "One extra set", detail: "Add one extra set to each exercise.", xp: 2500),
        Challenge(id: "double", emoji: "✖️", short: "Double sets", name: "Double sets on exercise 1", detail: "Twice the usual sets on your first exercise.", xp: 3000),
        Challenge(id: "slow", emoji: "🐢", short: "Slow reps", name: "Slow reps: 3 seconds down", detail: "Take 3 seconds to lower every rep. Finish your sets on 3 exercises.", xp: 2000),
        Challenge(id: "drop", emoji: "📉", short: "Drop set", name: "Finish with a drop set", detail: "After your last set, drop about 30% and do as many reps as you can.", xp: 2500)
    ]
    static func byId(_ id: String) -> Challenge? { all.first { $0.id == id } }

    static func key(_ d: Date) -> String { d.formatted(.iso8601.year().month().day()) }

    /// Your top set from the last session before today.
    static func base(_ name: String, data: AppData, before day: Date) -> LoggedSet? {
        let s = data.sessions.filter { $0.day < day.dayStart }.sorted { $0.day < $1.day }
            .last { $0.exercises.contains { $0.name == name && !$0.sets.isEmpty } }
        return s?.exercises.first { $0.name == name }?.sets.max { ($0.kg, $0.reps) < ($1.kg, $1.reps) }
    }

    /// What today's challenge asks of one exercise.
    static func target(_ c: Challenge, _ p: PlannedExercise, index: Int, data: AppData, unit: String) -> String? {
        let b = base(p.name, data: data, before: Date())
        let inc = max(ExerciseLibrary.shared.info(p.name).increment, 1)
        let round: (Double) -> Double = { ($0 / inc).rounded() * inc }
        let show: (Double) -> String = { "\(Units.format(Units.display($0, unit: unit))) \(unit)" }
        if b == nil && ["half", "heavy", "more"].contains(c.id) { return "No earlier session yet, so just do your normal sets" }
        switch c.id {
        case "half": return b.map { "\(show(round(max(inc, $0.kg / 2)))) × \($0.reps * 2) for all \(p.sets) sets" }
        case "heavy": return b.map { "\(show(max(round($0.kg * 1.25), $0.kg + inc))) × \(max(2, Int((Double($0.reps) / 2).rounded(.up)))) for 2 sets" }
        case "more": return b.map { "\(show($0.kg)) × \(Int((Double($0.reps) * 1.5).rounded(.up))) on your first set" }
        case "extra": return "\(p.sets + 1) sets today instead of \(p.sets)"
        case "double": return index == 0 ? "\(p.sets * 2) sets today instead of \(p.sets)" : nil
        case "slow": return "3 seconds on the way down, every rep"
        case "drop": return b.map { "Last set: drop to about \(show(round($0.kg * 0.7))) and rep out" } ?? "Last set: drop about 30% and rep out"
        default: return nil
        }
    }

    /// How far through today's challenge you are: (done, needed).
    static func progress(_ c: Challenge, entry: SpinEntry, data: AppData) -> (Int, Int) {
        let today = Date()
        let plan = data.plan.first { $0.id == today.weekdayIndex }?.exercises ?? []
        let session = data.sessions.first { $0.day == today.dayStart }
        let since: (String) -> [LoggedSet] = { n in session?.exercises.first { $0.name == n }?.sets.filter { $0.at >= entry.at } ?? [] }
        switch c.id {
        case "extra":
            let n = plan.filter { since($0.name).count >= $0.sets + 1 }.count
            return (n, max(1, plan.count))
        case "double":
            guard let first = plan.first else { return (0, 1) }
            return (min(since(first.name).count, first.sets * 2), first.sets * 2)
        case "half", "heavy", "more":
            let n = plan.filter { p in
                let sets = since(p.name)
                guard let b = base(p.name, data: data, before: today) else { return sets.count >= p.sets }
                switch c.id {
                case "half": return sets.filter { $0.reps >= b.reps * 2 }.count >= p.sets
                case "heavy": return sets.filter { $0.kg >= b.kg * 1.2 }.count >= 2
                default: return (sets.first?.reps ?? 0) >= Int((Double(b.reps) * 1.5).rounded(.up))
                }
            }.count
            return (min(n, 3), 3)
        case "drop":
            let n = plan.filter { p in let s = since(p.name); return s.count > p.sets && (s.last?.kg ?? 0) <= (s.dropLast().map(\.kg).max() ?? 0) * 0.85 }.count
            return (min(n, 3), 3)
        default:
            let n = plan.filter { since($0.name).count >= $0.sets }.count
            return (min(n, 3), 3)
        }
    }

    static func isDone(_ e: SpinEntry, data: AppData) -> Bool {
        guard let c = byId(e.id) else { return false }
        let p = progress(c, entry: e, data: data)
        return p.0 >= p.1
    }
}

extension Store {
    var todaySpin: SpinEntry? { arenaState.spins?[Spin.key(Date())] }

    func spinToday() -> Spin.Challenge {
        let c = Spin.all.randomElement()!
        var a = arenaState
        var sp = a.spins ?? [:]
        sp[Spin.key(Date())] = SpinEntry(id: c.id, at: Date())
        a.spins = sp
        data.arena = a
        return c
    }
}

/// The banner under the week strip.
struct SpinBanner: View {
    @EnvironmentObject var store: Store
    @State private var open = false

    var body: some View {
        let s = Theme.skin
        let today = store.planDay(Date().weekdayIndex)
        if !today.isRest && !today.exercises.isEmpty {
            let entry = store.todaySpin
            let c = entry.flatMap { Spin.byId($0.id) }
            let prog = (entry != nil && c != nil) ? Spin.progress(c!, entry: entry!, data: store.data) : (0, 0)
            let done = c != nil && prog.0 >= prog.1
            let shape = RoundedRectangle(cornerRadius: min(14, s.cardRadius), style: .continuous)
            Button { open = true } label: {
                HStack(spacing: 14) {
                    Text(c?.emoji ?? "🎰").font(.system(size: 34))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(c == nil ? "Spin today's challenge" : done ? "Challenge complete" : c!.name)
                            .font(.gwTitle(18)).gwTitleCase().foregroundStyle(s.ink).lineLimit(1).minimumScaleFactor(0.7)
                        Text(c == nil ? "Change up today's workout for bonus XP"
                             : done ? "+\(Units.formatBig(Double(c!.xp))) XP earned" : "\(prog.0) of \(prog.1) done · +\(Units.formatBig(Double(c!.xp))) XP")
                            .font(.gw(14.5)).foregroundStyle(done ? Theme.good : s.muted)
                    }
                    Spacer()
                    Image(systemName: done ? "checkmark.seal.fill" : "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(done ? Theme.good : s.muted)
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
                .background {
                    ZStack {
                        if let h = s.hardShadow { shape.fill(h).offset(x: 5, y: 5) }
                        shape.fill(s.isLight ? AnyShapeStyle(s.card) : AnyShapeStyle(LinearGradient(colors: [s.hot.opacity(0.22), s.card2], startPoint: .topLeading, endPoint: .bottomTrailing)))
                    }
                }
                .overlay(shape.stroke(s.isLight || s.hardShadow != nil ? s.cardBorder : s.hot.opacity(0.5), lineWidth: max(1, s.cardBorderWidth)))
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $open) { SpinSheet().presentationDetents([.medium, .large]) }
        }
    }
}

struct SpinSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var reels = ["🎰", "🎰", "🎰"]
    @State private var spinning = false
    @State private var landed: Spin.Challenge?

    var body: some View {
        let entry = store.todaySpin
        let c = landed ?? entry.flatMap { Spin.byId($0.id) }
        ScrollView {
            VStack(spacing: 18) {
                Text("Today's challenge").font(.gwDisplay(30)).gwDayCase().modifier(Lean())
                HStack(spacing: 10) {
                    ForEach(0..<3, id: \.self) { i in
                        Text(c != nil && !spinning ? c!.emoji : reels[i]).font(.system(size: 46))
                            .frame(width: 80, height: 90)
                            .background(RoundedRectangle(cornerRadius: min(16, Theme.skin.cardRadius)).fill(Theme.inset))
                            .overlay(RoundedRectangle(cornerRadius: min(16, Theme.skin.cardRadius)).stroke(Theme.skin.accent.opacity(0.5), lineWidth: 2))
                    }
                }
                if let c, !spinning {
                    VStack(spacing: 8) {
                        Text(c.name).font(.gwTitle(22)).gwTitleCase().multilineTextAlignment(.center)
                        Text(c.detail).font(.gw(15)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                        Text("+\(Units.formatBig(Double(c.xp))) XP when you finish it").font(.gw(15, .bold)).foregroundStyle(Theme.skin.labelColor)
                        if let e = store.todaySpin {
                            let p = Spin.progress(c, entry: e, data: store.data)
                            Text(p.0 >= p.1 ? "✓ Done" : "\(p.0) of \(p.1) done so far").font(.gw(14, .semibold)).foregroundStyle(p.0 >= p.1 ? Theme.good : Theme.muted)
                        }
                        Text("Your exercise cards show what it means for each lift.").font(.gw(13)).foregroundStyle(Theme.muted)
                    }
                    .padding(.horizontal)
                    Button("Got it") { dismiss() }.buttonStyle(BigButtonStyle())
                } else {
                    Text("One spin a day. Land a challenge, finish it in today's workout, earn bonus XP.").font(.gw(15)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    Button(spinning ? "Spinning…" : "Spin") { spin() }.buttonStyle(BigButtonStyle(hot: true)).disabled(spinning)
                }
            }
            .padding(22)
        }
        .gwScreen()
    }

    private func spin() {
        spinning = true
        let emojis = Spin.all.map(\.emoji)
        let gen = UIImpactFeedbackGenerator(style: .light)
        for k in 0..<16 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(k) * 0.09) {
                reels = (0..<3).map { _ in emojis.randomElement()! }
                gen.impactOccurred()
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            landed = store.spinToday()
            spinning = false
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}
