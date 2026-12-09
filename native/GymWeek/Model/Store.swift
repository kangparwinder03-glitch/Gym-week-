import Foundation
import SwiftUI

/// Holds all your training data and saves it on the phone after every change.
@MainActor
final class Store: ObservableObject {
    static let shared = Store()

    @Published var data: AppData {
        didSet { Coach.deloadWeeks = Set(data.coach?.deloadWeeks ?? []); scheduleSave(); onChange?() }
    }
    /// The day shown on the Workout tab (0 = Monday … 6 = Sunday), defaults to today.
    @Published var selectedDay: Int = Date().weekdayIndex
    @Published var celebration: Celebration?
    @Published var undoItem: UndoItem?          // "Set removed · Undo" for 5 seconds
    @Published var toast: String?               // a short note, e.g. "Superset · straight to Leg curl"
    @Published var jump: String?
    @Published var arenaPops: [ArenaPop] = []
    @Published var fightCard: Scorecard?                // Fight Night: the judges' scorecard
    @Published var extraFX: Bool?                       // Extra look: sparks (false) or PB fireworks (true)     // week settled, cardio treat or punishment                // open this exercise's card next (supersets)

    var onChange: (() -> Void)?
    private var saveTask: Task<Void, Never>?

    private static var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("gymweek.json")
    }
    private static var backupURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("gymweek-previous.json")
    }

    init() {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        if let d = try? Data(contentsOf: Store.fileURL), let a = try? dec.decode(AppData.self, from: d) {
            data = a
        } else if let d = try? Data(contentsOf: Store.backupURL), let a = try? dec.decode(AppData.self, from: d) {
            data = a
        } else {
            data = AppData()
        }
        for i in data.customExercises.indices where data.customExercises[i].secondary.contains("helper1") {
            data.customExercises[i].secondary.removeAll { $0 == "helper1" || $0 == "helper2" }
            data.customExercises[i].compound = true
        }
        if DemoData.requested { data = DemoData.make() }
        // for testing the website import: -importWebFile name.json (a file in the app's Documents)
        if let f = UserDefaults.standard.string(forKey: "importWebFile") {
            let url = Store.fileURL.deletingLastPathComponent().appendingPathComponent(f)
            if let d = try? Data(contentsOf: url), let a = try? WebImport.convert(d, keeping: data) { data = a }
        }
        if let l = UserDefaults.standard.string(forKey: "look") { data.profile.look = l }   // for screenshots: -look arcade
        if UserDefaults.standard.object(forKey: "day") != nil { selectedDay = UserDefaults.standard.integer(forKey: "day") }
        ExerciseLibrary.shared.custom = data.customExercises
        Coach.deloadWeeks = Set(data.coach?.deloadWeeks ?? [])
    }

    // MARK: Saving

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        guard let d = try? Store.encoder.encode(data) else { return }
        let fm = FileManager.default
        if fm.fileExists(atPath: Store.fileURL.path) {
            try? fm.removeItem(at: Store.backupURL)
            try? fm.copyItem(at: Store.fileURL, to: Store.backupURL)
        }
        try? d.write(to: Store.fileURL, options: [.atomic, .completeFileProtection])
    }

    static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }

    // MARK: Units

    var unit: String { data.profile.unit }
    func show(_ kg: Double) -> String { Units.format(Units.display(kg, unit: unit)) }
    func showWithUnit(_ kg: Double) -> String { "\(show(kg)) \(unit)" }

    // MARK: Plan

    func planDay(_ i: Int) -> PlanDay {
        var d = data.plan.first { $0.id == i } ?? PlanDay(id: i, title: "Rest", isRest: true)
        if i == Date().weekdayIndex && !d.isRest { d.exercises += diceExtras(d) }   // today's finisher from the dice
        return d
    }

    func updatePlanDay(_ day0: PlanDay) {
        var day = day0
        if let saved = data.plan.first(where: { $0.id == day.id }), let r = todayDice, day.id == Date().weekdayIndex {
            let extra = Set(r.ids.compactMap { Dice.byId($0)?.exercise }).subtracting(saved.exercises.map(\.name))
            day.exercises.removeAll { extra.contains($0.name) }   // the finisher is for today only
        }
        if let i = data.plan.firstIndex(where: { $0.id == day.id }) { data.plan[i] = day } else { data.plan.append(day) }
    }

    /// The calendar date of a weekday in the current week.
    func date(ofWeekday i: Int) -> Date { Date().weekStart.adding(days: i) }

    // MARK: Sessions

    func sessionIndex(on day: Date) -> Int? { data.sessions.firstIndex { $0.day == day.dayStart } }
    func session(on day: Date) -> Session? { sessionIndex(on: day).map { data.sessions[$0] } }

    @discardableResult
    func ensureSession(on day: Date) -> Int {
        if let i = sessionIndex(on: day) { return i }
        let pd = planDay(day.weekdayIndex)
        data.sessions.append(Session(day: day.dayStart, title: pd.isRest ? "Extra session" : pd.title, start: Date()))
        return data.sessions.count - 1
    }

    /// Logs a set and returns a celebration if it beats your best.
    @discardableResult
    func logSet(exercise: String, kg: Double, reps: Int, on day: Date = Date(), fromWatch: Bool = false) -> Celebration? {
        let pb = Coach.checkPB(exercise: exercise, kg: kg, reps: reps, sessions: data.sessions, unit: unit)
        let si = ensureSession(on: day)
        var s = data.sessions[si]
        let set = LoggedSet(kg: kg, reps: reps, fromWatch: fromWatch)
        if let ei = s.exercises.firstIndex(where: { $0.name == exercise }) {
            s.exercises[ei].sets.append(set)
        } else {
            s.exercises.append(ExerciseLog(name: exercise, sets: [set]))
        }
        if s.end != nil { s.end = Date() }
        data.sessions[si] = s
        if let pb { celebration = pb }
        checkBadges()
        return pb
    }

    func deleteSet(exercise: String, setID: UUID, on day: Date) {
        guard let si = sessionIndex(on: day), let ei = data.sessions[si].exercises.firstIndex(where: { $0.name == exercise }) else { return }
        data.sessions[si].exercises[ei].sets.removeAll { $0.id == setID }
        if data.sessions[si].exercises[ei].sets.isEmpty { data.sessions[si].exercises.remove(at: ei) }
        if data.sessions[si].exercises.isEmpty { data.sessions.remove(at: si) }
    }

    func sets(for exercise: String, on day: Date) -> [LoggedSet] {
        session(on: day)?.exercises.first { $0.name == exercise }?.sets ?? []
    }

    func finishWorkout(on day: Date) async {
        guard let si = sessionIndex(on: day) else { return }
        var s = data.sessions[si]
        let lastSet = s.exercises.flatMap(\.sets).map(\.at).max() ?? Date()
        let firstSet = s.exercises.flatMap(\.sets).map(\.at).min() ?? s.start
        s.start = min(s.start, firstSet)
        s.end = max(lastSet, s.start.addingTimeInterval(60))
        data.sessions[si] = s
        if data.profile.healthOn && !s.savedToHealth {
            let ok = await HealthService.shared.saveWorkout(s)
            if ok, let j = sessionIndex(on: day) { data.sessions[j].savedToHealth = true }
        }
        RestTimer.shared.stop()
        checkBadges()
    }

    func reopenWorkout(on day: Date) {
        guard let si = sessionIndex(on: day) else { return }
        data.sessions[si].end = nil
    }

    // MARK: Body weight

    func addWeight(kg: Double, date: Date = Date()) {
        data.weights.removeAll { $0.date.dayStart == date.dayStart }
        data.weights.append(BodyWeight(date: date, kg: kg))
        data.weights.sort { $0.date < $1.date }
        if data.profile.healthOn { Task { await HealthService.shared.saveWeight(kg: kg, date: date) } }
    }

    var latestWeight: Double? { data.weights.last?.kg }

    // MARK: Custom exercises

    func addCustomExercise(_ e: LibraryExercise) {
        data.customExercises.removeAll { $0.name.lowercased() == e.name.lowercased() }
        data.customExercises.append(e)
        ExerciseLibrary.shared.custom = data.customExercises
    }

    // MARK: Backup

    func exportFile() -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Gym-Week-backup-\(Date().formatted(.iso8601.year().month().day())).json")
        guard let d = try? Store.encoder.encode(data) else { return nil }
        try? d.write(to: url, options: .atomic)
        return url
    }

    func importFile(_ url: URL) -> Bool {
        let ok = url.startAccessingSecurityScopedResource()
        defer { if ok { url.stopAccessingSecurityScopedResource() } }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        guard let d = try? Data(contentsOf: url) else { return false }
        if WebImport.looksLikeWebsite(d) {
            guard let a = try? WebImport.convert(d, keeping: data) else { return false }
            data = a
            ExerciseLibrary.shared.custom = a.customExercises
            Theme.apply(a.profile)
            return true
        }
        guard let a = try? dec.decode(AppData.self, from: d) else { return false }
        data = a
        ExerciseLibrary.shared.custom = a.customExercises
        return true
    }

    func resetEverything() {
        data = AppData()
        ExerciseLibrary.shared.custom = []
        selectedDay = Date().weekdayIndex
    }
}

struct Celebration: Identifiable, Equatable {
    let id = UUID()
    let exercise: String
    let headline: String      // e.g. "New best weight"
    let detail: String        // e.g. "62.5 kg × 8, beating 60 kg"
}
