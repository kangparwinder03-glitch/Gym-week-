import SwiftUI
import WatchConnectivity
import WatchKit
import UserNotifications

@main
struct GymWeekWatchApp: App {
    @StateObject private var model = WatchModel.shared
    @StateObject private var workout = WorkoutManager.shared

    var body: some Scene {
        WindowGroup {
            NavigationStack { WatchTodayView() }
                .overlay {
                    if let pb = model.pb {
                        PBScreen(pb: pb) { model.pb = nil }
                    } else if let end = model.restEnds {
                        RestScreen(end: end, total: model.restTotal)
                    }
                }
                .environmentObject(model)
                .environmentObject(workout)
                .tint(Color(red: 1, green: 0.23, blue: 0.23))
                .onAppear { model.activate() }
        }
    }
}

/// Today's workout on the Watch, kept in step with the iPhone.
@MainActor
final class WatchModel: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = WatchModel()

    @Published var today: WatchToday?
    @Published var restEnds: Date?
    @Published var restTotal: TimeInterval = 0
    @Published var restNext = ""
    @Published var pb: PB?

    struct PB { let exercise: String; let text: String; let detail: String }

    private let cacheKey = "gw.today"

    override init() {
        super.init()
        if let d = UserDefaults.standard.data(forKey: cacheKey), let t = try? JSONDecoder().decode(WatchToday.self, from: d) {
            today = t
        }
        if UserDefaults.standard.bool(forKey: "demoData") {
            today = WatchToday(dayTitle: "Lower body", isRest: false, unit: "kg", restSeconds: 120, exercises: [
                WatchExercise(name: "Leg press", setsPlanned: 4, setsDone: 2, targetKg: 62.5, targetReps: 10, lastSummary: "62.5 kg × 10, 9, 9", bestKg: 62.5),
                WatchExercise(name: "Romanian deadlift", setsPlanned: 3, setsDone: 0, targetKg: 40, targetReps: 10, lastSummary: "37.5 kg × 10, 10, 9"),
                WatchExercise(name: "Leg extension", setsPlanned: 3, setsDone: 0, targetKg: 32.5, targetReps: 12, lastSummary: "32.5 kg × 12, 11, 10")
            ], updated: Date(), color: "#ffd43b")
            switch UserDefaults.standard.string(forKey: "watchScreen") {
            case "rest": restNext = "Leg press, set 3"; restTotal = 150; restEnds = Date().addingTimeInterval(102)
            case "pb": pb = PB(exercise: "Leg press", text: "65 KG × 10", detail: "+2.5 KG ON YOUR BEST · +250 XP")
            default: break
            }
        }
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    var unit: String { today?.unit ?? "kg" }

    func logSet(exercise: String, kg: Double, reps: Int) {
        let set = WatchLoggedSet(exercise: exercise, kg: kg, reps: reps, at: Date())
        guard let data = try? JSONEncoder().encode(set) else { return }
        let msg: [String: Any] = [WatchKeys.logSet: data]
        // Show it straight away; the iPhone confirms with an updated list.
        if var t = today, let i = t.exercises.firstIndex(where: { $0.name == exercise }) {
            t.exercises[i].setsDone += 1
            today = t
        }
        let s = WCSession.default
        if s.activationState == .activated && s.isReachable {
            s.sendMessage(msg, replyHandler: nil) { _ in s.transferUserInfo(msg) }
        } else {
            s.transferUserInfo(msg)
        }
        WKInterfaceDevice.current().play(.success)
        if let best = today?.exercises.first(where: { $0.name == exercise })?.bestKg, kg > best + 0.01 {
            let u = unit
            pb = PB(exercise: exercise, text: "\(Units.format(Units.display(kg, unit: u))) \(u.uppercased()) × \(reps)",
                    detail: "+\(Units.format(Units.display(kg - best, unit: u))) \(u.uppercased()) ON YOUR BEST · +250 XP")
            if var t = today, let i = t.exercises.firstIndex(where: { $0.name == exercise }) { t.exercises[i].bestKg = kg; today = t }
            WKInterfaceDevice.current().play(.notification)
        }
        let rest = today?.exercises.first { $0.name == exercise }?.restSeconds ?? today?.restSeconds ?? 120
        startRest(seconds: rest, next: exercise)
    }

    func addRest(_ s: Int) {
        guard let e = restEnds else { return }
        restEnds = e.addingTimeInterval(TimeInterval(s)); restTotal += TimeInterval(s)
        let left = max(1, restEnds!.timeIntervalSinceNow)
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: ["watchRest"])
        let content = UNMutableNotificationContent()
        content.title = "Rest over"; content.body = "Next set: \(restNext)"; content.sound = .default
        c.add(UNNotificationRequest(identifier: "watchRest", content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)))
    }

    func startRest(seconds: Int, next: String) {
        if let e = today?.exercises.first(where: { $0.name == next }) {
            restNext = e.setsDone >= e.setsPlanned ? (today?.exercises.first { $0.setsDone < $0.setsPlanned }?.name ?? "Done") : "\(next), set \(e.setsDone + 1)"
        } else { restNext = next }
        restTotal = TimeInterval(seconds)
        restEnds = Date().addingTimeInterval(restTotal)
        let c = UNUserNotificationCenter.current()
        c.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        c.removePendingNotificationRequests(withIdentifiers: ["watchRest"])
        let content = UNMutableNotificationContent()
        content.title = "Rest over"
        content.body = "Next set: \(next)"
        content.sound = .default
        c.add(UNNotificationRequest(identifier: "watchRest", content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)))
    }

    func stopRest() {
        restEnds = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["watchRest"])
    }

    func refresh() {
        let s = WCSession.default
        if s.activationState == .activated && s.isReachable {
            s.sendMessage([WatchKeys.requestToday: true], replyHandler: nil, errorHandler: nil)
        }
    }

    private func receive(_ ctx: [String: Any]) {
        guard let d = ctx[WatchKeys.today] as? Data, let t = try? JSONDecoder().decode(WatchToday.self, from: d) else { return }
        Task { @MainActor in
            self.today = t
            UserDefaults.standard.set(d, forKey: self.cacheKey)
        }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let ctx = session.receivedApplicationContext
        Task { @MainActor in self.receive(ctx); self.refresh() }
    }
    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        Task { @MainActor in self.receive(applicationContext) }
    }
}
