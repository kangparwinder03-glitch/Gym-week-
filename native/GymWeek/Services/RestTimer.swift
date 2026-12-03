import Foundation
import UserNotifications
import UIKit

/// The rest timer. When it ends with the phone locked, a notification appears, and Apple Watch shows it with a tap on your wrist.
@MainActor
final class RestTimer: ObservableObject {
    static let shared = RestTimer()

    @Published private(set) var endsAt: Date?
    @Published private(set) var total: TimeInterval = 0
    @Published private(set) var nextUp: String = ""
    private var ticker: Timer?
    @Published var now = Date()

    var isRunning: Bool { (endsAt ?? .distantPast) > now }
    var remaining: TimeInterval { max(0, (endsAt ?? now).timeIntervalSince(now)) }
    var progress: Double { total > 0 ? 1 - remaining / total : 0 }

    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func start(seconds: Int, next: String) {
        total = TimeInterval(seconds)
        endsAt = Date().addingTimeInterval(total)
        nextUp = next
        now = Date()
        schedule(seconds: seconds, next: next)
        ticker?.invalidate()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        UIApplication.shared.isIdleTimerDisabled = true
    }

    func add(_ seconds: Int) {
        guard let e = endsAt else { return }
        let newEnd = max(Date().addingTimeInterval(1), e.addingTimeInterval(TimeInterval(seconds)))
        endsAt = newEnd
        total = max(total + TimeInterval(seconds), 1)
        schedule(seconds: Int(newEnd.timeIntervalSinceNow.rounded()), next: nextUp)
    }

    func stop() {
        endsAt = nil
        ticker?.invalidate(); ticker = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["rest"])
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func tick() {
        now = Date()
        if let e = endsAt, e <= now {
            endsAt = nil
            ticker?.invalidate(); ticker = nil
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    private func schedule(seconds: Int, next: String) {
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: ["rest"])
        guard seconds > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Rest over"
        content.body = next.isEmpty ? "Time for your next set." : "Next: \(next)"
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        c.add(UNNotificationRequest(identifier: "rest", content: content, trigger: trigger))
    }
}

/// Shows the rest notification as a banner even while the app is open.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
