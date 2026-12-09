import SwiftUI

struct PlanView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var showTemplates = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GWTitle(text: "Your week").padding(.top, 8)
                Text("Tap a day to change its exercises, use a ready-made routine, or sort it into the best order.")
                    .font(.gw(15)).foregroundStyle(Theme.muted)
                ForEach(0..<7, id: \.self) { i in
                    let d = store.planDay(i)
                    NavigationLink { DayEditorView(dayIndex: i) } label: {
                        HStack(spacing: 14) {
                            PlateView(color: Theme.dayColor(d), fill: d.isRest ? 0 : 1, rest: d.isRest, selected: false).frame(width: 44, height: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(dayNamesLong[i].uppercased()).font(.gwLabel(12)).tracking(1.3).foregroundStyle(Theme.muted)
                                Text(d.isRest ? "Rest" : d.title).font(.gwTitle(22)).gwTitleCase()
                                    .foregroundStyle(d.isRest ? Theme.muted : Theme.ink)
                                if !d.isRest {
                                    Text(d.exercises.map(\.name).prefix(3).joined(separator: " · ") + (d.exercises.count > 3 ? " +\(d.exercises.count - 3)" : ""))
                                        .font(.gw(13)).foregroundStyle(Theme.muted).lineLimit(1)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                        }
                        .card(tint: d.isRest ? nil : Theme.dayColor(d), padding: 14)
                    }
                    .buttonStyle(.plain)
                }
                Button { showTemplates = true } label: { Label("Start a new weekly plan", systemImage: "wand.and.stars") }
                    .buttonStyle(BigButtonStyle(filled: false))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .gwScreen()
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        .confirmationDialog("New weekly plan", isPresented: $showTemplates, titleVisibility: .visible) {
            ForEach([2, 3, 4, 5, 6], id: \.self) { n in
                Button("\(n) days a week") { store.data.plan = Templates.plan(daysPerWeek: n, sex: store.data.profile.sex) }
            }
        } message: { Text("This replaces your current plan. Your logged workouts are kept.") }
    }
}

struct DayEditorView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let dayIndex: Int
    @State private var day: PlanDay = PlanDay(id: 0, title: "", isRest: true)
    @State private var loaded = false
    @State private var showPicker = false
    @State private var showRoutines = false
    @State private var showOrder = false

    var body: some View {
        Form {
            Section {
                TextField("Name, e.g. Push A", text: $day.title)
                Toggle("Rest day", isOn: $day.isRest)
            } header: { Text(dayNamesLong[dayIndex]) }

            if !day.isRest {
                Section {
                    ForEach($day.exercises) { $p in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(p.name).font(.gw(17, .semibold))
                            HStack {
                                Stepper("\(p.sets) sets", value: $p.sets, in: 1...10).fixedSize()
                                Spacer()
                                Menu("\(p.repLo)–\(p.repHi) reps") {
                                    let rec = RepRec.rec(p.name)
                                    Button("Suggested: \(rec.lo)–\(rec.hi) reps (\(rec.why))") { p.repLo = rec.lo; p.repHi = rec.hi }
                                    ForEach([(3, 5), (4, 6), (6, 8), (6, 10), (8, 12), (10, 15), (12, 20), (15, 25)], id: \.0) { r in
                                        Button("\(r.0)–\(r.1) reps") { p.repLo = r.0; p.repHi = r.1 }
                                    }
                                }
                            }
                            .font(.gw(15))
                            HStack {
                                let partner = (store.data.supersets?[day.title] ?? []).first { $0.contains(p.name) }.map { $0[0] == p.name ? $0[1] : $0[0] }
                                Menu(partner.map { "Superset with \($0)" } ?? "Superset: none") {
                                    Button("None") { store.setSuperset(p.name, with: nil, title: day.title) }
                                    ForEach(day.exercises.filter { $0.name != p.name }) { o in
                                        Button(o.name) { store.setSuperset(p.name, with: o.name, title: day.title) }
                                    }
                                }
                                .font(.gw(13.5, .semibold))
                                Spacer()
                            }
                        }
                    }
                    .onDelete { day.exercises.remove(atOffsets: $0) }
                    .onMove { day.exercises.move(fromOffsets: $0, toOffset: $1) }
                    Button { showPicker = true } label: { Label("Add exercise", systemImage: "plus") }
                } header: { Text("Exercises") } footer: { Text("Drag to reorder, swipe to remove.") }

                Section {
                    if day.exercises.count >= 2 {
                        Button { save(); showOrder = true } label: { Label("Sort my workout", systemImage: "sparkles") }
                    }
                    Button { showRoutines = true } label: { Label("Use a ready-made routine", systemImage: "list.bullet.rectangle") }
                }
            }
        }
        .environment(\.editMode, .constant(.active))
        .gwScreen()
        .navigationTitle(day.isRest ? "Rest" : (day.title.isEmpty ? "Workout" : day.title))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { save(); dismiss() } } }
        .onAppear { if !loaded { day = store.planDay(dayIndex); loaded = true } }
        .onDisappear(perform: save)
        .sheet(isPresented: $showPicker) {
            LibraryPicker(title: "Add exercise") { e in
                if !day.exercises.contains(where: { $0.name == e.name }) {
                    day.exercises.append(PlannedExercise(name: e.name, sets: e.sets, repLo: e.repLo, repHi: e.repHi))
                }
            }
        }
        .sheet(isPresented: $showRoutines) {
            RoutinePicker { r in
                day.isRest = false
                day.title = r.title
                day.exercises = r.items.compactMap { item in
                    let e = ExerciseLibrary.shared.info(item.name)
                    return PlannedExercise(name: e.name, sets: item.sets, repLo: e.repLo, repHi: e.repHi)
                }
            }
        }
        .sheet(isPresented: $showOrder, onDismiss: { day = store.planDay(dayIndex) }) { SmartOrderSheet(dayIndex: dayIndex) }
    }

    private func save() {
        if day.title.trimmingCharacters(in: .whitespaces).isEmpty { day.title = day.isRest ? "Rest" : "Workout" }
        store.updatePlanDay(day)
    }
}

/// "Sort my workout": shows the suggested order with a reason for each exercise.
struct SmartOrderSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let dayIndex: Int
    @State private var style: OrderStyle = .jointFriendly

    var body: some View {
        let day = store.planDay(dayIndex)
        let ordered = Coach.smartOrder(day.exercises, style: style)
        NavigationStack {
            List {
                Section {
                    Picker("Style", selection: $style) {
                        ForEach(OrderStyle.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Text(style.about).font(.gw(13)).foregroundStyle(Theme.muted)
                }
                Section("Suggested order") {
                    ForEach(Array(ordered.enumerated()), id: \.element.id) { i, item in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(i + 1)").font(.gwButton(18)).foregroundStyle(Theme.onAccent)
                                .frame(width: 30, height: 30).background(Circle().fill(Theme.gradient))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.exercise.name).font(.gwTitle(19)).gwTitleCase()
                                Text(item.reason).font(.gw(14)).foregroundStyle(Theme.muted)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .gwScreen()
            .navigationTitle("Sort my workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Use this order") {
                        var d = store.planDay(dayIndex)
                        d.exercises = ordered.map(\.exercise)
                        store.updatePlanDay(d)
                        store.data.profile.orderStyle = style
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear { style = store.data.profile.orderStyle }
        }
        .presentationDetents([.large])
    }
}

/// Search the 200-exercise library, or add your own.
struct LibraryPicker: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var store: Store
    let title: String
    var startGroup: String = "all"
    var onPick: (LibraryExercise) -> Void
    @State private var query = ""
    @State private var group = "all"
    @State private var showCustom = false

    var body: some View {
        let all = ExerciseLibrary.shared.all
        let filtered = all.filter { e in
            (group == "all" || e.group == group) &&
            (query.isEmpty || e.name.localizedCaseInsensitiveContains(query) || ExerciseLibrary.groupName(e.group).localizedCaseInsensitiveContains(query))
        }
        NavigationStack {
            List {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        chip("all", "All")
                        ForEach(ExerciseLibrary.groups.filter { g in all.contains { $0.group == g.0 } }, id: \.0) { chip($0.0, $0.1) }
                    }
                }
                .listRowInsets(EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12))
                ForEach(filtered) { e in
                    Button {
                        onPick(e); dismiss()
                    } label: {
                        HStack {
                            Circle().fill(Theme.groupColor(e.group)).frame(width: 10, height: 10)
                            VStack(alignment: .leading) {
                                Text(e.name).foregroundStyle(.primary)
                                Text("\(ExerciseLibrary.groupName(e.group)) · \(e.equipment)").font(.gw(12)).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
                Button { showCustom = true } label: { Label(query.isEmpty ? "Create your own exercise" : "Create “\(query)”", systemImage: "plus.circle") }
            }
            .gwScreen()
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search 200 exercises")
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .sheet(isPresented: $showCustom) {
                CustomExerciseForm(name: query) { e in store.addCustomExercise(e); onPick(e); dismiss() }
            }
        }
    }

    private func chip(_ id: String, _ label: String) -> some View {
        Button(label) { group = id }
            .font(.gw(15, .semibold))
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(group == id ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Theme.card2), in: Capsule())
            .overlay(Capsule().stroke(Theme.line, lineWidth: Theme.skin.hardShadow != nil ? 1.5 : 0))
            .foregroundStyle(group == id ? Theme.onAccent : Theme.ink)
            .buttonStyle(.plain)
    }
}

struct CustomExerciseForm: View {
    @Environment(\.dismiss) var dismiss
    @State var name: String
    var onSave: (LibraryExercise) -> Void
    @State private var group = "chest"
    @State private var equipment = "machine"
    @State private var compound = false
    @State private var helpers: Set<String> = []

    var body: some View {
        NavigationStack {
            Form {
                TextField("Exercise name", text: $name)
                Picker("Muscle group", selection: $group) {
                    ForEach(ExerciseLibrary.groups.filter { $0.0 != "other" }, id: \.0) { Text($0.1).tag($0.0) }
                }
                Picker("Equipment", selection: $equipment) {
                    ForEach(["machine", "cable", "barbell", "dumbbell", "smith", "bodyweight", "other"], id: \.self) { Text($0.capitalized).tag($0) }
                }
                Toggle("Works several muscles (like a press or row)", isOn: $compound)
                if compound {
                    Section {
                        ForEach(ExerciseLibrary.groups.filter { $0.0 != "other" && $0.0 != group }, id: \.0) { g in
                            Toggle(g.1, isOn: Binding(get: { helpers.contains(g.0) },
                                                      set: { on in if on { helpers.insert(g.0) } else { helpers.remove(g.0) } }))
                        }
                    } header: { Text("Helper muscles") } footer: { Text("Optional. Helpers count as half a set each on the Coach tab.") }
                }
            }
            .gwScreen()
            .navigationTitle("Your exercise")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let n = name.trimmingCharacters(in: .whitespaces)
                        onSave(LibraryExercise(name: n, group: group, primary: [group], secondary: helpers.sorted().filter { $0 != group },
                                               sets: 3, repLo: compound ? 6 : 10, repHi: compound ? 10 : 15, rest: compound ? 150 : 90,
                                               equipment: equipment, steps: [], compound: compound))
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

struct RoutinePicker: View {
    @Environment(\.dismiss) var dismiss
    var onPick: (LibraryRoutine) -> Void

    var body: some View {
        NavigationStack {
            List(ExerciseLibrary.shared.routines) { r in
                Button {
                    onPick(r); dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(r.title).font(.gw(17, .semibold)).foregroundStyle(.primary)
                            Spacer()
                            Text(r.level).font(.gw(12)).foregroundStyle(Theme.muted)
                        }
                        Text(r.about).font(.gw(13)).foregroundStyle(Theme.muted)
                        Text(r.items.map(\.name).joined(separator: " · ")).font(.gw(11)).foregroundStyle(Theme.accent).lineLimit(2)
                    }
                    .padding(.vertical, 4)
                }
            }
            .gwScreen()
            .navigationTitle("Ready-made routines")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}


/// Search button in the header: browse every exercise and read how to do it.
struct LibraryBrowser: View {
    @Environment(\.dismiss) var dismiss
    @State private var query = ""

    var body: some View {
        let all = ExerciseLibrary.shared.all
        let filtered = query.isEmpty ? all : all.filter { $0.name.localizedCaseInsensitiveContains(query) || ExerciseLibrary.groupName($0.group).localizedCaseInsensitiveContains(query) }
        List {
            ForEach(ExerciseLibrary.groups, id: \.0) { g in
                let items = filtered.filter { $0.group == g.0 }
                if !items.isEmpty {
                    Section(g.1) {
                        ForEach(items) { e in
                            NavigationLink { ExerciseInfoView(info: e) } label: {
                                HStack(spacing: 12) {
                                    ExerciseIcon(group: e.group, equipment: e.equipment, size: 38)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(e.name).font(.gw(16, .semibold))
                                        Text(e.equipment.capitalized).font(.gw(13)).foregroundStyle(Theme.muted)
                                    }
                                }
                            }
                            .listRowBackground(Theme.card)
                        }
                    }
                }
            }
        }
        .gwScreen()
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search 200 exercises")
        .navigationTitle("Exercises")
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
    }
}

struct ExerciseInfoView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var info: LibraryExercise
    @State private var tab = 0
    @State private var picked: String?
    @State private var showGraph = false

    var body: some View {
        let s = Theme.skin
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(info.name).font(.gwDisplay(28)).gwDayCase().modifier(Lean()).foregroundStyle(s.ink)
                FlowLayout(spacing: 6) {
                    ForEach(chips, id: \.self) { c in
                        Text(c).font(.gw(12.5, .semibold)).foregroundStyle(s.muted)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(Capsule().fill(Theme.fg.opacity(0.07)))
                    }
                }
                SegmentPills(options: ["How to", "Muscles", "Swaps", "You"], selection: $tab)
                switch tab {
                case 1: musclesTab
                case 2: swapsTab
                case 3: youTab
                default: howTab
                }
                addRow
            }
            .padding(18)
        }
        .gwScreen()
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { Image(systemName: "xmark") } } }
        .sheet(isPresented: $showGraph) { NavigationStack { ScrollView { ExerciseHistory(name: info.name).padding(16) }.gwScreen().navigationTitle(info.name).navigationBarTitleDisplayMode(.inline) } }
    }

    private var chips: [String] {
        var c = [ExerciseLibrary.groupName(info.group), HowTo.equipment(info.equipment)]
        if info.group != "cardio" {
            c.append("\(info.sets) × \(info.repLo)–\(info.repHi) reps")
            c.append("rest \(Units.format((Double(info.rest) / 30).rounded() / 2)) min")
        }
        return c
    }

    private func h(_ t: String) -> some View { Text(t.uppercased()).font(.gwLabel(11.5)).tracking(1.4).foregroundStyle(Theme.skin.muted).padding(.top, 4) }

    @ViewBuilder private var howTab: some View {
        let s = Theme.skin
        let fam = HowTo.family(info.name)
        if !info.steps.isEmpty {
            h("Steps")
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(info.steps.enumerated()), id: \.offset) { i, t in
                    HStack(alignment: .top, spacing: 8) {
                        Text("\(i + 1).").font(.gw(16, .semibold)).foregroundStyle(s.ink).frame(width: 20, alignment: .trailing)
                        Text(t).font(.gw(16)).foregroundStyle(s.ink)
                    }
                }
            }
        }
        if let f = fam {
            h("Common mistakes")
            VStack(alignment: .leading, spacing: 8) {
                ForEach(f.mist, id: \.self) { m in
                    HStack(alignment: .top, spacing: 10) {
                        Text("✕").font(.gw(15, .bold)).foregroundStyle(Color(hex: 0xe5484d))
                        Text(m).font(.gw(15.5)).foregroundStyle(s.ink)
                    }
                }
            }
            h("Breathing and tempo")
            Text(f.breath).font(.gw(16)).foregroundStyle(s.ink)
        }
        Text("Set the machine or bench to fit your body, start light, and stop if anything hurts.").font(.gw(13.5)).foregroundStyle(s.muted)
    }

    @ViewBuilder private var musclesTab: some View {
        let s = Theme.skin
        let main = Set(info.primary), help = Set(info.secondary)
        let fill = { (back: Bool) -> (String) -> Color? in { slug in
            let ms = BodyArt.muscles(slug, back: back)
            if ms.isEmpty { return nil }
            if ms.contains(where: { main.contains($0) }) { return Color(hex: 0xe23b3b) }
            if ms.contains(where: { help.contains($0) }) { return Color(hex: 0x2f6bff) }
            return Color(hex: 0x3b4252)
        } }
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                VStack(spacing: 4) { BodyFigure(back: false, fill: fill(false), picked: $picked); Text("FRONT").font(.gwLabel(11)).foregroundStyle(s.muted) }
                VStack(spacing: 4) { BodyFigure(back: true, fill: fill(true), picked: $picked); Text("BACK").font(.gwLabel(11)).foregroundStyle(s.muted) }
            }
            .frame(height: 300)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.fg.opacity(0.03)))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(s.line))
            Text(picked.map { BodyArt.regionName[$0] ?? $0 } ?? "Tap a muscle to see its name").font(.gw(13.5)).foregroundStyle(s.muted)
            if !info.primary.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) { Circle().fill(Color(hex: 0xe23b3b)).frame(width: 9, height: 9); (Text("Works: ").bold() + Text(info.primary.map(ExerciseLibrary.muscleName).joined(separator: ", "))) }
                    if !info.secondary.isEmpty {
                        HStack(spacing: 6) { Circle().fill(Color(hex: 0x2f6bff)).frame(width: 9, height: 9); (Text("Helps: ").bold() + Text(info.secondary.map(ExerciseLibrary.muscleName).joined(separator: ", "))) }
                    }
                }
                .font(.gw(14.5)).foregroundStyle(s.ink)
            }
        }
    }

    @ViewBuilder private var swapsTab: some View {
        let s = Theme.skin
        let alts = HowTo.alternatives(info)
        let mine = Set(store.data.plan.flatMap { $0.exercises.map(\.name) })
        if alts.isEmpty {
            Text("No close swaps in the library for this one.").font(.gw(15)).foregroundStyle(s.muted)
        } else {
            Text("Same muscles, different kit. Handy when the machine's taken.").font(.gw(14.5)).foregroundStyle(s.muted)
            VStack(spacing: 0) {
                ForEach(alts) { a in
                    Button { withAnimation { info = a; tab = 0 } } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(a.name).font(.gw(15.5, .bold)).foregroundStyle(s.ink)
                                Text(HowTo.equipment(a.equipment) + (mine.contains(a.name) ? " · in your plan" : "") + (a.equipment == "machine" || a.equipment == "cable" ? " · easier to learn" : ""))
                                    .font(.gw(12.5)).foregroundStyle(s.muted)
                            }
                            Spacer()
                            Text("›").font(.gw(20)).foregroundStyle(s.muted)
                        }
                        .padding(.vertical, 10)
                        .overlay(alignment: .bottom) { Rectangle().fill(s.line).frame(height: 1) }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder private var youTab: some View {
        let s = Theme.skin
        let hist = store.data.sessions.filter { $0.exercises.contains { $0.name == info.name && !$0.sets.isEmpty } }.sorted { $0.day > $1.day }
        let all = hist.flatMap { $0.exercises.filter { $0.name == info.name }.flatMap(\.sets) }
        let pb = all.map(\.kg).max()
        let est = all.filter { $0.kg > 0 && $0.reps > 0 && $0.reps <= 12 }.map { $0.reps == 1 ? $0.kg : $0.kg * (1 + Double($0.reps) / 30) }.max()
        if hist.isEmpty {
            Text("You haven't logged \(info.name) yet. Once you do, your PB, recent sets and estimated max show up here.").font(.gw(15)).foregroundStyle(s.muted)
        } else {
            HStack(spacing: 8) {
                kv(pb.map { store.show($0) } ?? "–", "PB \(store.unit)")
                kv(est.map { "\(Int(Units.display($0, unit: store.unit).rounded()))" } ?? "–", "est. max")
                kv("\(hist.count)", "sessions")
            }
            h("Recent sessions")
            VStack(spacing: 0) {
                ForEach(hist.prefix(6)) { ses in
                    let sets = ses.exercises.filter { $0.name == info.name }.flatMap(\.sets)
                    let top = sets.max { ($0.kg, $0.reps) < ($1.kg, $1.reps) }
                    HStack {
                        Text(ses.day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))).font(.gw(14.5)).foregroundStyle(s.ink)
                        Spacer()
                        (Text(top.map { "\(store.show($0.kg)) \(store.unit) × \($0.reps)" } ?? "").bold() + Text(" · \(sets.count) set\(sets.count == 1 ? "" : "s")").foregroundColor(s.muted)).font(.gw(14))
                    }
                    .padding(.vertical, 6)
                }
            }
            Button("Open strength graph") { showGraph = true }.font(.gw(14.5, .semibold)).foregroundStyle(s.ink).underline()
        }
    }

    private func kv(_ v: String, _ l: String) -> some View {
        VStack(spacing: 3) {
            Text(v).font(.gwNumber(24)).foregroundStyle(Theme.skin.ink)
            Text(l.uppercased()).font(.gwLabel(10)).foregroundStyle(Theme.skin.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 64).well(radius: 12)
    }

    @ViewBuilder private var addRow: some View {
        let s = Theme.skin
        let workouts = DayMenu.workouts(store.data.plan)
        if !workouts.isEmpty {
            Divider().overlay(s.line).padding(.top, 6)
            FlowLayout(spacing: 6) {
                Text("Add to").font(.gw(13.5)).foregroundStyle(s.muted).padding(.vertical, 7)
                ForEach(workouts) { w in
                    let has = w.exercises.contains { $0.name == info.name }
                    Button((has ? "✓ " : "+ ") + w.title) { add(to: w.title) }
                        .font(.gw(13.5, .semibold)).foregroundStyle(s.ink)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .overlay(Capsule().stroke(s.line))
                        .disabled(has)
                }
            }
        }
    }

    private func add(to title: String) {
        for d in store.data.plan where d.title == title && !d.isRest && !d.exercises.contains(where: { $0.name == info.name }) {
            var x = d
            x.exercises.append(PlannedExercise(name: info.name, sets: info.sets, repLo: info.repLo, repHi: info.repHi))
            store.updatePlanDay(x)
        }
        store.toast = "\(info.name) added to \(title)"
    }
}

/// How-to texts from the website: common mistakes and breathing for each kind of movement.
enum HowTo {
    struct Fam: Decodable { let go: String; let back: String; let mist: [String]; let breath: String }
    private struct File: Decodable { let fam: [String: Fam]; let ex: [String: String] }
    private static let file: File? = {
        guard let u = Bundle.main.url(forResource: "howto", withExtension: "json"), let d = try? Data(contentsOf: u) else { return nil }
        return try? JSONDecoder().decode(File.self, from: d)
    }()
    static func family(_ name: String) -> Fam? {
        guard let f = file else { return nil }
        if CardioKit.isCardio(name) { return f.fam["cardio"] }
        return f.fam[f.ex[name] ?? "press"]
    }
    static func equipment(_ e: String) -> String {
        ["machine": "Machine", "cable": "Cable", "barbell": "Barbell", "smith": "Smith machine", "dumbbell": "Dumbbells", "bodyweight": "Bodyweight", "other": "Other kit", "cardio": "Cardio machine", "hyrox": "Hyrox"][e] ?? e.capitalized
    }
    /// Same muscles, different kit (the website's scoring).
    static func alternatives(_ x: LibraryExercise) -> [LibraryExercise] {
        let main = Set(x.primary)
        let scored: [(Int, LibraryExercise)] = ExerciseLibrary.shared.all.compactMap { r in
            guard r.name != x.name, r.group != "cardio", r.group == x.group || r.primary.contains(where: { main.contains($0) }) else { return nil }
            let ov = r.primary.filter { main.contains($0) }.count
            let sc = ov * 3 + (r.group == x.group ? 2 : 0) + (r.equipment != x.equipment ? 1 : 0)
            return sc >= 3 ? (sc, r) : nil
        }
        return scored.sorted { $0.0 != $1.0 ? $0.0 > $1.0 : $0.1.name < $1.1.name }.prefix(8).map(\.1)
    }
}
