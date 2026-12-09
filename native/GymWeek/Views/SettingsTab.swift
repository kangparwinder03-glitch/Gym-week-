import SwiftUI
import UniformTypeIdentifiers

/// Settings, laid out like the website's: a titled panel with labelled groups of rounded rows.
struct SettingsTab: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State private var importing = false
    @State private var message = ""
    @State private var confirmReset = false
    @State private var exportURL: URL?
    @State private var editingProfile = false

    var body: some View {
        let s = Theme.skin
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Settings").font(.gwDisplay(30)).gwDayCase().modifier(Lean()).foregroundStyle(s.ink)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(s.muted)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(s.iconBg)).overlay(Circle().stroke(s.iconBorder))
                    }
                    .buttonStyle(.plain).accessibilityLabel("Close settings")
                }
                .padding(.bottom, 6)

                SettingsLabel("Profile")
                SettingsCard {
                    Button { withAnimation { editingProfile.toggle() } } label: {
                        HStack(spacing: 14) {
                            Text(String(store.data.profile.name.prefix(1)).uppercased())
                                .font(.gw(20, .bold)).foregroundStyle(.white)
                                .frame(width: 46, height: 46).background(Circle().fill(LinearGradient(colors: [s.accent, s.accentDeep], startPoint: .top, endPoint: .bottom)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(store.data.profile.name.isEmpty ? "Your name" : store.data.profile.name).font(.gw(19, .bold)).foregroundStyle(s.ink)
                                Text("\(store.data.profile.sex == "f" ? "Female" : "Male") · \(Int(store.data.profile.heightCm)) cm · born \(String(store.data.profile.birthYear))")
                                    .font(.gw(14)).foregroundStyle(s.muted)
                            }
                            Spacer()
                            Image(systemName: editingProfile ? "chevron.up" : "pencil").font(.system(size: 14, weight: .semibold)).foregroundStyle(s.muted)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if editingProfile {
                        Divider().overlay(s.line)
                        field("Name") { TextField("Your name", text: $store.data.profile.name).multilineTextAlignment(.trailing) }
                        field("Version") { SettingsSeg(options: [("m", "Men's"), ("f", "Women's")], selection: $store.data.profile.sex) }
                        field("Height") {
                            HStack(spacing: 4) {
                                TextField("cm", value: $store.data.profile.heightCm, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
                                Text("cm").foregroundStyle(s.muted)
                            }
                        }
                        field("Born") { Stepper(String(store.data.profile.birthYear), value: $store.data.profile.birthYear, in: 1930...2015).fixedSize() }
                        field("Goal") {
                            Picker("Goal", selection: $store.data.profile.goal) { ForEach(Goal.allCases) { Text($0.label).tag($0) } }.labelsHidden().tint(s.ink)
                        }
                        field("Target weight") {
                            HStack(spacing: 4) {
                                TextField("optional", text: Binding(
                                    get: { store.data.profile.targetWeightKg.map { Units.format(Units.display($0, unit: store.unit)) } ?? "" },
                                    set: { t in
                                        let v = Double(t.replacingOccurrences(of: ",", with: "."))
                                        store.data.profile.targetWeightKg = (v ?? 0) > 20 ? Units.toKg(v!, unit: store.unit) : nil
                                    })).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                                Text(store.unit).foregroundStyle(s.muted)
                            }
                        }
                    }
                }

                SettingsLabel("Look")
                NavigationLink { LookPicker() } label: {
                    SettingsCard {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Colours & effects").font(.gw(17, .semibold)).foregroundStyle(s.ink)
                                Text("Normal, Extra, Dark, Club, Golden, Fight, Zen, Blueprint, Arcade, Comic, Chalk and Gazette.").font(.gw(13.5)).foregroundStyle(s.muted).multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Text("\(s.emoji) \(s.name)").font(.gw(14, .semibold)).foregroundStyle(s.ink)
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(s.muted)
                        }
                    }
                }
                .buttonStyle(.plain)

                SettingsLabel("Units")
                SettingsCard {
                    row("Weights") { SettingsSeg(options: [("kg", "kg"), ("lb", "lb")], selection: $store.data.profile.unit) }
                    Divider().overlay(s.line)
                    row("Distance") { SettingsSeg(options: [("km", "km"), ("mi", "mi")], selection: Binding(get: { store.data.dist ?? "mi" }, set: { store.data.dist = $0 })) }
                }

                SettingsLabel("Training")
                SettingsCard {
                    row("Default rest") {
                        Stepper(timeString(TimeInterval(store.data.profile.restSeconds)), value: $store.data.profile.restSeconds, in: 30...600, step: 15).fixedSize()
                    }
                    Divider().overlay(s.line)
                    row("Workout order") {
                        Picker("Order", selection: $store.data.profile.orderStyle) { ForEach(OrderStyle.allCases) { Text($0.label).tag($0) } }.labelsHidden().tint(s.ink)
                    }
                    Divider().overlay(s.line)
                    row("Weekly walking goal") {
                        Stepper("\(store.walkGoalMin) min", value: Binding(get: { store.walkGoalMin }, set: { store.data.walkGoal = $0 }), in: 0...1000, step: 10).fixedSize()
                    }
                    Divider().overlay(s.line)
                    GearSettings()
                }

                SettingsLabel("iPhone & Apple Watch")
                SettingsCard {
                    Toggle(isOn: Binding(
                        get: { store.data.profile.healthOn },
                        set: { on in
                            if on {
                                Task {
                                    let ok = await HealthService.shared.requestAccess()
                                    store.data.profile.healthOn = ok
                                    message = ok ? "Apple Health is on." : "Apple Health wasn't allowed. You can turn it on in the Health app › Sharing › Apps › Gym Week."
                                }
                            } else { store.data.profile.healthOn = false }
                        })) { Text("Apple Health").font(.gw(17, .semibold)) }
                        .tint(s.accent)
                    Divider().overlay(s.line)
                    Button { RestTimer.requestPermission(); message = "If you allowed it, rest alerts will also tap you on your Apple Watch." } label: {
                        row("Rest-timer alerts") { Text("Allow").font(.gw(15, .semibold)).foregroundStyle(s.labelColor) }
                    }
                    .buttonStyle(.plain)
                }
                SettingsNote("Finished workouts are saved to Health as Strength Training and count towards your Activity rings. Rest alerts appear on your Apple Watch when your phone is locked.")

                SettingsLabel("Your data")
                SettingsCard {
                    Button { exportURL = store.exportFile() } label: { row("Backup data") { Image(systemName: "square.and.arrow.down").foregroundStyle(s.muted) } }.buttonStyle(.plain)
                    if let url = exportURL {
                        ShareLink(item: url) { Label("Save or send the backup", systemImage: "square.and.arrow.up").font(.gw(15, .semibold)).foregroundStyle(s.labelColor) }
                    }
                    Divider().overlay(s.line)
                    Button { importing = true } label: { row("Restore backup") { Image(systemName: "arrow.uturn.backward").foregroundStyle(s.muted) } }.buttonStyle(.plain)
                    Divider().overlay(s.line)
                    Button { importing = true } label: { row("Bring my data from the website") { Image(systemName: "globe").foregroundStyle(s.muted) } }.buttonStyle(.plain)
                }
                SettingsNote("Everything is stored on this phone. To move from the website: open it, go to Settings › Backup data, save the file, then tap Bring my data and choose it. Your plan, workouts, every set, weigh-ins, name and look come across.")
                if !message.isEmpty {
                    Text(message).font(.gw(14, .semibold)).foregroundStyle(s.ink).padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(s.labelColor.opacity(0.1)))
                }

                SettingsLabel("More")
                SettingsCard {
                    Link(destination: URL(string: "https://kangparwinder03-glitch.github.io/Gym-week-/privacy.html")!) {
                        row("Privacy policy") { Image(systemName: "arrow.up.right").foregroundStyle(s.muted) }
                    }
                    Divider().overlay(s.line)
                    row("Version") { Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0").foregroundStyle(s.muted) }
                }
                Button { confirmReset = true } label: {
                    Text("Start again from scratch").font(.gw(15, .semibold)).foregroundStyle(Color(hex: 0xff5a52))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(RoundedRectangle(cornerRadius: min(16, s.cardRadius)).stroke(Color(hex: 0xff5a52).opacity(0.5)))
                }
                .buttonStyle(.plain)
                .padding(.top, 10)
            }
            .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 40)
        }
        .gwScreen()
        .toolbar(.hidden, for: .navigationBar)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { r in
            if case .success(let url) = r { message = store.importFile(url) ? "Done. Your data is in." : "That file isn't a Gym Week backup." }
        }
        .confirmationDialog("Delete all your workouts, weigh-ins and settings?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Delete everything", role: .destructive) { store.resetEverything() }
        } message: { Text("Make a backup first if you might want them back.") }
    }

    private func row<V: View>(_ title: String, @ViewBuilder _ trailing: () -> V) -> some View {
        HStack {
            Text(title).font(.gw(17, .semibold)).foregroundStyle(Theme.ink)
            Spacer()
            trailing()
        }
        .frame(minHeight: 34)
        .contentShape(Rectangle())
    }
    private func field<V: View>(_ title: String, @ViewBuilder _ trailing: () -> V) -> some View {
        HStack {
            Text(title).font(.gw(15)).foregroundStyle(Theme.muted)
            Spacer()
            trailing().font(.gw(16, .semibold)).foregroundStyle(Theme.ink)
        }
        .frame(minHeight: 36)
    }
}

struct SettingsLabel: View {
    let text: String
    init(_ t: String) { text = t }
    var body: some View {
        Text(text.uppercased()).font(.gwLabel(12.5)).tracking(1.6).foregroundStyle(Theme.muted).padding(.top, 12).padding(.leading, 4)
    }
}

struct SettingsNote: View {
    let text: String
    init(_ t: String) { text = t }
    var body: some View { Text(text).font(.gw(13)).foregroundStyle(Theme.muted).padding(.horizontal, 6) }
}

/// A rounded group, like the website's settings rows.
struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        let s = Theme.skin
        let shape = RoundedRectangle(cornerRadius: min(16, s.cardRadius), style: .continuous)
        VStack(alignment: .leading, spacing: 10) { content }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    if let h = s.hardShadow { shape.fill(h).offset(x: 3, y: 3) }
                    shape.fill(s.isLight ? AnyShapeStyle(s.card) : AnyShapeStyle(Color.white.opacity(0.035)))
                }
            }
            .overlay(shape.stroke(s.isLight || s.hardShadow != nil ? s.cardBorder : Color.white.opacity(0.07), lineWidth: s.hardShadow != nil ? 2 : 1))
    }
}

/// The website's two-option switch with the selected side in the accent colour.
struct SettingsSeg: View {
    let options: [(String, String)]
    @Binding var selection: String
    var body: some View {
        let s = Theme.skin
        HStack(spacing: 2) {
            ForEach(options, id: \.0) { o in
                Button { selection = o.0 } label: {
                    Text(o.1).font(.gw(15, .bold)).foregroundStyle(selection == o.0 ? s.ink : s.muted)
                        .frame(minWidth: 54, minHeight: 34)
                        .background {
                            if selection == o.0 {
                                RoundedRectangle(cornerRadius: min(10, s.pillRadius)).fill(s.accent.opacity(s.isLight ? 0.2 : 0.35))
                                    .overlay(RoundedRectangle(cornerRadius: min(10, s.pillRadius)).stroke(s.accent.opacity(0.6)))
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: min(12, s.pillRadius + 2)).fill(Theme.fg.opacity(0.05)))
    }
}
