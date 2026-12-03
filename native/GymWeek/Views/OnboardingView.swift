import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: Store
    @State private var page = 0
    @State private var name = ""
    @State private var sex = "m"
    @State private var unit = "kg"
    @State private var height: Double = 175
    @State private var weight = ""
    @State private var goal: Goal = .muscle
    @State private var days = 4
    @FocusState private var nameFocus: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { i in
                    Capsule().fill(i <= page ? Theme.accent : Color.white.opacity(0.15)).frame(height: 4)
                }
            }
            .padding(.horizontal, 24).padding(.top, 12)

            TabView(selection: $page) {
                welcome.tag(0)
                about.tag(1)
                body2.tag(2)
                plan.tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut, value: page)

            Button(page == 3 ? "Build my plan" : "Next") {
                nameFocus = false
                if page < 3 { page += 1 } else { finish() }
            }
            .buttonStyle(BigButtonStyle())
            .padding(24)
            .disabled(page == 1 && name.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .background(Theme.bg.ignoresSafeArea())
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()
            Image(systemName: "dumbbell.fill").font(.system(size: 54)).foregroundStyle(Theme.gradient)
            Text("Gym Week").font(.system(size: 52, weight: .black, design: .rounded))
            Text("Plan your week, log every set in seconds, and get a target for every lift so you keep getting stronger.")
                .font(.title3).foregroundStyle(Theme.muted)
            VStack(alignment: .leading, spacing: 10) {
                Label("Targets that move up as you do", systemImage: "arrow.up.right")
                Label("Rest timer on your iPhone and Apple Watch", systemImage: "applewatch")
                Label("Saves to Apple Health", systemImage: "heart.fill")
            }
            .font(.headline)
            Spacer()
        }
        .padding(24)
    }

    private var about: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("What should we call you?").font(.largeTitle.weight(.black))
            TextField("Your name", text: $name).focused($nameFocus)
                .font(.title2.weight(.semibold)).padding(16).background(Theme.card2, in: RoundedRectangle(cornerRadius: 16))
                .textContentType(.givenName).submitLabel(.next)
            Text("Plans for").font(.headline).padding(.top, 8)
            Picker("Plans for", selection: $sex) {
                Text("Men").tag("m")
                Text("Women").tag("f")
            }
            .pickerStyle(.segmented)
            Text("Women's plans put more focus on glutes and legs. You can change every exercise later.").font(.footnote).foregroundStyle(Theme.muted)
            Spacer()
        }
        .padding(24)
        .onAppear { nameFocus = true }
    }

    private var body2: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("About you").font(.largeTitle.weight(.black))
            Picker("Units", selection: $unit) {
                Text("kg").tag("kg")
                Text("lb").tag("lb")
            }
            .pickerStyle(.segmented)
            VStack(alignment: .leading) {
                Text("Height: \(Int(height)) cm (\(Int(height / 30.48))′\(Int((height / 2.54).truncatingRemainder(dividingBy: 12)))″)").font(.headline)
                Slider(value: $height, in: 140...210, step: 1)
            }
            HStack {
                TextField("Body weight (optional)", text: $weight).keyboardType(.decimalPad)
                    .font(.title3).padding(14).background(Theme.card2, in: RoundedRectangle(cornerRadius: 14))
                Text(unit).foregroundStyle(Theme.muted)
            }
            Text("Used for your BMI and progress. It stays on your phone.").font(.footnote).foregroundStyle(Theme.muted)
            Spacer()
        }
        .padding(24)
    }

    private var plan: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Your plan").font(.largeTitle.weight(.black))
            Text("Main goal").font(.headline)
            ForEach(Goal.allCases) { g in
                Button { goal = g } label: {
                    HStack {
                        Text(g.label)
                        Spacer()
                        if goal == g { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent) }
                    }
                    .padding(14)
                    .background(goal == g ? Theme.accent.opacity(0.15) : Theme.card2, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
            Text("Days a week: \(days)").font(.headline).padding(.top, 6)
            Picker("Days a week", selection: $days) {
                ForEach(2...6, id: \.self) { Text("\($0)").tag($0) }
            }
            .pickerStyle(.segmented)
            Text(daysAbout).font(.footnote).foregroundStyle(Theme.muted)
            Spacer()
        }
        .padding(24)
    }

    private var daysAbout: String {
        switch days {
        case ...3: return "Full-body workouts: every muscle each session."
        case 4: return "Upper and lower body, twice each."
        case 5: return "Push, pull, legs, then upper and lower."
        default: return "Push, pull, legs, twice a week."
        }
    }

    private func finish() {
        var p = store.data.profile
        p.name = name.trimmingCharacters(in: .whitespaces)
        p.sex = sex
        p.unit = unit
        p.heightCm = height
        p.goal = goal
        p.restSeconds = goal == .strength ? 180 : goal == .fatLoss ? 75 : 120
        p.onboarded = true
        store.data.plan = Templates.plan(daysPerWeek: days, sex: sex)
        if let w = Double(weight.replacingOccurrences(of: ",", with: ".")), w > 20 {
            store.addWeight(kg: Units.toKg(w, unit: unit))
        }
        store.data.profile = p
        RestTimer.requestPermission()
    }
}
