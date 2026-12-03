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

    private let cacheKey = "gw.today"

    override init() {
        super.init()
        if let d = UserDefaults.standard.data(forKey: cacheKey), let t = try? JSONDecoder().decode(WatchToday.self, from: d) {
            today = t
        }
        if UserDefaults.standard.bool(forKey: "demoData") {
            today = WatchToday(dayTitle: "Upper A", isRest: false, unit: "kg", restSeconds: 120, exercises: [
                WatchExercise(name: "Chest press", setsPlanned: 3, setsDone: 2, targetKg: 62.5, targetReps: 8, lastSummary: "60 kg × 10, 10, 9"),
                WatchExercise(name: "Lat pulldown machine", setsPlanned: 3, setsDone: 0, targetKg: 55, targetReps: 10, lastSummary: "55 kg × 9, 8, 8"),
                WatchExercise(name: "Shoulder press machine", setsPlanned: 3, setsDone: 0, targetKg: 40, targetReps: 10, lastSummary: "40 kg × 9, 9, 8")
            ], updated: Date())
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
        let rest = today?.exercises.first { $0.name == exercise }?.restSeconds ?? today?.restSeconds ?? 120
        startRest(seconds: rest, next: exercise)
    }

    func startRest(seconds: Int, next: String) {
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
