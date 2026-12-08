import SwiftUI
import UniformTypeIdentifiers

struct SettingsTab: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State private var importing = false
    @State private var message = ""
    @State private var confirmReset = false
    @State private var exportURL: URL?

    var body: some View {
        Form {
            Section("Profile") {
                TextField("Name", text: $store.data.profile.name)
                Picker("Version", selection: $store.data.profile.sex) {
                    Text("Men's").tag("m")
                    Text("Women's").tag("f")
                }
                HStack {
                    Text("Height")
                    Spacer()
                    TextField("cm", value: $store.data.profile.heightCm, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                    Text("cm").foregroundStyle(Theme.muted)
                }
                Stepper("Born \(String(store.data.profile.birthYear))", value: $store.data.profile.birthYear, in: 1930...2015)
                Picker("Goal", selection: $store.data.profile.goal) {
                    ForEach(Goal.allCases) { Text($0.label).tag($0) }
                }
                HStack {
                    Text("Target weight")
                    Spacer()
                    TextField("optional", text: Binding(
                        get: { store.data.profile.targetWeightKg.map { Units.format(Units.display($0, unit: store.unit)) } ?? "" },
                        set: { t in
                            let v = Double(t.replacingOccurrences(of: ",", with: "."))
                            store.data.profile.targetWeightKg = (v ?? 0) > 20 ? Units.toKg(v!, unit: store.unit) : nil
                        }
                    )).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90)
                    Text(store.unit).foregroundStyle(Theme.muted)
                }
            }

            Section("Look") {
                NavigationLink {
                    LookPicker()
                } label: {
                    HStack {
                        Text("Look")
                        Spacer()
                        Text("\(Theme.skin.emoji) \(Theme.skin.name)").foregroundStyle(Theme.muted)
                    }
                }
            }

            Section("Training") {
                Picker("Weights in", selection: $store.data.profile.unit) {
                    Text("kg").tag("kg")
                    Text("lb").tag("lb")
                }
                .pickerStyle(.segmented)
                Stepper("Default rest \(timeString(TimeInterval(store.data.profile.restSeconds)))", value: $store.data.profile.restSeconds, in: 30...600, step: 15)
                Picker("Workout order", selection: $store.data.profile.orderStyle) {
                    ForEach(OrderStyle.allCases) { Text($0.label).tag($0) }
                }
            }

            Section {
                Toggle("Apple Health", isOn: Binding(
                    get: { store.data.profile.healthOn },
                    set: { on in
                        if on {
                            Task {
                                let ok = await HealthService.shared.requestAccess()
                                store.data.profile.healthOn = ok
                                message = ok ? "Apple Health is on." : "Apple Health wasn't allowed. You can turn it on in the Health app › Sharing › Apps › Gym Week."
                            }
                        } else { store.data.profile.healthOn = false }
                    }))
                Button("Allow rest-timer notifications") { RestTimer.requestPermission(); message = "If you allowed it, rest alerts will also tap you on your Apple Watch." }
            } header: { Text("iPhone & Apple Watch") } footer: {
                Text("Finished workouts are saved to Health as Strength Training and count towards your Activity rings. Rest alerts appear on your Apple Watch when your phone is locked.")
            }

            Section {
                Button("Make a backup file") { exportURL = store.exportFile() }
                if let url = exportURL {
                    ShareLink(item: url) { Label("Save or send the backup", systemImage: "square.and.arrow.up") }
                }
                Button("Restore from a backup file") { importing = true }
                Button("Bring my data from the Gym Week website") { importing = true }
            } header: { Text("Your data") } footer: {
                Text("Everything is stored on this phone. Make a backup now and then and keep it in Files or iCloud Drive. To move from the website: open it, go to Settings › Backup data, save the file, then tap Bring my data and choose it. Your plan, workouts, every set, weigh-ins, name and look come across.")
            }

            if !message.isEmpty { Section { Text(message).font(.gw(13)) } }

            Section {
                Button("Start again from scratch", role: .destructive) { confirmReset = true }
            }

            Section {
                LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                Link("Privacy policy", destination: URL(string: "https://kangparwinder03-glitch.github.io/Gym-week-/privacy.html")!)
            }
        }
        .gwScreen()
        .navigationTitle("Settings")
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { r in
            if case .success(let url) = r { message = store.importFile(url) ? "Done. Your data is in." : "That file isn't a Gym Week backup." }
        }
        .confirmationDialog("Delete all your workouts, weigh-ins and settings?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Delete everything", role: .destructive) { store.resetEverything() }
        } message: { Text("Make a backup first if you might want them back.") }
    }
}
