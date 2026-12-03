import SwiftUI

struct PlanView: View {
    @EnvironmentObject var store: Store
    @State private var showTemplates = false

    var body: some View {
        List {
            Section {
                ForEach(0..<7, id: \.self) { i in
                    let d = store.planDay(i)
                    NavigationLink { DayEditorView(dayIndex: i) } label: {
                        HStack(spacing: 12) {
                            Text(dayNamesShort[i]).font(.subheadline.weight(.bold)).foregroundStyle(Theme.muted).frame(width: 40, alignment: .leading)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(d.isRest ? "Rest" : d.title).font(.headline).foregroundStyle(d.isRest ? Theme.muted : .primary)
                                if !d.isRest {
                                    Text(d.exercises.map(\.name).prefix(3).joined(separator: ", ") + (d.exercises.count > 3 ? " +\(d.exercises.count - 3)" : ""))
                                        .font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                                }
                            }
                        }
                    }
                }
            } header: { Text("Your week") } footer: {
                Text("Tap a day to change its exercises, use a ready-made routine, or sort it into the best order.")
            }
            Section {
                Button { showTemplates = true } label: { Label("Start a new weekly plan", systemImage: "wand.and.stars") }
            }
        }
        .navigationTitle("Plan")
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
                            Text(p.name).font(.headline)
                            HStack {
                                Stepper("\(p.sets) sets", value: $p.sets, in: 1...10).fixedSize()
                                Spacer()
                                Menu("\(p.repLo)–\(p.repHi) reps") {
                                    ForEach([(3, 5), (4, 6), (6, 8), (6, 10), (8, 12), (10, 15), (12, 20), (15, 25)], id: \.0) { r in
                                        Button("\(r.0)–\(r.1) reps") { p.repLo = r.0; p.repHi = r.1 }
                                    }
                                }
                            }
                            .font(.subheadline)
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
                    Text(style.about).font(.footnote).foregroundStyle(Theme.muted)
                }
                Section("Suggested order") {
                    ForEach(Array(ordered.enumerated()), id: \.element.id) { i, item in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(i + 1)").font(.title3.weight(.black)).foregroundStyle(Theme.accent).frame(width: 26)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.exercise.name).font(.headline)
                                Text(item.reason).font(.footnote).foregroundStyle(Theme.muted)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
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
                                Text("\(ExerciseLibrary.groupName(e.group)) · \(e.equipment)").font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
                Button { showCustom = true } label: { Label(query.isEmpty ? "Create your own exercise" : "Create “\(query)”", systemImage: "plus.circle") }
            }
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
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(group == id ? Theme.accent : Theme.card2, in: Capsule())
            .foregroundStyle(.white)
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
            }
            .navigationTitle("Your exercise")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let n = name.trimmingCharacters(in: .whitespaces)
                        onSave(LibraryExercise(name: n, group: group, primary: [group], secondary: compound ? ["helper1", "helper2"] : [],
                                               sets: 3, repLo: compound ? 6 : 10, repHi: compound ? 10 : 15, rest: compound ? 150 : 90,
                                               equipment: equipment, steps: []))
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
                            Text(r.title).font(.headline).foregroundStyle(.primary)
                            Spacer()
                            Text(r.level).font(.caption).foregroundStyle(Theme.muted)
                        }
                        Text(r.about).font(.footnote).foregroundStyle(Theme.muted)
                        Text(r.items.map(\.name).joined(separator: " · ")).font(.caption2).foregroundStyle(Theme.accent).lineLimit(2)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Ready-made routines")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
