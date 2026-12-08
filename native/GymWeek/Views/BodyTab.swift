import SwiftUI
import UIKit
import Charts

struct BodyTab: View {
    @EnvironmentObject var store: Store
    @State private var entry = ""
    @State private var date = Date()
    @State private var healthNote = ""
    @FocusState private var focused: Bool
    @State private var seg = UserDefaults.standard.integer(forKey: "bseg")   // Weight · Measure · Food

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GWHeader()
                GWTitle(text: "Body")
                SegmentPills(options: ["Weight", "Measure", "Food"], selection: $seg)
                switch seg {
                case 1: MeasureView()
                case 2: FoodView()
                default:
                    addCard
                    chartCard
                    bmiCard
                    history
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .gwScreen()
        .toolbar(.hidden, for: .navigationBar)
        .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { focused = false; UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) } } }
    }

    private var addCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            GWLabel("Weigh-in")
            HStack(spacing: 10) {
                HStack {
                    TextField("Weight", text: $entry).keyboardType(.decimalPad).focused($focused).font(.gwNumber(26))
                    Text(store.unit).font(.gw(15)).foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 14).frame(height: 54).well()
                DatePicker("", selection: $date, in: ...Date(), displayedComponents: .date).labelsHidden()
                Button("Add") {
                    guard let v = Double(entry.replacingOccurrences(of: ",", with: ".")), v > 20, v < 700 else { return }
                    store.addWeight(kg: Units.toKg(v, unit: store.unit), date: date)
                    entry = ""; focused = false
                }
                .buttonStyle(PillButtonStyle())
            }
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
                        LineMark(x: .value("Date", e.date), y: .value("Weight", Units.display(e.kg, unit: store.unit)))
                            .interpolationMethod(.monotone).foregroundStyle(Theme.accent).lineStyle(StrokeStyle(lineWidth: 3))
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

    private var history: some View {
        VStack(alignment: .leading, spacing: 10) {
            GWLabel("History")
            if store.data.weights.isEmpty { Text("No weigh-ins yet.").font(.gw(15)).foregroundStyle(Theme.muted) }
            ForEach(Array(store.data.weights.reversed().prefix(20))) { e in
                HStack {
                    Text(e.date.formatted(.dateTime.weekday(.abbreviated).day().month())).font(.gw(15))
                    Spacer()
                    Text("\(store.show(e.kg)) \(store.unit)").font(.gw(16, .bold)).monospacedDigit()
                    Button(role: .destructive) { store.data.weights.removeAll { $0.id == e.id } } label: { Image(systemName: "trash").foregroundStyle(Theme.muted) }
                        .buttonStyle(.borderless).accessibilityLabel("Delete weigh-in")
                }
            }
        }
        .card()
    }
}
