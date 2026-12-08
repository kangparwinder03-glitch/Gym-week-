import SwiftUI
import UniformTypeIdentifiers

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
    @State private var importing = false
    @State private var importFailed = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { i in
                    Capsule().fill(i <= page ? Theme.accent : Theme.fg.opacity(0.15)).frame(height: 4)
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
        .background(GWBackground())
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()
            Image(systemName: "dumbbell.fill").font(.system(size: 54)).foregroundStyle(Theme.gradient).shadow(color: Theme.accent.opacity(0.7), radius: 16)
            Text(Theme.upperTitles ? "GYM WEEK" : "Gym Week").font(.gwTitle(64)).shadow(color: Theme.hot.opacity(Theme.skin.glow * 0.6), radius: 16)
            Text("Plan your week, log every set in seconds, and get a target for every lift so you keep getting stronger.")
                .font(.gw(20)).foregroundStyle(Theme.muted)
            VStack(alignment: .leading, spacing: 10) {
                Label("Targets that move up as you do", systemImage: "arrow.up.right")
                Label("Rest timer on your iPhone and Apple Watch", systemImage: "applewatch")
                Label("Saves to Apple Health", systemImage: "heart.fill")
            }
            .font(.gw(17, .semibold))
            Spacer()
            Button { importing = true } label: {
                Label("I use the Gym Week website: bring my data", systemImage: "square.and.arrow.down")
                    .font(.gw(15, .semibold)).foregroundStyle(Theme.accent)
            }
            Text("On the website: Settings › Backup data, save the file, then choose it here.").font(.gw(13)).foregroundStyle(Theme.muted)
        }
        .padding(24)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { r in
            if case .success(let url) = r { importFailed = !store.importFile(url) }
        }
        .alert("That file isn't a Gym Week backup", isPresented: $importFailed) { Button("OK") {} }
    }

    private var about: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("What should we call you?").font(.gwTitle(40)).gwTitleCase()
            TextField("Your name", text: $name).focused($nameFocus)
                .font(.gw(22, .semibold)).padding(16).well()
                .textContentType(.givenName).submitLabel(.next)
            Text("Plans for").font(.gw(17, .semibold)).padding(.top, 8)
            Picker("Plans for", selection: Binding(get: { sex }, set: { sex = $0; store.data.profile.sex = $0; Theme.apply(store.data.profile) })) {
                Text("Men").tag("m")
                Text("Women").tag("f")
            }
            .pickerStyle(.segmented)
            Text("Women's plans put more focus on glutes and legs. You can change every exercise later.").font(.gw(13)).foregroundStyle(Theme.muted)
            Spacer()
        }
        .padding(24)
        .onAppear { nameFocus = true }
    }

    private var body2: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("About you").font(.gwTitle(40)).gwTitleCase()
            Picker("Units", selection: $unit) {
                Text("kg").tag("kg")
                Text("lb").tag("lb")
            }
            .pickerStyle(.segmented)
            VStack(alignment: .leading) {
                Text("Height: \(Int(height)) cm (\(Int(height / 30.48))′\(Int((height / 2.54).truncatingRemainder(dividingBy: 12)))″)").font(.gw(17, .semibold))
                Slider(value: $height, in: 140...210, step: 1)
            }
            HStack {
                TextField("Body weight (optional)", text: $weight).keyboardType(.decimalPad)
                    .font(.gw(20)).padding(14).well()
                Text(unit).foregroundStyle(Theme.muted)
            }
            Text("Used for your BMI and progress. It stays on your phone.").font(.gw(13)).foregroundStyle(Theme.muted)
            Spacer()
        }
        .padding(24)
    }

    private var plan: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Your plan").font(.gwTitle(40)).gwTitleCase()
            Text("Main goal").font(.gw(17, .semibold))
            ForEach(Goal.allCases) { g in
                Button { goal = g } label: {
                    HStack {
                        Text(g.label)
                        Spacer()
                        if goal == g { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent) }
                    }
                    .padding(14)
                    .background(goal == g ? Theme.accent.opacity(0.15) : Theme.card2, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(goal == g ? Theme.accent : Theme.fg.opacity(0.06)))
                }
                .buttonStyle(.plain)
            }
            Text("Days a week: \(days)").font(.gw(17, .semibold)).padding(.top, 6)
            Picker("Days a week", selection: $days) {
                ForEach(2...6, id: \.self) { Text("\($0)").tag($0) }
            }
            .pickerStyle(.segmented)
            Text(daysAbout).font(.gw(13)).foregroundStyle(Theme.muted)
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
