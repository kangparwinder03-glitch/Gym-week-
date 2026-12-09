import SwiftUI
import Charts
import UIKit

// MARK: - Body › Food: type what you ate, get calories, macros and a grade.

struct FoodView: View {
    @EnvironmentObject var store: Store
    @State private var day = Date().dayStart
    @State private var draft = ""
    @State private var mealType = Food.autoMeal()
    @State private var editCfg = false
    @FocusState private var focused: Bool

    var body: some View {
        let s = Theme.skin
        let key = Food.iso(day)
        let meals = store.data.food?[key] ?? []
        let T = Food.sum(meals.flatMap(\.items))
        VStack(spacing: 12) {
            if let t = Food.targets(store.data), !editCfg {
                VStack(spacing: 12) {
                    HStack {
                        Button { day = day.adding(days: -1) } label: { Image(systemName: "chevron.left") }.buttonStyle(IconButtonStyle())
                        Spacer()
                        Text(day == Date().dayStart ? "TODAY" : day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)).uppercased()).font(.gwLabel(18)).tracking(0.6)
                        Spacer()
                        Button { day = day.adding(days: 1) } label: { Image(systemName: "chevron.right") }.buttonStyle(IconButtonStyle()).disabled(day >= Date().dayStart).opacity(day >= Date().dayStart ? 0.3 : 1)
                    }
                    HStack(spacing: 14) {
                        ring(T.k, Double(t.kcal))
                        VStack(spacing: 8) {
                            bar("Protein", T.p, t.p, 0x3fb8a8, "g")
                            bar("Carbs", T.c, t.c, 0xf2b705, "g")
                            bar("Fat", T.f, t.f, 0xff8a3d, "g")
                            bar("Fibre", T.fi, t.fi, 0x8bc34a, "g")
                        }
                    }
                    HStack {
                        Text("\(Int(T.k.rounded())) / \(t.kcal) kcal eaten").font(.gw(12.5)).foregroundStyle(s.muted)
                        Spacer()
                        if !meals.isEmpty {
                            let g = Food.grade(meals.flatMap(\.items))
                            HStack(spacing: 5) { Text("Day").font(.gw(12.5)).foregroundStyle(s.muted); gradeBox(g.g, small: true) }
                        }
                    }
                }
                .card()
                addCard(t)
                ForEach(["Breakfast", "Lunch", "Dinner", "Snack"], id: \.self) { type in
                    let ms = meals.filter { $0.type == type }
                    if !ms.isEmpty { mealCard(type, ms, key: key) }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your targets").font(.gw(15, .bold))
                    Text("\(t.kcal) kcal · \(t.p) g protein · \(t.c) g carbs · \(t.f) g fat. \(t.goal). Worked out from your height, age, activity and latest weigh-in (maintenance about \(t.tdee) kcal).")
                        .font(.gw(13)).foregroundStyle(s.muted)
                    Button("Change my targets") { editCfg = true }.font(.gw(14, .bold)).foregroundStyle(s.accent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
            } else {
                FoodSetup(done: { editCfg = false })
            }
        }
    }

    private func addCard(_ t: Food.Targets) -> some View {
        let s = Theme.skin
        let pr = Food.parse(draft)
        let recent = recentMeals()
        return VStack(alignment: .leading, spacing: 10) {
            Text("What did you eat?").font(.gwDisplay(22)).gwDayCase()
            TextField("e.g. 2 eggs, 2 slices of toast and a banana", text: $draft, axis: .vertical)
                .lineLimit(2...4).font(.gw(16)).focused($focused)
                .padding(12).well()
            HStack(spacing: 4) {
                ForEach(["Breakfast", "Lunch", "Dinner", "Snack"], id: \.self) { m in
                    Button { mealType = m } label: {
                        Text(m).font(.gw(13, .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .foregroundStyle(mealType == m ? s.onAccent : s.muted)
                            .background(RoundedRectangle(cornerRadius: 10).fill(mealType == m ? AnyShapeStyle(s.accent) : AnyShapeStyle(Color.clear)))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(mealType == m ? s.accent : s.line))
                    }
                    .buttonStyle(.plain)
                }
            }
            if !pr.items.isEmpty {
                let T = Food.sum(pr.items), g = Food.grade(pr.items)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        gradeBox(g.g, small: false)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(Int(T.k)) kcal · \(Int(T.p.rounded())) g protein").font(.gw(16, .bold))
                            Text(g.why).font(.gw(12.5)).foregroundStyle(s.muted)
                        }
                    }
                    ForEach(pr.items) { i in
                        HStack {
                            Text(i.n.capitalized).font(.gw(13.5, .semibold))
                            Text("\(Int(i.g)) g").font(.gw(12)).foregroundStyle(s.muted)
                            Spacer()
                            Text("\(Int(i.k)) kcal · \(Units.format(i.p)) g P").font(.gw(12.5)).foregroundStyle(s.muted)
                        }
                    }
                    if !pr.unknown.isEmpty {
                        Text("Didn't recognise: \(pr.unknown.joined(separator: ", ")). Try a simpler name or add grams.").font(.gw(12)).foregroundStyle(Color(hex: 0xff8a3d))
                    }
                }
                .padding(10).background(RoundedRectangle(cornerRadius: 12).fill(Theme.fg.opacity(0.04)))
            }
            Button("Add to \(mealType.lowercased())") { add(pr.items) }
                .buttonStyle(BigButtonStyle()).disabled(pr.items.isEmpty).opacity(pr.items.isEmpty ? 0.5 : 1)
            if !recent.isEmpty && draft.isEmpty {
                GWLabel("Again")
                FlowLayout(spacing: 6) {
                    ForEach(recent, id: \.txt) { m in
                        Button { draft = m.txt } label: {
                            Text(m.txt).font(.gw(12.5, .semibold)).lineLimit(1).foregroundStyle(s.ink)
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(Capsule().fill(Theme.fg.opacity(0.06)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text("Works offline from a list of everyday foods. Add grams for accuracy, like \"chicken breast 200g\".").font(.gw(11.5)).foregroundStyle(s.muted)
        }
        .card()
    }

    private func add(_ items: [FoodItem]) {
        guard !items.isEmpty else { return }
        let key = Food.iso(day)
        var all = store.data.food ?? [:]
        all[key, default: []].append(Meal(type: mealType, txt: draft.trimmingCharacters(in: .whitespacesAndNewlines), items: items))
        let cut = Food.iso(Date().adding(days: -120))
        all = all.filter { $0.key >= cut }
        store.data.food = all
        draft = ""; focused = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func recentMeals() -> [Meal] {
        var out: [Meal] = [], seen = Set<String>()
        for k in (store.data.food ?? [:]).keys.sorted(by: >) {
            for m in (store.data.food?[k] ?? []).reversed() {
                let t = m.txt.lowercased()
                if !t.isEmpty && !seen.contains(t) && out.count < 8 { seen.insert(t); out.append(m) }
            }
        }
        return out
    }

    private func mealCard(_ type: String, _ ms: [Meal], key: String) -> some View {
        let s = Theme.skin
        let T = Food.sum(ms.flatMap(\.items))
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(type.uppercased()).font(.gwLabel(15)).tracking(0.8)
                Spacer()
                Text("\(Int(T.k)) kcal · \(Int(T.p.rounded())) g protein").font(.gw(12.5)).foregroundStyle(s.muted)
            }
            ForEach(ms) { m in
                HStack(alignment: .top, spacing: 10) {
                    gradeBox(Food.grade(m.items).g, small: true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(m.txt).font(.gw(14.5, .semibold))
                        Text(m.items.map { "\($0.n) \(Int($0.g)) g" }.joined(separator: " · ")).font(.gw(11.5)).foregroundStyle(s.muted)
                    }
                    Spacer()
                    Text("\(Int(Food.sum(m.items).k))").font(.gwNumber(16))
                    Button { remove(m, key: key) } label: { Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(s.muted) }
                        .buttonStyle(.plain).accessibilityLabel("Delete \(m.txt)")
                }
            }
        }
        .card()
    }

    private func remove(_ m: Meal, key: String) {
        var all = store.data.food ?? [:]
        all[key]?.removeAll { $0.id == m.id }
        if all[key]?.isEmpty == true { all[key] = nil }
        store.data.food = all
    }

    private func gradeBox(_ g: String, small: Bool) -> some View {
        Text(g).font(.custom("Anton-Regular", size: small ? 14 : 22)).foregroundStyle(Color(hex: 0x0b0b0c))
            .frame(width: small ? 24 : 38, height: small ? 24 : 38)
            .background(RoundedRectangle(cornerRadius: small ? 7 : 10).fill(Color(hex: Food.gradeColor[g] ?? 0x8bc34a)))
    }

    private func ring(_ v: Double, _ t: Double) -> some View {
        let p = min(1, t > 0 ? v / t : 0), left = Int((t - v).rounded())
        return ZStack {
            Circle().stroke(Theme.fg.opacity(0.08), lineWidth: 12)
            Circle().trim(from: 0, to: p).stroke(v > t * 1.05 ? Color(hex: 0xff8a3d) : Theme.skin.accent, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text("\(abs(left))").font(.custom("Anton-Regular", size: 28)).foregroundStyle(Theme.skin.ink)
                Text(left >= 0 ? "KCAL LEFT" : "KCAL OVER").font(.gwLabel(10)).foregroundStyle(Theme.skin.muted)
            }
        }
        .frame(width: 120, height: 120)
    }

    private func bar(_ lab: String, _ v: Double, _ t: Int, _ c: UInt32, _ u: String) -> some View {
        let over = t > 0 && v > Double(t) * 1.08
        return VStack(spacing: 3) {
            HStack {
                Text(lab).font(.gw(12.5, .semibold))
                Spacer()
                (Text("\(Int(v.rounded()))").bold().foregroundColor(over ? Color(hex: 0xff8a3d) : Theme.skin.ink) + Text(" / \(t)\(u)")).font(.gw(12)).foregroundStyle(Theme.skin.muted)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.fg.opacity(0.08))
                    Capsule().fill(Color(hex: c)).frame(width: g.size.width * min(1, t > 0 ? v / Double(t) : 0))
                }
            }
            .frame(height: 8)
        }
    }
}

struct FoodSetup: View {
    @EnvironmentObject var store: Store
    let done: () -> Void
    @State private var h = ""
    @State private var age = ""
    @State private var act = 1.55
    @State private var goal = "cut"

    var body: some View {
        let s = Theme.skin
        VStack(alignment: .leading, spacing: 12) {
            Text("Set your targets").font(.gwDisplay(24)).gwDayCase()
            Text("Asked once. Your calories and protein are worked out from these and your latest weigh-in.").font(.gw(13.5)).foregroundStyle(s.muted)
            HStack(spacing: 10) {
                field("Height (cm)", $h, "e.g. 180")
                field("Age", $age, "e.g. 32")
            }
            GWLabel("How active are you?")
            ForEach(Food.acts, id: \.0) { a in choice(a.1, act == a.0) { act = a.0 } }
            GWLabel("Your goal")
            ForEach(Food.goals, id: \.0) { g in choice(g.1, goal == g.0) { goal = g.0 } }
            Button("Save my targets") {
                let hv = Double(h) ?? store.data.profile.heightCm
                let av = Int(age) ?? max(14, Calendar.current.component(.year, from: Date()) - store.data.profile.birthYear)
                store.data.foodCfg = FoodCfg(h: min(230, max(120, hv)), age: min(90, max(14, av)), act: act, goal: goal)
                done()
            }
            .buttonStyle(BigButtonStyle())
        }
        .card()
        .onAppear {
            let c = store.data.foodCfg
            h = String(Int(c?.h ?? store.data.profile.heightCm))
            age = String(c?.age ?? max(14, Calendar.current.component(.year, from: Date()) - store.data.profile.birthYear))
            act = c?.act ?? 1.55; goal = c?.goal ?? "cut"
        }
    }

    private func field(_ l: String, _ b: Binding<String>, _ ph: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(l.uppercased()).font(.gwLabel(11)).foregroundStyle(Theme.skin.muted)
            TextField(ph, text: b).keyboardType(.numberPad).font(.gw(17, .semibold)).padding(.horizontal, 12).frame(height: 46).well()
        }
    }

    private func choice(_ t: String, _ on: Bool, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack {
                Image(systemName: on ? "largecircle.fill.circle" : "circle").foregroundStyle(on ? Theme.skin.accent : Theme.skin.muted)
                Text(t).font(.gw(14.5)).foregroundStyle(Theme.skin.ink)
                Spacer()
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Body › Measurements

struct MeasureView: View {
    @EnvironmentObject var store: Store
    var showPhotos = true
    @State private var sel = "waist"
    @State private var adding = false

    var body: some View {
        let s = Theme.skin
        let u = store.unit
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Measurements").font(.gwDisplay(24)).gwDayCase()
                    Spacer()
                    Button("+ Add") { adding = true }.buttonStyle(PillButtonStyle())
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(Meas.sites, id: \.0) { site in
                        let ser = Meas.series(store.data, site.0)
                        Button { sel = site.0 } label: { tile(site.0, ser, on: sel == site.0) }.buttonStyle(.plain)
                    }
                }
            }
            .card()
            let ser = Meas.series(store.data, sel)
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(Meas.name(sel)).font(.gwDisplay(22)).gwDayCase()
                    Spacer()
                    if let l = ser.last { Text("\(Units.format(Meas.show(sel, l.v, unit: u))) \(Meas.unitOf(sel, unit: u))").font(.gwNumber(22)) }
                }
                if ser.count >= 2 {
                    Chart(Array(ser.enumerated()), id: \.offset) { _, p in
                        LineMark(x: .value("Day", Food.date(p.d) ?? Date()), y: .value(Meas.name(sel), Meas.show(sel, p.v, unit: u)))
                            .foregroundStyle(s.accent).lineStyle(StrokeStyle(lineWidth: 3)).interpolationMethod(.monotone)
                        PointMark(x: .value("Day", Food.date(p.d) ?? Date()), y: .value(Meas.name(sel), Meas.show(sel, p.v, unit: u))).foregroundStyle(s.accent)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 180)
                    let d = ser.last!.v - ser.first!.v
                    Text("Since \(Food.date(ser.first!.d)?.formatted(.dateTime.day().month(.abbreviated).year()) ?? ser.first!.d): ").font(.gw(13)).foregroundColor(s.muted)
                        + Text(change(sel, d)).font(.gw(13, .bold)).foregroundColor(color(sel, d))
                } else {
                    Text(ser.isEmpty ? "No \(Meas.name(sel).lowercased()) measurements yet. Tap + Add." : "One measurement so far. Add another in a week or two to see the change.")
                        .font(.gw(13.5)).foregroundStyle(s.muted)
                }
                Text("Measure first thing in the morning, same spot each time. Waist at the belly button, arms flexed at the widest point.").font(.gw(11.5)).foregroundStyle(s.muted)
            }
            .card()
            if showPhotos { PhotosSection() }
        }
        .sheet(isPresented: $adding) { MeasureEntrySheet().presentationDetents([.large]) }
    }

    private func change(_ k: String, _ d: Double) -> String {
        let v = k == "bodyfat" ? d : Meas.show(k, d, unit: store.unit)
        return (v > 0.05 ? "▲ " : v < -0.05 ? "▼ " : "") + Units.format(abs(v)) + (k == "bodyfat" ? " pts" : " " + Meas.unitOf(k, unit: store.unit))
    }
    private func color(_ k: String, _ d: Double) -> Color {
        if abs(d) < 0.05 || Meas.dir(k) == 0 { return Theme.skin.muted }
        return (d > 0) == (Meas.dir(k) > 0) ? Color(hex: 0x3ecf6e) : Color(hex: 0xff8a3d)
    }

    private func tile(_ k: String, _ ser: [(d: String, v: Double)], on: Bool) -> some View {
        let s = Theme.skin
        return VStack(alignment: .leading, spacing: 2) {
            Text(Meas.name(k).uppercased()).font(.gwLabel(10.5)).foregroundStyle(s.muted).lineLimit(1)
            Text(ser.last.map { Units.format(Meas.show(k, $0.v, unit: store.unit)) } ?? "–").font(.gwNumber(20)).foregroundStyle(s.ink)
            if ser.count >= 2 {
                let d = ser.last!.v - ser.first!.v
                Text(change(k, d)).font(.gw(10.5, .bold)).foregroundStyle(color(k, d)).lineLimit(1).minimumScaleFactor(0.7)
            } else {
                Text(Meas.unitOf(k, unit: store.unit)).font(.gw(10.5)).foregroundStyle(s.muted)
            }
        }
        .padding(9).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(on ? s.accent.opacity(0.14) : Theme.fg.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(on ? s.accent : Theme.fg.opacity(0.06)))
    }
}

struct MeasureEntrySheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var vals: [String: String] = [:]
    @State private var date = Date()

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                Section("Fill in what you measured") {
                    ForEach(Meas.sites, id: \.0) { site in
                        HStack {
                            Text(site.1)
                            Spacer()
                            TextField(Meas.series(store.data, site.0).last.map { Units.format(Meas.show(site.0, $0.v, unit: store.unit)) } ?? "–",
                                      text: Binding(get: { vals[site.0] ?? "" }, set: { vals[site.0] = $0 }))
                                .keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90)
                            Text(Meas.unitOf(site.0, unit: store.unit)).foregroundStyle(.secondary).frame(width: 26, alignment: .leading)
                        }
                    }
                }
            }
            .navigationTitle("Measurements")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() } }
            }
        }
    }

    private func save() {
        var v: [String: Double] = [:]
        for (k, t) in vals {
            if let x = Double(t.replacingOccurrences(of: ",", with: ".")), x > 0 { v[k] = Meas.toStore(k, x, unit: store.unit) }
        }
        guard !v.isEmpty else { dismiss(); return }
        let d = Food.iso(date)
        var all = store.data.meas ?? []
        if let i = all.firstIndex(where: { $0.d == d }) { all[i].v.merge(v) { _, n in n } } else { all.append(MeasEntry(d: d, v: v)) }
        store.data.meas = all.sorted { $0.d < $1.d }
        dismiss()
    }
}
