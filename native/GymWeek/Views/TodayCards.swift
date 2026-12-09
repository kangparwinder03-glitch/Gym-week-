import SwiftUI
import UIKit

// MARK: - The cards along the top of the website's Workout tab: week in review (Mon–Thu), new badge, deload and stalled lifts

struct TodayTopCards: View {
    @EnvironmentObject var store: Store
    @AppStorage("recapSeen") private var recapSeen = ""
    @State private var recap = false
    @State private var page = 0

    var body: some View {
        let cards = items()
        if !cards.isEmpty {
            VStack(spacing: 6) {
                TabView(selection: $page) {
                    ForEach(Array(cards.enumerated()), id: \.offset) { i, c in c.view.tag(i).padding(.horizontal, 2) }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 190)
                if cards.count > 1 {
                    HStack(spacing: 5) {
                        ForEach(0..<cards.count, id: \.self) { i in Capsule().fill(i == page ? Theme.skin.accent : Theme.fg.opacity(0.2)).frame(width: i == page ? 18 : 6, height: 5) }
                    }
                }
            }
            .sheet(isPresented: $recap) {
                let st = Date().weekStart.adding(days: -7)
                WeekRecapSheet(week: store.data.sessions.filter { $0.day >= st && $0.day < Date().weekStart && $0.setCount > 0 }, start: st).presentationDetents([.large])
            }
        }
    }

    private struct Item { let view: AnyView }

    private func items() -> [Item] {
        var out: [Item] = []
        let s = Theme.skin
        let st = Date().weekStart.adding(days: -7)
        let last = store.data.sessions.filter { $0.day >= st && $0.day < Date().weekStart && $0.setCount > 0 }
        if !last.isEmpty && recapSeen != Food.iso(st) && Date().weekdayIndex <= 3 {
            let lifted = last.reduce(0) { $0 + $1.volumeKg }, sets = last.reduce(0) { $0 + $1.setCount }
            let mus = MuscleMath.scores(store.data, weekStart: st).filter { $0.value >= 1 }.count
            out.append(Item(view: AnyView(
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("YOUR WEEK IN REVIEW").font(.gwLabel(12)).tracking(1.2).foregroundStyle(s.labelColor)
                        Spacer()
                        Text("\(st.formatted(.dateTime.month(.abbreviated).day())) – \(st.adding(days: 6).formatted(.dateTime.month(.abbreviated).day()))").font(.gw(12.5)).foregroundStyle(s.muted)
                    }
                    (Text(Units.formatBig(Units.display(lifted, unit: store.unit))).font(.gwNumber(36)) + Text(" \(store.unit) lifted").font(.gw(15)).foregroundColor(s.muted)).foregroundStyle(s.ink)
                    HStack(spacing: 14) {
                        stat(Set(last.map(\.day)).count, "sessions"); stat(sets, "sets"); stat(mus, "/20 muscles")
                    }
                    HStack(spacing: 14) {
                        Button("See your recap") { recap = true }.buttonStyle(GoButtonStyle())
                        Button("Dismiss") { recapSeen = Food.iso(st) }.font(.gw(14)).foregroundStyle(s.muted).underline()
                    }
                }
                .padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: min(22, s.cardRadius)).fill(LinearGradient(colors: [s.card, s.card2], startPoint: .top, endPoint: .bottom)))
                .overlay(RoundedRectangle(cornerRadius: min(22, s.cardRadius)).stroke(s.labelColor.opacity(0.4)))
            )))
        }
        if !Coach.isDeload(Date()) {
            let names = Array(Set(store.data.plan.flatMap { $0.exercises.map(\.name) })).sorted()
            let stalled = names.filter { store.stall($0) != nil }
            let run = Coach.hardWeeks(data: store.data)
            let skipped = store.coachState.skipWeeks.contains(Date().weekStart)
            if !skipped && (run >= 6 || (stalled.count >= 3 && run >= 4)) {
                out.append(Item(view: AnyView(
                    coach("🔋 Time for a deload?", (run >= 6 ? "\(run) weeks of hard training." : "\(stalled.count) lifts have stalled.") + " A lighter week helps you recover: half the sets, 10% lighter.", warn: false) {
                        HStack(spacing: 12) {
                            Button("Make this a deload week") { store.setDeload(true) }.buttonStyle(GoButtonStyle())
                            Button("Not now") { store.skipDeload() }.font(.gw(14)).foregroundStyle(s.muted)
                        }
                    }
                )))
            }
            if !stalled.isEmpty {
                out.append(Item(view: AnyView(
                    coach("⚠️ Stalled lifts", stalled.prefix(3).joined(separator: ", ") + (stalled.count > 3 ? " +\(stalled.count - 3) more" : "") + ". No progress in 3+ weeks. Open the exercise for a plateau breaker.", warn: true) { EmptyView() }
                )))
            }
        } else {
            out.append(Item(view: AnyView(
                coach("🧘 Deload week", "Half the sets, about 10% lighter. Stop 3–4 reps short of failure.", warn: false) {
                    Button("Cancel deload") { store.setDeload(false) }.font(.gw(14, .bold)).foregroundStyle(s.accent)
                }
            )))
        }
        return out
    }

    private func stat(_ n: Int, _ l: String) -> some View {
        (Text("\(n)").font(.gwNumber(19)).foregroundColor(Theme.skin.ink) + Text(" \(l)").font(.gw(12.5)).foregroundColor(Theme.skin.muted))
    }

    private func coach<A: View>(_ title: String, _ body: String, warn: Bool, @ViewBuilder actions: () -> A) -> some View {
        let s = Theme.skin
        let c = warn ? Color(hex: 0xffb347) : s.accent
        return VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.gw(17, .bold)).foregroundStyle(s.ink)
            Text(body).font(.gw(14)).foregroundStyle(s.muted)
            actions()
        }
        .padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: min(22, s.cardRadius)).fill(c.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: min(22, s.cardRadius)).stroke(c.opacity(0.45)))
    }
}

// MARK: - Progress › Milestones: streaks

struct StreaksCard: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let s = Theme.skin
        let train = Arena.streakWeeks(store.data)
        var beat = 0
        var w = Date().weekStart
        let thisVol = Coach.weekVolume(store.data.sessions, weekStart: w)
        let live = thisVol > Coach.weekVolume(store.data.sessions, weekStart: w.adding(days: -7)) && thisVol > 0
        if live { beat += 1 }
        w = w.adding(days: -7)
        while Coach.weekVolume(store.data.sessions, weekStart: w) > Coach.weekVolume(store.data.sessions, weekStart: w.adding(days: -7)) && Coach.weekVolume(store.data.sessions, weekStart: w) > 0 { beat += 1; w = w.adding(days: -7) }
        var walk = 0
        var ww = Date().weekStart
        if store.walkMinutes(weekOf: ww) < Double(store.walkGoalMin) { ww = ww.adding(days: -7) }
        while store.walkGoalMin > 0 && store.walkMinutes(weekOf: ww) >= Double(store.walkGoalMin) { walk += 1; ww = ww.adding(days: -7) }
        return VStack(alignment: .leading, spacing: 10) {
            Text("🔥 STREAKS").font(.gwLabel(12)).tracking(1).foregroundStyle(s.muted)
            HStack(spacing: 8) {
                tile("scope", beat, "beat last week", live ? "incl. this week" : "weeks in a row")
                tile("dumbbell.fill", train, "training", "weeks in a row")
                tile("figure.walk", walk, "walking goal", "weeks in a row")
            }
        }
        .card()
    }
    private func tile(_ ic: String, _ n: Int, _ l: String, _ sub: String) -> some View {
        let s = Theme.skin
        return VStack(spacing: 3) {
            Image(systemName: ic).font(.system(size: 15, weight: .semibold)).foregroundStyle(n > 0 ? s.accent : s.muted)
            Text("\(n)").font(.gwNumber(26)).foregroundStyle(n > 0 ? s.ink : s.muted)
            Text(l).font(.gw(12, .semibold)).foregroundStyle(s.ink).multilineTextAlignment(.center)
            Text(sub).font(.gw(10.5)).foregroundStyle(s.muted).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 10).well(radius: 14)
        .opacity(n > 0 ? 1 : 0.75)
    }
}

// MARK: - One-time tips (each shows once, "Got it" hides it for good)

struct OneTimeTip: View {
    let id: String
    let text: String
    @AppStorage private var seen: Bool

    init(id: String, text: String) {
        self.id = id; self.text = text
        _seen = AppStorage(wrappedValue: DemoData.requested, "tip." + id)
    }

    var body: some View {
        if !seen {
            let s = Theme.skin
            HStack(spacing: 10) {
                Text(text).font(.gw(13.5)).foregroundStyle(s.ink)
                Spacer(minLength: 6)
                Button("GOT IT") { withAnimation { seen = true } }.font(.gwButton(13)).foregroundStyle(s.onAccent)
                    .padding(.horizontal, 12).padding(.vertical, 7).background(Capsule().fill(s.accent))
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(s.card2))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(s.accent.opacity(0.5)))
            .transition(.opacity.combined(with: .scale(scale: 0.95)))
        }
    }
}
