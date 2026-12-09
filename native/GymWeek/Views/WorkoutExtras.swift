import SwiftUI
import UIKit

// MARK: - Undo and toast, shown above the tab bar (the website's "Set removed · Undo" strip)

struct UndoToast: View {
    @EnvironmentObject var store: Store
    @State private var progress: CGFloat = 1

    var body: some View {
        VStack(spacing: 8) {
            if let t = store.toast {
                HStack(spacing: 8) {
                    Text("⇄").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.skin.accent)
                    Text(t).font(.gw(14.5, .semibold)).foregroundStyle(.white).lineLimit(2)
                }
                .padding(.horizontal, 16).padding(.vertical, 11)
                .background(Capsule().fill(Color(white: 0.1)).shadow(color: .black.opacity(0.5), radius: 12, y: 6))
                .overlay(Capsule().stroke(Theme.skin.accent.opacity(0.5)))
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: t) { try? await Task.sleep(nanoseconds: 2_400_000_000); withAnimation { if store.toast == t { store.toast = nil } } }
            }
            if let u = store.undoItem {
                HStack(spacing: 12) {
                    Text(u.label).font(.gw(14.5, .semibold)).foregroundStyle(.white).lineLimit(2)
                    Spacer(minLength: 6)
                    Button("Undo") { withAnimation { store.undoLast() }; UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                        .font(.gwButton(15)).foregroundStyle(Theme.skin.accent)
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color(white: 0.1)).shadow(color: .black.opacity(0.5), radius: 12, y: 6))
                .overlay(alignment: .bottomLeading) {
                    GeometryReader { g in Capsule().fill(Theme.skin.accent).frame(width: g.size.width * progress, height: 3) }.frame(height: 3).padding(.horizontal, 10).padding(.bottom, 2)
                }
                .padding(.horizontal, 14)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: u.id) {
                    progress = 1
                    withAnimation(.linear(duration: 5)) { progress = 0 }
                    try? await Task.sleep(nanoseconds: 5_000_000_000)
                    withAnimation { if store.undoItem?.id == u.id { store.undoItem = nil } }
                }
            }
        }
        .animation(.spring(duration: 0.3), value: store.undoItem?.id)
        .animation(.spring(duration: 0.3), value: store.toast)
    }
}

// MARK: - Swap for today: three moves that hit the same muscles

struct SwapSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let exercise: PlannedExercise
    let date: Date
    var forGood: () -> Void
    @State private var more = false

    var body: some View {
        let s = Theme.skin
        let opts = store.swapOptions(exercise.name, on: date)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Machine taken? Pick one that works the same muscles. It's for today only: next time your plan is back to normal.")
                        .font(.gw(14)).foregroundStyle(s.muted)
                    if opts.isEmpty { Text("No close alternatives in the library.").font(.gw(15)).foregroundStyle(s.muted) }
                    ForEach(Array(opts.prefix(more ? 12 : 3))) { x in row(x) }
                    if opts.count > 3 && !more {
                        Button("More options (\(min(opts.count, 12) - 3))") { withAnimation { more = true } }.font(.gw(14, .bold)).foregroundStyle(s.accent)
                    }
                    Divider().overlay(s.line).padding(.vertical, 6)
                    Button { dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: forGood) } label: {
                        Label("Change it in my plan for good", systemImage: "arrow.triangle.2.circlepath").font(.gw(14.5, .semibold))
                    }
                    .foregroundStyle(s.ink)
                }
                .padding(18)
            }
            .gwScreen()
            .navigationTitle("Swap \(exercise.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }

    private func row(_ x: LibraryExercise) -> some View {
        let s = Theme.skin
        let last = Coach.lastLog(x.name, before: date, sessions: store.data.sessions)?.1.sets.max { $0.kg < $1.kg }
        let muscles = x.primary.map(ExerciseLibrary.muscleName).joined(separator: ", ")
        let lastText = last.map { " · last \(store.show($0.kg)) \(store.unit) × \($0.reps)" } ?? ""
        return Button {
            store.swapToday(exercise.name, to: x.name, on: date)
            store.toast = "Swapped to \(x.name) for today"
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            dismiss()
        } label: {
            HStack(spacing: 12) {
                ExerciseIcon(group: x.group, equipment: x.equipment, size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(x.name).font(.gw(16, .bold)).foregroundStyle(s.ink)
                    Text(muscles + " · " + x.equipment + lastText).font(.gw(12.5)).foregroundStyle(s.muted).lineLimit(2)
                }
                Spacer()
                Text("⇄").font(.system(size: 18, weight: .bold)).foregroundStyle(s.accent)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.fg.opacity(0.05)))
        }
        .buttonStyle(.plain)
    }
}

/// The dashed note above a swapped-in or added exercise: "Swapped in for X today · Undo".
struct TodayNote: View {
    @EnvironmentObject var store: Store
    let exercise: String
    let date: Date

    var body: some View {
        if let o = store.swappedFrom(exercise, on: date) {
            strip("Swapped in for \(o) today", "Undo swap") { store.unswap(exercise, on: date) }
        } else if store.isTodayExtra(exercise, on: date) {
            strip("Added for today only", "Remove") { store.unadd(exercise, on: date) }
        }
    }

    private func strip(_ t: String, _ b: String, _ act: @escaping () -> Void) -> some View {
        let s = Theme.skin
        return HStack(spacing: 6) {
            Text(t).font(.gw(13)).foregroundStyle(s.ink).lineLimit(1).minimumScaleFactor(0.8)
            Spacer()
            Button(b, action: act).font(.gwLabel(12)).foregroundStyle(s.muted)
        }
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 10).fill(s.accent.opacity(0.1)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(s.accent.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
    }
}

// MARK: - Finish today's workout early

struct FinishDaySheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let rows: [PlannedExercise]
    let date: Date
    var finish: () -> Void

    var body: some View {
        let s = Theme.skin
        let part = rows.filter { let n = store.sets(for: $0.name, on: date).count; return n > 0 && n < $0.sets }
        let skip = rows.filter { store.sets(for: $0.name, on: date).isEmpty }
        VStack(alignment: .leading, spacing: 14) {
            Text("Finish for today?").font(.gwDisplay(28)).gwDayCase().modifier(Lean())
            VStack(spacing: 0) {
                ForEach(rows) { r in
                    let n = store.sets(for: r.name, on: date).count
                    let ok = n >= r.sets
                    HStack {
                        Text(r.name).font(.gw(15, .semibold)).foregroundStyle(ok ? s.muted : s.ink)
                        Spacer()
                        Text(ok ? "✓ done" : n > 0 ? "\(n) of \(r.sets) sets" : "not started").font(.gw(13, .semibold)).foregroundStyle(ok ? Theme.good : s.muted)
                    }
                    .padding(.vertical, 8)
                    .overlay(alignment: .bottom) { Rectangle().fill(s.line).frame(height: 1) }
                }
            }
            Text((part.isEmpty ? "" : "\(part.count) exercise\(part.count == 1 ? "" : "s") will be saved as finished with the sets you did. ")
                 + (skip.isEmpty ? "" : "\(skip.count) not started will be left for today (no sets logged). ") + "Everything you logged is kept.")
                .font(.gw(13.5)).foregroundStyle(s.muted)
            HStack(spacing: 10) {
                Button("Finish workout") { dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: finish) }.buttonStyle(BigButtonStyle(hot: true))
                Button("Keep going") { dismiss() }.buttonStyle(BigButtonStyle(filled: false))
            }
        }
        .padding(20)
        .gwScreen()
    }
}

/// The website's finish moment: a plate drops onto the floor and bounces, then the summary.
struct PlateDrop: View {
    var done: () -> Void
    @State private var y: CGFloat = -500
    @State private var squash: CGFloat = 1
    @State private var shake: CGFloat = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            PlateView(color: Theme.skin.accent, fill: 1, rest: false, selected: false)
                .frame(width: 170, height: 170)
                .scaleEffect(x: 1 / squash, y: squash)
                .offset(x: shake, y: y)
        }
        .onAppear {
            UIImpactFeedbackGenerator(style: .rigid).prepare()
            withAnimation(.easeIn(duration: 0.42)) { y = 0 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                withAnimation(.spring(response: 0.18, dampingFraction: 0.35)) { squash = 0.8; shake = 6 }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.5).delay(0.12)) { squash = 1; shake = 0; y = -40 }
                withAnimation(.easeIn(duration: 0.25).delay(0.45)) { y = 0 }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.25, execute: done)
        }
    }
}

// MARK: - Cardio & Hyrox card

struct CardioCard: View {
    @EnvironmentObject var store: Store
    let index: Int
    let name: String
    let date: Date
    @State private var vals: [String: String] = [:]
    @State private var primed = false

    var body: some View {
        let s = Theme.skin
        let m = CardioKit.machine(name)!
        let c = Color(hex: 0xff5f8f)
        let sets = store.sets(for: name, on: date)
        let prev = lastEntry()
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(RadialGradient(colors: [c.opacity(0.32), s.heroBottom], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 1, endRadius: 54))
                    .overlay(Image(systemName: m.icon).font(.system(size: 24, weight: .semibold)).foregroundStyle(c))
                    .frame(width: 54, height: 54)
                Text(s.exTitleUpper ? name.uppercased() : name).font(.gwTitle(19)).foregroundStyle(s.ink).lineLimit(2)
                Spacer()
                Text(m.kit == "hyrox" ? "HYROX" : "CARDIO").font(.gwLabel(11)).tracking(1).foregroundStyle(c)
                    .padding(.horizontal, 8).padding(.vertical, 3).overlay(Capsule().stroke(c.opacity(0.7)))
            }
            Text(m.tip).font(.gw(13.5)).foregroundStyle(s.muted)
            if let p = prev {
                (Text("Last time ").bold() + Text("(\(p.0.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))): ") + Text(CardioKit.line(p.1, unit: store.unit)))
                    .font(.gw(14)).foregroundStyle(s.ink)
            }
            if !sets.isEmpty {
                ForEach(Array(sets.enumerated()), id: \.element.id) { i, x in
                    HStack {
                        Text("\(i + 1)").font(.gwButton(12)).foregroundStyle(s.onPill).frame(width: 22, height: 22).background(Circle().fill(c))
                        Text(CardioKit.line(x.c ?? CardioEntry(), unit: store.unit)).font(.gw(14.5, .semibold))
                        let pace = CardioKit.pace(x.c ?? CardioEntry())
                        if !pace.isEmpty { Text(pace).font(.gw(12)).foregroundStyle(s.muted) }
                        Spacer()
                        Button { store.deleteSetUndoable(name, setID: x.id, index: i, on: date) } label: { Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(s.muted).frame(width: 30, height: 30) }.buttonStyle(.plain)
                    }
                    .padding(.leading, 8).padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.fg.opacity(0.04)))
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: min(3, m.fields.count)), spacing: 8) {
                ForEach(m.fields, id: \.self) { f in
                    VStack(alignment: .leading, spacing: 3) {
                        Text((CardioKit.fieldLabel[f] ?? f).uppercased()).font(.gwLabel(10)).foregroundStyle(s.muted)
                        HStack(spacing: 4) {
                            TextField("0", text: Binding(get: { vals[f] ?? "" }, set: { vals[f] = $0 })).keyboardType(.decimalPad).font(.gw(18, .semibold))
                            Text(CardioKit.unit(f, store: store)).font(.gw(11)).foregroundStyle(s.muted)
                        }
                        .padding(.horizontal, 10).frame(height: 44).well()
                    }
                }
            }
            Button(sets.isEmpty ? (m.kit == "hyrox" ? "Log station" : "Log cardio") : "Log another") { log() }.buttonStyle(BigButtonStyle(height: 48))
        }
        .card(tint: c)
        .onAppear {
            guard !primed else { return }
            primed = true
            let fill = sets.last?.c ?? prev?.1 ?? m.def
            for f in m.fields { if let v = CardioKit.get(fill, f), v > 0 { vals[f] = Units.format(v) } }
        }
    }

    private func lastEntry() -> (Date, CardioEntry)? {
        for s in store.data.sessions.filter({ $0.day < date.dayStart }).sorted(by: { $0.day > $1.day }) {
            if let c = s.exercises.first(where: { $0.name == name })?.sets.last?.c { return (s.day, c) }
        }
        return nil
    }

    private func log() {
        var c = CardioEntry()
        var any = false
        for (f, t) in vals { if let v = Double(t.replacingOccurrences(of: ",", with: ".")), v > 0 { CardioKit.set(&c, f, v); any = true } }
        guard any else { store.toast = "Add your time, distance or calories first"; return }
        store.logCardio(name, c, on: date)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        store.toast = "\(name) logged · \(CardioKit.line(c, unit: store.unit))"
    }
}

// MARK: - Incline treadmill (walking), with the weekly goal

struct TreadmillCard: View {
    @EnvironmentObject var store: Store
    let date: Date
    @State private var mins = ""
    @State private var speed = ""
    @State private var incline = ""
    @State private var primed = false

    var body: some View {
        let s = Theme.skin
        let w = store.data.walk?[Store.iso(date)]
        let c = Color(hex: 0x9a73e6)
        VStack(alignment: .leading, spacing: 10) {
            Text("Incline treadmill").font(.gwTitle(20)).gwTitleCase().foregroundStyle(s.ink)
            HStack {
                (Text("Weekly goal ") + Text("\(store.walkGoalMin) min").bold()).font(.gw(14)).foregroundStyle(s.muted)
                Spacer()
                Button { store.data.walkGoal = max(0, store.walkGoalMin - 10) } label: { Image(systemName: "minus") }.buttonStyle(IconButtonStyle())
                Button { store.data.walkGoal = store.walkGoalMin + 10 } label: { Image(systemName: "plus") }.buttonStyle(IconButtonStyle())
            }
            HStack(spacing: 8) {
                field("Minutes", $mins, .numberPad)
                field("Speed km/h", $speed, .decimalPad)
                field("Incline %", $incline, .decimalPad)
            }
            Button("Save") { save() }.buttonStyle(BigButtonStyle(height: 46))
            Text(summary(w)).font(.gw(13)).foregroundStyle(s.muted)
        }
        .card(tint: c)
        .onAppear {
            guard !primed, let w = store.data.walk?[Store.iso(date)] else { return }
            primed = true
            mins = Units.format(w.min); speed = w.kmh.map { Units.format($0) } ?? ""; incline = w.inc.map { Units.format($0) } ?? ""
        }
    }

    private func summary(_ w: WalkLog?) -> String {
        guard let w, w.min > 0 else { return "Add minutes, speed and incline." }
        var t = "Logged \(Units.format(w.min)) min"
        if let k = w.kmh { t += " at \(Units.format(k)) km/h" }
        if let i = w.inc { t += ", \(Units.format(i))% incline" }
        t += "."
        if let k = w.kmh {
            let km: Double = (store.distOut(k * w.min / 60) * 10).rounded() / 10
            t += " That's \(Units.format(km)) \(store.du) walked."
        } else { t += " Add your speed to count distance." }
        return t
    }

    private func field(_ ph: String, _ b: Binding<String>, _ kb: UIKeyboardType) -> some View {
        TextField(ph, text: b).keyboardType(kb).font(.gw(16, .semibold)).padding(.horizontal, 10).frame(height: 46).well()
    }

    private func save() {
        let m = Double(mins) ?? 0
        var all = store.data.walk ?? [:]
        if m > 0 {
            all[Store.iso(date)] = WalkLog(min: min(600, m), kmh: Double(speed.replacingOccurrences(of: ",", with: ".")).map { min(25, $0) }, inc: Double(incline.replacingOccurrences(of: ",", with: ".")).map { min(30, $0) })
        } else { all[Store.iso(date)] = nil }
        store.data.walk = all
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

// MARK: - This week vs last

struct BeatLastWeekCard: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let s = Theme.skin
        let ws = Date().weekStart
        let vol = Coach.weekVolume(store.data.sessions, weekStart: ws)
        let lv = Coach.weekVolume(store.data.sessions, weekStart: ws.adding(days: -7))
        let wk = store.walkKm(weekOf: Date()), lwk = store.walkKm(weekOf: ws.adding(days: -7))
        let hasLast = store.data.sessions.contains { $0.day >= ws.adding(days: -7) && $0.day < ws } || lwk > 0
        VStack(alignment: .leading, spacing: 10) {
            Text("This week vs last").font(.gwDisplay(24)).gwDayCase().modifier(Lean())
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("BEAT LAST WEEK", systemImage: "scope").font(.gwLabel(12)).tracking(1).foregroundStyle(s.labelColor)
                    Spacer()
                    if hasLast { Text("Week of \(ws.adding(days: -7).formatted(.dateTime.day().month(.abbreviated)))").font(.gw(12)).foregroundStyle(s.muted) }
                }
                if Coach.isDeload(Date()) {
                    Text("Deload week, so no need to beat last week. Your streak is safe.").font(.gw(13)).foregroundStyle(s.muted)
                }
                if hasLast {
                    row("dumbbell.fill", "Lifted", Units.display(vol, unit: store.unit), Units.display(lv, unit: store.unit), store.unit, s.accent) { Units.formatBig($0) }
                    row("figure.walk", "Walked", store.distOut(wk), store.distOut(lwk), store.du, Color(hex: 0x9a73e6)) { Units.format(($0 * 10).rounded() / 10) }
                } else {
                    Text("Your targets appear here after your first full week.").font(.gw(13.5)).foregroundStyle(s.muted)
                }
            }
            .card()
        }
    }

    private func row(_ icon: String, _ label: String, _ cur: Double, _ tgt: Double, _ unit: String, _ c: Color, show: (Double) -> String) -> some View {
        let s = Theme.skin
        let done = tgt > 0 && cur >= tgt
        let pct = tgt > 0 ? min(1, cur / tgt) : 0
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.system(size: 17, weight: .semibold)).foregroundStyle(s.muted).frame(width: 24)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(label).font(.gw(15, .bold))
                    Spacer()
                    (Text("\(show(cur)) / ") + Text(show(tgt)).bold() + Text(" \(unit)")).font(.gw(13.5)).foregroundStyle(s.muted)
                }
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.fg.opacity(0.08))
                        Capsule().fill(done ? Color(hex: 0x69db7c) : c).frame(width: g.size.width * pct)
                    }
                }
                .frame(height: 7)
                Text(tgt <= 0 ? "No data last week" : done ? "✅ Beaten by \(show(cur - tgt)) \(unit)" : "\(show(tgt - cur)) \(unit) to beat last week")
                    .font(.gw(12.5)).foregroundStyle(s.muted)
            }
        }
    }
}

// MARK: - Save as PDF: this week and past weeks, with delete

struct WeekArchive: View {
    @EnvironmentObject var store: Store
    @State private var showAll = false
    @State private var shareURL: URL?

    var body: some View {
        let s = Theme.skin
        let weeks = pastWeeks()
        VStack(alignment: .leading, spacing: 10) {
            Text("Save as PDF").font(.gwDisplay(28)).gwDayCase().modifier(Lean())
            row(Date().weekStart, title: "This week", delete: false)
            ForEach(Array(weeks.prefix(showAll ? weeks.count : 3)), id: \.self) { w in
                row(w, title: "Week of \(w.formatted(.dateTime.day().month(.abbreviated)))", delete: true)
            }
            if weeks.count > 3 {
                Button(showAll ? "Show fewer weeks" : "Show \(weeks.count - 3) older week\(weeks.count - 3 == 1 ? "" : "s")") { withAnimation { showAll.toggle() } }
                    .font(.gwButton(14)).foregroundStyle(s.accent).frame(maxWidth: .infinity)
            }
            if !weeks.isEmpty {
                Text("Deleting a week also removes its weights from your graphs. Saved PDFs stay.").font(.gw(12.5)).foregroundStyle(s.muted)
            }
        }
        .sheet(item: Binding(get: { shareURL.map { ShareItem(url: $0) } }, set: { shareURL = $0?.url })) { it in ShareSheet(items: [it.url]) }
    }

    private func pastWeeks() -> [Date] {
        let cur = Date().weekStart
        return Array(Set(store.data.sessions.filter { $0.setCount > 0 }.map { $0.day.weekStart })).filter { $0 < cur }.sorted(by: >)
    }

    private func row(_ w: Date, title: String, delete: Bool) -> some View {
        let s = Theme.skin
        let vol = Coach.weekVolume(store.data.sessions, weekStart: w)
        let walk = Int(store.walkMinutes(weekOf: w))
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.gw(15.5, .semibold)).foregroundStyle(s.ink)
                Text("\(Units.formatBig(Units.display(vol, unit: store.unit))) \(store.unit) lifted, \(walk) min walking").font(.gw(12.5)).foregroundStyle(s.muted)
            }
            Spacer()
            Button("Save PDF") { shareURL = WeekPDF.make(store: store, week: w) }.buttonStyle(PillButtonStyle())
            if delete {
                Button("Delete") {
                    store.undoable("Week of \(w.formatted(.dateTime.day().month(.abbreviated))) deleted") {
                        store.data.sessions.removeAll { $0.day >= w && $0.day < w.adding(days: 7) }
                    }
                }
                .font(.gw(13, .semibold)).foregroundStyle(s.muted)
            }
        }
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) { Rectangle().fill(s.line).frame(height: 1) }
    }
}

struct ShareItem: Identifiable { let url: URL; var id: String { url.absoluteString } }

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

/// A printable A4 report of one week: every day's workout, every set, walking and totals.
enum WeekPDF {
    @MainActor
    static func make(store: Store, week w: Date) -> URL? {
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Gym Week \(Food.iso(w)).pdf")
        let r = UIGraphicsPDFRenderer(bounds: page)
        let unit = store.unit
        do {
            try r.writePDF(to: url) { ctx in
                var y: CGFloat = 0
                func newPage() { ctx.beginPage(); y = 48 }
                func text(_ t: String, _ size: CGFloat, _ weight: UIFont.Weight = .regular, color: UIColor = .black, x: CGFloat = 48) {
                    let a: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]
                    let h = (t as NSString).boundingRect(with: CGSize(width: page.width - x - 48, height: 1000), options: .usesLineFragmentOrigin, attributes: a, context: nil).height
                    if y + h > page.height - 48 { newPage() }
                    (t as NSString).draw(with: CGRect(x: x, y: y, width: page.width - x - 48, height: h + 2), options: .usesLineFragmentOrigin, attributes: a, context: nil)
                    y += h + 4
                }
                newPage()
                text("GYM WEEK", 26, .heavy, color: UIColor(red: 0.85, green: 0.08, blue: 0.16, alpha: 1))
                text("Week of \(w.formatted(.dateTime.day().month(.wide).year()))" + (store.data.profile.name.isEmpty ? "" : " · \(store.data.profile.name)"), 13, .medium, color: .darkGray)
                let vol = Coach.weekVolume(store.data.sessions, weekStart: w)
                let ss = store.data.sessions.filter { $0.day >= w && $0.day < w.adding(days: 7) && $0.setCount > 0 }.sorted { $0.day < $1.day }
                text("\(Units.formatBig(Units.display(vol, unit: unit))) \(unit) lifted · \(ss.count) session\(ss.count == 1 ? "" : "s") · \(ss.reduce(0) { $0 + $1.setCount }) sets · \(Int(store.walkMinutes(weekOf: w))) min walking", 12, .regular, color: .darkGray)
                y += 10
                for d in 0..<7 {
                    let day = w.adding(days: d)
                    let s = ss.first { $0.day == day }
                    let walk = store.data.walk?[Store.iso(day)]
                    guard s != nil || walk != nil else { continue }
                    y += 6
                    text(day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)).uppercased() + (s.map { " · \($0.title)" } ?? ""), 13, .bold)
                    if let s {
                        if let t = store.sessionTime(s) { text("\(t.min) min in the gym · \(Units.formatBig(Units.display(s.volumeKg, unit: unit))) \(unit) lifted", 10.5, .regular, color: .gray) }
                        for e in s.exercises where !e.sets.isEmpty {
                            let line: String
                            if CardioKit.isCardio(e.name) { line = e.sets.map { CardioKit.line($0.c ?? CardioEntry(), unit: unit) }.joined(separator: "  ·  ") }
                            else { line = e.sets.map { "\(store.show($0.kg))×\($0.reps)" + ($0.k == "d" ? " drop" : $0.k == "f" ? " fail" : "") }.joined(separator: "   ") }
                            text(e.name, 11.5, .semibold, x: 60)
                            text(line, 10.5, .regular, color: .darkGray, x: 72)
                        }
                    }
                    if let walk { text("Incline treadmill: \(Units.format(walk.min)) min" + (walk.kmh.map { " at \(Units.format($0)) km/h" } ?? "") + (walk.inc.map { ", \(Units.format($0))% incline" } ?? ""), 10.5, .regular, color: .darkGray, x: 60) }
                }
                y += 14
                text("Made with Gym Week", 9, .regular, color: .lightGray)
            }
            return url
        } catch { return nil }
    }
}

// MARK: - Plateau breaker on the exercise card

struct PlateauBox: View {
    @EnvironmentObject var store: Store
    let exercise: PlannedExercise
    let step: Double   // kg

    var body: some View {
        let s = Theme.skin
        let u = store.unit
        if let pw = store.plateauWeek(exercise.name) {
            let p = pw.0, wk = pw.1
            if wk < 2 {
                box(tag: "Plateau breaker", right: "Week \(wk + 1) of 2") {
                    Text("\(p.type == "heavy" ? "Go heavy" : "Reset and rebuild"): \(p.sets) × \(p.lo)–\(p.hi) at \(store.show(p.w)) \(u)").font(.gw(15.5, .bold))
                    Text(p.type == "heavy" ? "Heavier, fewer reps. Your normal sets will feel lighter after." : "Lighter, more reps, perfect form. Then a fresh run at your best.").font(.gw(13)).foregroundStyle(s.muted)
                    Button("Stop plan") { store.stopPlateau(exercise.name) }.font(.gw(13, .bold)).foregroundStyle(s.accent)
                }
            } else {
                box(tag: "Plateau breaker done", right: "") {
                    Text("Back to \(exercise.repLo)–\(exercise.repHi) reps at \(store.show(p.base)) \(u)").font(.gw(15.5, .bold))
                    Text("Beat \(store.show(p.base)) \(u) × \(p.baseR), then add weight.").font(.gw(13)).foregroundStyle(s.muted)
                    Button("Got it") { store.stopPlateau(exercise.name) }.font(.gw(13, .bold)).foregroundStyle(s.accent)
                }
            }
        } else if let st = store.stall(exercise.name) {
            let inc = max(step, 0.5)
            let r = { (x: Double) in max(inc, (x / inc).rounded() * inc) }
            let bw = st.best.kg
            let hw = max(bw + inc, r(bw * 1.075)), lw = min(bw - inc, r(bw * 0.85))
            let heavyFirst = st.best.reps >= exercise.repHi - 1
            box(tag: "Plateau", right: "\(st.weeks) weeks stuck") {
                Text("Stuck at \(store.show(bw)) \(u) × \(st.best.reps)").font(.gw(15.5, .bold))
                Text("Pick a 2-week plan. The app sets the numbers.").font(.gw(13)).foregroundStyle(s.muted)
                HStack(spacing: 8) {
                    if heavyFirst { opt("heavy", "Go heavy", hw, 5, 6, true); opt("reset", "Reset and rebuild", lw, 12, 15, false) }
                    else { opt("reset", "Reset and rebuild", lw, 12, 15, true); opt("heavy", "Go heavy", hw, 5, 6, false) }
                }
            }
        }
    }

    private func opt(_ t: String, _ lab: String, _ w: Double, _ lo: Int, _ hi: Int, _ rec: Bool) -> some View {
        let s = Theme.skin
        return Button { store.startPlateau(exercise.name, type: t, w: w, lo: lo, hi: hi); UINotificationFeedbackGenerator().notificationOccurred(.success) } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(lab).font(.gw(13, .bold)).foregroundStyle(s.ink)
                    if rec { Text("Recommended").font(.gwLabel(9)).foregroundStyle(Theme.good) }
                }
                Text("3 × \(lo)–\(hi) at \(store.show(w)) \(store.unit)").font(.gw(14, .bold)).foregroundStyle(s.accent)
                Text("for 2 weeks").font(.gw(11)).foregroundStyle(s.muted)
            }
            .padding(10).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(rec ? s.accent.opacity(0.1) : Theme.fg.opacity(0.04)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(rec ? s.accent.opacity(0.6) : s.line))
        }
        .buttonStyle(.plain)
    }

    private func box<C: View>(tag: String, right: String, @ViewBuilder content: () -> C) -> some View {
        let s = Theme.skin
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(tag.uppercased()).font(.gwLabel(11)).tracking(1.1).foregroundStyle(Theme.gold)
                Spacer()
                Text(right).font(.gw(11.5, .semibold)).foregroundStyle(s.muted)
            }
            content()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.gold.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.gold.opacity(0.45)))
    }
}

// MARK: - Add-on packs sheet

struct PacksSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let date: Date
    @State private var cat = "push"

    var body: some View {
        let s = Theme.skin
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Ready-made sets of extra exercises. Add one to today in a tap; tomorrow your plan is back to normal.").font(.gw(14)).foregroundStyle(s.muted)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Packs.cats, id: \.0) { c in
                                Button(c.1) { cat = c.0 }.font(.gw(13.5, .semibold))
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .foregroundStyle(cat == c.0 ? s.onAccent : s.ink)
                                    .background(Capsule().fill(cat == c.0 ? AnyShapeStyle(s.accent) : AnyShapeStyle(Theme.fg.opacity(0.06))))
                            }
                        }
                    }
                    ForEach(Packs.all.filter { $0.cat == cat }) { p in
                        let on = store.packOn(p.id, on: date)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(p.name).font(.gwTitle(18)).gwTitleCase()
                                Spacer()
                                Button(on ? "✓ Added · remove" : "Add to today") {
                                    if on { store.removePack(p.id, on: date) } else {
                                        let n = store.addPack(p, on: date)
                                        store.toast = n > 0 ? "\(p.name) added to today" : "Those exercises are already in today"
                                    }
                                }
                                .buttonStyle(PillButtonStyle())
                            }
                            Text(p.why).font(.gw(13)).foregroundStyle(s.muted)
                            Text(p.items.map { "\($0.0) ×\($0.1)" }.joined(separator: " · ")).font(.gw(12.5)).foregroundStyle(s.ink)
                        }
                        .card()
                    }
                }
                .padding(16)
            }
            .gwScreen()
            .navigationTitle("Add-on packs").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

// MARK: - Gym time (Progress › Milestones)

struct GymTimeCard: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let s = Theme.skin
        let times = store.data.sessions.sorted { $0.day < $1.day }.compactMap { store.sessionTime($0) }.filter { $0.min >= 5 }
        VStack(alignment: .leading, spacing: 10) {
            Label("GYM TIME", systemImage: "clock").font(.gwLabel(12)).tracking(1).foregroundStyle(s.muted)
            if times.isEmpty {
                Text("Sessions are timed from first set to last. Stats show after your next workout.").font(.gw(13.5)).foregroundStyle(s.muted)
            } else {
                let last = times.suffix(8)
                let avg = last.reduce(0) { $0 + $1.min } / last.count
                let wk = store.data.sessions.filter { $0.day >= Date().weekStart }.compactMap { store.sessionTime($0) }.reduce(0) { $0 + $1.min }
                HStack(spacing: 8) {
                    tile(fm(avg), "average")
                    tile(fm(times.map(\.min).max() ?? 0), "longest")
                    tile(fm(times.map(\.min).min() ?? 0), "quickest")
                    tile(fm(wk), "this week")
                }
                Text(avg > 75 ? "Sessions are averaging \(fm(avg)). Keep phone breaks short and start the next set when the ring turns green to finish under an hour."
                     : "Good pace. Most of your time is spent lifting, not waiting.")
                    .font(.gw(13)).foregroundStyle(s.muted)
            }
        }
        .card()
    }
    private func fm(_ m: Int) -> String { m >= 60 ? "\(m / 60)h \(String(format: "%02d", m % 60))m" : "\(m) min" }
    private func tile(_ v: String, _ l: String) -> some View {
        VStack(spacing: 2) {
            Text(v).font(.gwNumber(17)).lineLimit(1).minimumScaleFactor(0.6)
            Text(l.uppercased()).font(.gwLabel(9.5)).foregroundStyle(Theme.skin.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 54).well(radius: 12)
    }
}

// MARK: - Your gym's machines (Settings)

struct GearSettings: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let g = store.data.gear ?? Gear()
        VStack(alignment: .leading, spacing: 10) {
            Text("Your gym's machines").font(.gw(16, .bold))
            Text("Real weight steps, so your targets are weights you can actually set.").font(.gw(13)).foregroundStyle(Theme.skin.muted)
            Picker("Machine brand", selection: Binding(get: { g.brand }, set: { b in
                var x = store.data.gear ?? Gear(); x.brand = b
                if let br = GearKit.brands.first(where: { $0.0 == b }) { x.stack = br.2; x.add = br.3 }
                store.data.gear = x
            })) { ForEach(GearKit.brands, id: \.0) { Text($0.1).tag($0.0) } }
            seg("Weight stack steps", GearKit.stackOpts, g.stack) { v in var x = store.data.gear ?? Gear(); x.stack = v; store.data.gear = x }
            seg("Add-on weight", GearKit.addOpts, g.add) { v in var x = store.data.gear ?? Gear(); x.add = v; store.data.gear = x }
            seg("Cable steps", GearKit.cableOpts, g.cable) { v in var x = store.data.gear ?? Gear(); x.cable = v; store.data.gear = x }
            seg("Dumbbell steps", GearKit.dbOpts, g.db) { v in var x = store.data.gear ?? Gear(); x.db = v; store.data.gear = x }
            seg("Smallest plate", GearKit.plateOpts, g.plate) { v in var x = store.data.gear ?? Gear(); x.plate = v; store.data.gear = x }
        }
    }
    private func seg(_ t: String, _ opts: [Double], _ cur: Double, set: @escaping (Double) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(t.uppercased()).font(.gwLabel(10.5)).foregroundStyle(Theme.skin.muted)
            Picker(t, selection: Binding(get: { cur }, set: set)) { ForEach(opts, id: \.self) { Text($0 == 0 ? "None" : "\(Units.format($0)) kg").tag($0) } }
                .pickerStyle(.segmented)
        }
    }
}
