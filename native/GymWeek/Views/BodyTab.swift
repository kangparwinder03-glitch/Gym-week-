import SwiftUI
import Charts

struct BodyTab: View {
    @EnvironmentObject var store: Store
    @State private var entry = ""
    @State private var date = Date()
    @State private var healthNote = ""
    @FocusState private var focused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                addCard
                chartCard
                bmiCard
                history
            }
            .padding(16)
            .padding(.bottom, 80)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Body")
        .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { focused = false } } }
    }

    private var addCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("WEIGH-IN").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.muted)
            HStack(spacing: 10) {
                TextField("Weight", text: $entry).keyboardType(.decimalPad).focused($focused)
                    .font(.title2.weight(.bold)).padding(12).background(Theme.card2, in: RoundedRectangle(cornerRadius: 14))
                Text(store.unit).foregroundStyle(Theme.muted)
                DatePicker("", selection: $date, in: ...Date(), displayedComponents: .date).labelsHidden()
            }
            Button("Add") {
                guard let v = Double(entry.replacingOccurrences(of: ",", with: ".")), v > 20, v < 700 else { return }
                store.addWeight(kg: Units.toKg(v, unit: store.unit), date: date)
                entry = ""; focused = false
            }
            .buttonStyle(BigButtonStyle())
            if store.data.profile.healthOn {
                Button {
                    Task {
                        if let w = await HealthService.shared.latestWeight() {
                            store.addWeight(kg: w.kg, date: w.date)
                            healthNote = "Added \(store.show(w.kg)) \(store.unit) from Apple Health."
                        } else { healthNote = "No weight found in Apple Health." }
                    }
                } label: { Label("Get latest weight from Apple Health", systemImage: "heart.fill") }
                .font(.subheadline)
                if !healthNote.isEmpty { Text(healthNote).font(.caption).foregroundStyle(Theme.muted) }
            }
        }
        .card()
    }

    private var chartCard: some View {
        let w = store.data.weights
        return VStack(alignment: .leading, spacing: 10) {
            Text("TREND").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.muted)
            if w.count < 2 {
                Text("Add two weigh-ins to see your trend.").foregroundStyle(Theme.muted)
            } else {
                let vals = w.map { Units.display($0.kg, unit: store.unit) }
                let lo = (vals.min() ?? 0) - 2, hi = (vals.max() ?? 0) + 2
                Chart {
                    ForEach(w) { e in
                        LineMark(x: .value("Date", e.date), y: .value("Weight", Units.display(e.kg, unit: store.unit)))
                            .interpolationMethod(.monotone).foregroundStyle(Theme.accent)
                        PointMark(x: .value("Date", e.date), y: .value("Weight", Units.display(e.kg, unit: store.unit))).foregroundStyle(Theme.accent).symbolSize(20)
                    }
                    if let t = store.data.profile.targetWeightKg {
                        RuleMark(y: .value("Target", Units.display(t, unit: store.unit))).foregroundStyle(Theme.good).lineStyle(StrokeStyle(dash: [5, 4]))
                            .annotation(position: .top, alignment: .leading) { Text("Target").font(.caption2).foregroundStyle(Theme.good) }
                    }
                }
                .chartYScale(domain: lo...hi)
                .frame(height: 200)
                if let first = w.first, let last = w.last {
                    let ch = Units.display(last.kg - first.kg, unit: store.unit)
                    Text("\(ch >= 0 ? "+" : "")\(Units.format(ch)) \(store.unit) since \(first.date.formatted(.dateTime.day().month()))")
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
        .card()
    }

    private var bmiCard: some View {
        let h = store.data.profile.heightCm / 100
        return VStack(alignment: .leading, spacing: 8) {
            Text("BMI").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.muted)
            if let kg = store.latestWeight, h > 0.5 {
                let bmi = kg / (h * h)
                let band = bmi < 18.5 ? "Underweight" : bmi < 25 ? "Healthy range" : bmi < 30 ? "Overweight" : "Obese range"
                HStack(alignment: .firstTextBaseline) {
                    Text(String(format: "%.1f", bmi)).font(.system(size: 40, weight: .black, design: .rounded))
                    Text(band).foregroundStyle(Theme.muted)
                }
                Text("BMI doesn't know how much is muscle, so lifters often read higher than they look. Use it alongside your waist and photos.")
                    .font(.caption).foregroundStyle(Theme.muted)
            } else {
                Text("Add a weigh-in and your height (in You) to see your BMI.").foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("HISTORY").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Theme.muted)
            if store.data.weights.isEmpty { Text("No weigh-ins yet.").foregroundStyle(Theme.muted) }
            ForEach(Array(store.data.weights.reversed().prefix(20))) { e in
                HStack {
                    Text(e.date.formatted(.dateTime.weekday(.abbreviated).day().month()))
                    Spacer()
                    Text("\(store.show(e.kg)) \(store.unit)").monospacedDigit().fontWeight(.semibold)
                    Button(role: .destructive) { store.data.weights.removeAll { $0.id == e.id } } label: { Image(systemName: "trash") }
                        .buttonStyle(.borderless).accessibilityLabel("Delete weigh-in")
                }
            }
        }
        .card()
    }
}
