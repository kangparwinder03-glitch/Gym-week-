import SwiftUI
import UIKit
import Charts

struct BodyTab: View {
    @EnvironmentObject var store: Store
    @State private var entry = ""
    @State private var waist = ""
    @State private var date = Date()
    @State private var healthNote = ""
    @State private var goalText = ""
    @State private var heightText = ""
    @State private var wcMonthly = false
    @State private var showAllWeeks = false
    @State private var part = UserDefaults.standard.integer(forKey: "bseg") == 2 ? 1 : 0   // Measurements · Progress photos
    @State private var measure = UserDefaults.standard.integer(forKey: "bseg") >= 1
    @FocusState private var focused: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    GWHeader()
                    GWTitle(text: "Body")
                    addCard
                    let W = store.data.weights.sorted { $0.date < $1.date }
                    if W.isEmpty {
                        bmiCard
                        goalCard(W)
                        Text("Your graph appears here once you add your first weigh-in.").font(.gw(14)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity).padding(24)
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.skin.line, style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
                    } else {
                        stats(W)
                        goalCard(W)
                        chartCard
                        changeCard(W)
                        waistCard(W)
                        bmiCard
                        weeksList(W)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        SegmentPills(options: ["Measurements", "Progress photos"], selection: $part)
                        if part == 1 { PhotosSection() } else { MeasureView(showPhotos: false) }
                    }
                    .id("measure")
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .onAppear { if measure { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo("measure", anchor: .top) } } }
        }
        .gwScreen()
        .toolbar(.hidden, for: .navigationBar)
        .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { focused = false; UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) } } }
    }

    private var wu: String { store.unit == "kg" ? "cm" : "in" }

    private var addCard: some View {
        let s = Theme.skin
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("DATE").font(.gwLabel(10.5)).foregroundStyle(s.muted)
                    DatePicker("", selection: $date, in: ...Date(), displayedComponents: .date).labelsHidden()
                }
                Spacer()
            }
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("WEIGHT").font(.gwLabel(10.5)).foregroundStyle(s.muted)
                    TextField(store.unit, text: $entry).keyboardType(.decimalPad).focused($focused).font(.gw(18, .semibold)).padding(.horizontal, 12).frame(height: 48).well()
                }
                VStack(alignment: .leading, spacing: 4) {
                    (Text("WAIST ") + Text("optional").font(.gw(10)).foregroundColor(s.muted.opacity(0.7))).font(.gwLabel(10.5)).foregroundStyle(s.muted)
                    TextField(wu, text: $waist).keyboardType(.decimalPad).focused($focused).font(.gw(18, .semibold)).padding(.horizontal, 12).frame(height: 48).well()
                }
                Button("Add") { add() }.buttonStyle(BigButtonStyle(height: 48)).frame(width: 84).padding(.top, 18)
            }
            Text("Waist is optional. Same date again replaces it.").font(.gw(12.5)).foregroundStyle(s.muted)
            if store.data.profile.healthOn {
                Button {
                    Task {
                        if let w = await HealthService.shared.latestWeight() {
                            store.addWeight(kg: w.kg, date: w.date)
                            healthNote = "Added \(store.show(w.kg)) \(store.unit) from Apple Health."
                        } else { healthNote = "No weight found in Apple Health." }
                    }
                } label: { Label("Get latest weight from Apple Health", systemImage: "heart.fill").font(.gw(15, .semibold)) }
                if !healthNote.isEmpty { Text(healthNote).font(.gw(13)).foregroundStyle(Theme.muted) }
            }
        }
        .card()
    }

    private func add() {
        guard let v = Double(entry.replacingOccurrences(of: ",", with: ".")), v > 20, v < 700 else { return }
        store.addWeight(kg: Units.toKg(v, unit: store.unit), date: date)
        if let wv = Double(waist.replacingOccurrences(of: ",", with: ".")), wv > 20, wv < 300,
           let i = store.data.weights.firstIndex(where: { $0.date.dayStart == date.dayStart }) {
            store.data.weights[i].waist = store.unit == "kg" ? wv : wv * 2.54
        }
        entry = ""; waist = ""; focused = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// 7-day average for each entry, like the website.
    private func avg7(_ W: [BodyWeight]) -> [Double] {
        W.enumerated().map { i, e in
            let from = e.date.adding(days: -6).dayStart
            let xs = W[0...i].filter { $0.date.dayStart >= from }.map(\.kg)
            return xs.reduce(0, +) / Double(max(1, xs.count))
        }
    }

    private func stats(_ W: [BodyWeight]) -> some View {
        let s = Theme.skin
        let last = W.last!, first = W.first!
        let a = avg7(W).last ?? last.kg
        let tot = Units.display(last.kg - first.kg, unit: store.unit)
        return HStack(spacing: 8) {
            tile("Now", store.show(last.kg), "\(store.unit), \(last.date.formatted(.dateTime.month(.abbreviated).day()))", s.ink)
            tile("7-day avg", store.show(a), "\(store.unit), the real trend", s.ink)
            tile("Total", W.count > 1 ? (tot > 0 ? "+" : tot < 0 ? "−" : "±") + Units.format(abs((tot * 10).rounded() / 10)) : "–", "since \(first.date.formatted(.dateTime.month(.abbreviated).day()))", tot < 0 ? s.accent : s.ink)
        }
    }
    private func tile(_ l: String, _ v: String, _ sub: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(l.uppercased()).font(.gwLabel(10.5)).foregroundStyle(Theme.skin.muted)
            Text(v).font(.gwNumber(28)).foregroundStyle(c).lineLimit(1).minimumScaleFactor(0.6)
            Text(sub.uppercased()).font(.gwLabel(9.5)).foregroundStyle(Theme.skin.muted).lineLimit(2)
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .well(radius: 16)
    }

    private func goalCard(_ W: [BodyWeight]) -> some View {
        let s = Theme.skin
        let goal = store.data.profile.targetWeightKg
        return VStack(alignment: .leading, spacing: 8) {
            if let goal, let start = W.first?.kg, let now = W.last?.kg {
                let gain = goal > start, total = abs(start - goal)
                let done = gain ? now - start : start - now, left = gain ? goal - now : now - goal
                let pct = total > 0 ? max(0, min(1, done / total)) : 0
                HStack(alignment: .firstTextBaseline) {
                    Text(left > 0 ? "\(store.show(left)) \(store.unit) to go" : "Goal reached!").font(.gwTitle(21)).gwTitleCase()
                    Spacer()
                    Text("goal \(store.show(goal)) \(store.unit), \(Int((pct * 100).rounded()))% there").font(.gw(13)).foregroundStyle(s.muted)
                }
                GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(Theme.fg.opacity(0.08)); Capsule().fill(s.accent).frame(width: g.size.width * pct) } }.frame(height: 8)
                if left > 0, let eta = eta(W, goal) { Text(eta).font(.gw(13)).foregroundStyle(s.muted) }
            } else {
                Text("Goal weight").font(.gwTitle(20)).gwTitleCase()
            }
            HStack(spacing: 8) {
                TextField("Goal weight (\(store.unit))", text: $goalText).keyboardType(.decimalPad).focused($focused).font(.gw(16)).padding(.horizontal, 12).frame(height: 46).well()
                Button(goal == nil ? "Set goal" : "Update goal") {
                    if let v = Double(goalText.replacingOccurrences(of: ",", with: ".")), v > 20 { store.data.profile.targetWeightKg = Units.toKg(v, unit: store.unit); goalText = ""; focused = false }
                }
                .buttonStyle(PillButtonStyle())
            }
        }
        .card()
    }

    private func eta(_ W: [BodyWeight], _ goal: Double) -> String? {
        guard W.count >= 2, let last = W.last else { return nil }
        let from = W.first { $0.date >= last.date.adding(days: -28) } ?? W.first!
        let days = last.date.timeIntervalSince(from.date) / 86400
        guard days >= 7 else { return nil }
        let rate = (last.kg - from.kg) / days
        guard rate != 0, (goal - last.kg) / rate > 0 else { return "At your current trend you're not heading towards it yet." }
        let d = Date().addingTimeInterval((goal - last.kg) / rate * 86400)
        return "At this rate: around \(d.formatted(.dateTime.day().month(.wide).year()))."
    }

    private var chartCard: some View {
        let w = store.data.weights
        return VStack(alignment: .leading, spacing: 10) {
            GWLabel("Trend")
            if w.count < 2 {
                Text("Add two weigh-ins to see your trend.").font(.gw(15)).foregroundStyle(Theme.muted)
            } else {
                let vals = w.map { Units.display($0.kg, unit: store.unit) }
                let target = store.data.profile.targetWeightKg.map { Units.display($0, unit: store.unit) }
                let lo = min(vals.min() ?? 0, target ?? 1e9) - 2, hi = max(vals.max() ?? 0, target ?? 0) + 2
                if let first = w.first, let last = w.last {
                    let ch = Units.display(last.kg - first.kg, unit: store.unit)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(store.show(last.kg))").font(.gwTitle(44))
                        Text(store.unit).font(.gwTitle(22)).foregroundStyle(Theme.muted)
                        Spacer()
                        Text("\(ch >= 0 ? "+" : "−")\(Units.format(abs(ch))) \(store.unit)").font(.gwButton(18)).foregroundStyle(Theme.accent)
                    }
                    Text("since \(first.date.formatted(.dateTime.day().month()))").font(.gw(13)).foregroundStyle(Theme.muted)
                }
                Chart {
                    ForEach(w) { e in
                        AreaMark(x: .value("Date", e.date), yStart: .value("Low", lo), yEnd: .value("Weight", Units.display(e.kg, unit: store.unit)))
                            .foregroundStyle(LinearGradient(colors: [Theme.accent.opacity(0.3), .clear], startPoint: .top, endPoint: .bottom))
                            .interpolationMethod(.monotone)
                        LineMark(x: .value("Date", e.date), y: .value("Weight", Units.display(e.kg, unit: store.unit)), series: .value("Line", "Daily"))
                            .interpolationMethod(.monotone).foregroundStyle(Theme.accent).lineStyle(StrokeStyle(lineWidth: 3))
                    }
                    let sorted = w.sorted { $0.date < $1.date }
                    let av = avg7(sorted)
                    ForEach(Array(sorted.enumerated()), id: \.offset) { i, e in
                        LineMark(x: .value("Date", e.date), y: .value("Weight", Units.display(av[i], unit: store.unit)), series: .value("Line", "7-day average"))
                            .interpolationMethod(.monotone).foregroundStyle(Theme.skin.ink).lineStyle(StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    }
                    if let t = target {
                        RuleMark(y: .value("Target", t)).foregroundStyle(Theme.good).lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                            .annotation(position: .top, alignment: .leading) { Text("Target").font(.gw(11, .bold)).foregroundStyle(Theme.good) }
                    }
                }
                .chartYScale(domain: lo...hi)
                .frame(height: 200)
            }
        }
        .card(tint: Theme.accent)
    }

    private var bmiCard: some View {
        let h = store.data.profile.heightCm / 100
        return VStack(alignment: .leading, spacing: 8) {
            GWLabel("BMI")
            if let kg = store.latestWeight, h > 0.5 {
                let bmi = kg / (h * h)
                let band = bmi < 18.5 ? "Underweight" : bmi < 25 ? "Healthy range" : bmi < 30 ? "Overweight" : "Obese range"
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(String(format: "%.1f", bmi)).font(.gwTitle(48))
                    Text(band).font(.gw(16, .semibold)).foregroundStyle(Theme.muted)
                }
                GeometryReader { g in
                    let x = min(1, max(0, (bmi - 15) / 25))
                    ZStack(alignment: .leading) {
                        LinearGradient(colors: [.blue, Theme.good, Theme.gold, Theme.hot], startPoint: .leading, endPoint: .trailing).clipShape(Capsule())
                        Circle().fill(.white).frame(width: 16, height: 16).shadow(radius: 3).offset(x: g.size.width * x - 8)
                    }
                }
                .frame(height: 10)
                Text("BMI doesn't know how much is muscle, so lifters often read higher than they look. Use it alongside your waist and photos.")
                    .font(.gw(13)).foregroundStyle(Theme.muted)
            } else {
                Text("Add a weigh-in and your height (in Settings) to see your BMI.").font(.gw(15)).foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func changeCard(_ W: [BodyWeight]) -> some View {
        let s = Theme.skin
        let u = store.unit
        let byWeek = Dictionary(grouping: W, by: { $0.date.weekStart }).sorted { $0.key < $1.key }.map { ($0.key, $0.value.sorted { $0.date < $1.date }) }
        let cal = Calendar.current
        let byMonth = Dictionary(grouping: W, by: { cal.date(from: cal.dateComponents([.year, .month], from: $0.date))! }).sorted { $0.key < $1.key }.map { ($0.key, $0.value.sorted { $0.date < $1.date }) }
        let chg = { (arr: [(Date, [BodyWeight])], i: Int) -> Double? in
            let end = arr[i].1.last!.kg, base = i > 0 ? arr[i - 1].1.last!.kg : arr[i].1.first!.kg
            return (i > 0 || arr[i].1.count > 1) ? end - base : nil
        }
        let span = W.last!.date.timeIntervalSince(W.first!.date) / 86400, tot = W.last!.kg - W.first!.kg
        let perWk: Double? = span >= 7 ? tot / (span / 7) : nil, perMo: Double? = span >= 28 ? tot / (span / 30.44) : nil
        let nowWk: Double? = byWeek.last?.0 == Date().weekStart ? chg(byWeek, byWeek.count - 1) : nil
        let nowMo: Double? = byMonth.last.map { cal.isDate($0.0, equalTo: Date(), toGranularity: .month) } == true ? chg(byMonth, byMonth.count - 1) : nil
        let src = wcMonthly ? byMonth : byWeek
        let list: [(String, Double)] = src.indices.compactMap { i in chg(src, i).map { (wcMonthly ? src[i].0.formatted(.dateTime.month(.wide)) : "w/c \(src[i].0.formatted(.dateTime.day().month(.abbreviated)))", $0) } }.suffix(wcMonthly ? 6 : 8).reversed()
        let mx = max(0.5, list.map { abs($0.1) }.max() ?? 0.5)
        let fm = { (v: Double) in (v < 0 ? "−" : v > 0 ? "+" : "") + Units.format((Units.display(abs(v), unit: u) * 10).rounded() / 10) }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Weight change").font(.gwTitle(20)).gwTitleCase()
                Spacer()
                Picker("", selection: $wcMonthly) { Text("Weekly").tag(false); Text("Monthly").tag(true) }.pickerStyle(.segmented).frame(width: 170)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                wc("This week", nowWk, "since last week", fm); wc("This month", nowMo, "since last month", fm)
                wc("Avg / week", perWk, "all time", fm); wc("Avg / month", perMo, "all time", fm)
            }
            if list.isEmpty {
                Text("Keep logging. Changes show here once you've weighed in across two \(wcMonthly ? "months" : "weeks").").font(.gw(13)).foregroundStyle(s.muted)
            }
            ForEach(list, id: \.0) { l, v in
                HStack(spacing: 8) {
                    Text(l).font(.gw(12.5)).foregroundStyle(s.muted).frame(width: 92, alignment: .leading)
                    GeometryReader { g in Capsule().fill(v < 0 ? s.accent : Theme.fg.opacity(0.3)).frame(width: max(4, g.size.width * abs(v) / mx)) }.frame(height: 8)
                    Text(v < 0 ? "\(fm(-v)) \(u) lost" : v > 0 ? "\(fm(v).dropFirst()) \(u) gained" : "no change").font(.gw(12.5, .semibold)).foregroundStyle(v < 0 ? s.accent : s.muted).frame(width: 96, alignment: .trailing)
                }
            }
        }
        .card()
    }
    private func wc(_ l: String, _ v: Double?, _ sub: String, _ fm: (Double) -> String) -> some View {
        let s = Theme.skin
        return VStack(alignment: .leading, spacing: 2) {
            Text(l.uppercased()).font(.gwLabel(10)).foregroundStyle(s.muted)
            (Text(v.map(fm) ?? "–").font(.gwNumber(22)).foregroundColor(v == nil ? s.ink : v! < 0 ? s.accent : s.muted) + Text(v == nil ? "" : " \(store.unit)").font(.gw(11)).foregroundColor(s.muted))
            Text(sub).font(.gw(11)).foregroundStyle(s.muted)
        }
        .padding(10).frame(maxWidth: .infinity, alignment: .leading).well(radius: 12)
    }

    @ViewBuilder private func waistCard(_ W: [BodyWeight]) -> some View {
        let WW = W.filter { $0.waist != nil }
        if let fw = WW.first, let lw = WW.last {
            let s = Theme.skin
            let show = { (cm: Double) in Units.format(((store.unit == "kg" ? cm : cm / 2.54) * 10).rounded() / 10) }
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Waist").font(.gwTitle(20)).gwTitleCase()
                    Spacer()
                    Text("\(show(lw.waist!)) \(wu) now" + (WW.count > 1 ? ", \(lw.waist! - fw.waist! <= 0 ? "−" : "+")\(show(abs(lw.waist! - fw.waist!))) \(wu) since \(fw.date.formatted(.dateTime.month(.abbreviated).day()))" : "")).font(.gw(13)).foregroundStyle(s.muted)
                }
                if WW.count > 1 {
                    Chart(WW) { e in
                        LineMark(x: .value("Date", e.date), y: .value("Waist", store.unit == "kg" ? e.waist! : e.waist! / 2.54)).foregroundStyle(Color(hex: 0xff6b6b)).lineStyle(StrokeStyle(lineWidth: 3)).interpolationMethod(.monotone)
                        PointMark(x: .value("Date", e.date), y: .value("Waist", store.unit == "kg" ? e.waist! : e.waist! / 2.54)).foregroundStyle(Color(hex: 0xff6b6b))
                    }
                    .chartYScale(domain: .automatic(includesZero: false)).frame(height: 160)
                } else { Text("One more measurement shows the graph.").font(.gw(13)).foregroundStyle(s.muted) }
            }
            .card()
        }
    }

    private func weeksList(_ W: [BodyWeight]) -> some View {
        let s = Theme.skin
        let weeks = Dictionary(grouping: W, by: { $0.date.weekStart }).sorted { $0.key < $1.key }.map { ($0.key, $0.value.sorted { $0.date < $1.date }) }
        let ordered = Array(weeks.enumerated().reversed())
        return VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(ordered.prefix(showAllWeeks ? ordered.count : 4)), id: \.offset) { i, g in
                let end = g.1.last!.kg, base = i > 0 ? weeks[i - 1].1.last!.kg : g.1.first!.kg
                let chg: Double? = (i > 0 || g.1.count > 1) ? end - base : nil
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("WEEK OF \(g.0.formatted(.dateTime.month(.abbreviated).day()).uppercased())").font(.gwTitle(17))
                        Spacer()
                        Text(chg.map { $0 < 0 ? "\(store.show(-$0)) \(store.unit) lost" : $0 > 0 ? "\(store.show($0)) \(store.unit) gained" : "no change" } ?? "–").font(.gwButton(15))
                            .foregroundStyle(chg.map { $0 < 0 ? s.accent : s.muted } ?? s.muted)
                    }
                    Rectangle().fill(s.accent).frame(height: 2)
                    ForEach(g.1.reversed()) { e in
                        let idx = W.firstIndex(of: e) ?? 0
                        let p: BodyWeight? = idx > 0 ? W[idx - 1] : nil
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(e.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())).font(.gw(15))
                                if let w = e.waist { Text("waist \(Units.format(((store.unit == "kg" ? w : w / 2.54) * 10).rounded() / 10)) \(wu)").font(.gw(12)).foregroundStyle(s.muted) }
                            }
                            Spacer()
                            Text("\(store.show(e.kg)) \(store.unit)").font(.gw(15.5, .bold))
                            if let p { Text((e.kg - p.kg > 0 ? "+" : e.kg - p.kg < 0 ? "−" : "±") + store.show(abs(e.kg - p.kg))).font(.gw(12.5)).foregroundStyle(e.kg < p.kg ? s.accent : s.muted).frame(width: 44, alignment: .trailing) }
                            Button("Delete") { store.undoable("Weigh-in deleted") { store.data.weights.removeAll { $0.id == e.id } } }
                                .font(.gw(12.5, .semibold)).foregroundStyle(s.muted).padding(.horizontal, 10).padding(.vertical, 5).background(Capsule().fill(Theme.fg.opacity(0.07)))
                        }
                    }
                }
            }
            if weeks.count > 4 {
                Button(showAllWeeks ? "Show fewer weeks" : "Show \(weeks.count - 4) older week\(weeks.count - 4 > 1 ? "s" : "")") { withAnimation { showAllWeeks.toggle() } }
                    .font(.gwButton(14)).foregroundStyle(s.accent).frame(maxWidth: .infinity)
            }
            Text("Red is lost, grey is gained. Trust the 7-day average over daily jumps.").font(.gw(12.5)).foregroundStyle(s.muted)
        }
    }
}
