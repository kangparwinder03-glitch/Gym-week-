import Foundation
import WatchConnectivity

/// Keeps the Watch up to date with today's workout and receives sets logged on the Watch.
final class PhoneConnectivity: NSObject, WCSessionDelegate {
    static let shared = PhoneConnectivity()

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    @MainActor
    func pushToday() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated, WCSession.default.isPaired, WCSession.default.isWatchAppInstalled else { return }
        let payload = PhoneConnectivity.buildToday(Store.shared)
        guard let data = try? JSONEncoder().encode(payload) else { return }
        try? WCSession.default.updateApplicationContext([WatchKeys.today: data])
    }

    @MainActor
    static func buildToday(_ store: Store) -> WatchToday {
        let today = Date()
        let pd = store.planDay(today.weekdayIndex)
        let sessions = store.data.sessions
        var names = pd.exercises.map(\.name)
        for e in store.session(on: today)?.exercises ?? [] where !names.contains(e.name) { names.append(e.name) }
        let ex: [WatchExercise] = names.map { name in
            let p = pd.exercises.first { $0.name == name }
            let info = ExerciseLibrary.shared.info(name)
            let lo = p?.repLo ?? info.repLo, hi = p?.repHi ?? info.repHi, planned = p?.sets ?? info.sets
            let t = Coach.nextTarget(name, plannedSets: planned, repLo: lo, repHi: hi, on: today, sessions: sessions, unit: store.unit)
            var summary = ""
            if let log = Coach.lastLog(name, before: today, sessions: sessions)?.1 {
                let kg = log.sets.map(\.kg).max() ?? 0
                summary = "\(store.show(kg)) \(store.unit) × " + log.sets.filter { $0.kg == kg }.map { String($0.reps) }.joined(separator: ", ")
            }
            return WatchExercise(name: name, setsPlanned: planned, setsDone: store.sets(for: name, on: today).count,
                                 targetKg: t?.kg, targetReps: t?.reps ?? lo, lastSummary: summary,
                                 restSeconds: info.rest > 0 ? info.rest : store.data.profile.restSeconds,
                                 bestKg: Coach.bests(name, sessions: sessions, excludingDay: today)?.kg)
        }
        return WatchToday(dayTitle: pd.isRest && ex.isEmpty ? "Rest day" : pd.title, isRest: pd.isRest && ex.isEmpty,
                          unit: store.unit, restSeconds: store.data.profile.restSeconds, exercises: ex, updated: Date(),
                          color: Theme.dayHex(pd))
    }

    private func handle(_ message: [String: Any]) {
        if let d = message[WatchKeys.logSet] as? Data, let s = try? JSONDecoder().decode(WatchLoggedSet.self, from: d) {
            Task { @MainActor in
                Store.shared.logSet(exercise: s.exercise, kg: s.kg, reps: s.reps, on: s.at, fromWatch: true)
                self.pushToday()
            }
        }
        if message[WatchKeys.requestToday] != nil {
            Task { @MainActor in self.pushToday() }
        }
    }

    // MARK: WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in self.pushToday() }
    }
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }
    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) { handle(message) }
    func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        handle(message); replyHandler([:])
    }
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) { handle(userInfo) }
}
