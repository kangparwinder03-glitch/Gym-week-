import SwiftUI
import UserNotifications

@main
struct GymWeekApp: App {
    @StateObject private var store = Store.shared
    @StateObject private var timer = RestTimer.shared
    @Environment(\.scenePhase) private var phase

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        PhoneConnectivity.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if store.data.profile.onboarded {
                    RootView()
                } else {
                    OnboardingView()
                }
            }
            .environmentObject(store)
            .environmentObject(timer)
            .tint(Theme.accent)
            .preferredColorScheme(.dark)
            .onAppear {
                var pending: DispatchWorkItem?
                store.onChange = {
                    pending?.cancel()
                    let w = DispatchWorkItem { Task { @MainActor in PhoneConnectivity.shared.pushToday() } }
                    pending = w
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: w)
                }
            }
            .onChange(of: phase) { _, p in
                if p == .background { store.saveNow() }
                if p == .active { PhoneConnectivity.shared.pushToday() }
            }
        }
    }
}

enum Theme {
    static let accent = Color(red: 1.0, green: 0.23, blue: 0.23)
    static let accent2 = Color(red: 0.85, green: 0.08, blue: 0.16)
    static let bg = Color(red: 0.03, green: 0.03, blue: 0.04)
    static let card = Color(white: 0.09)
    static let card2 = Color(white: 0.13)
    static let muted = Color(white: 0.6)
    static let good = Color(red: 0.25, green: 0.85, blue: 0.45)

    static let gradient = LinearGradient(colors: [accent, accent2], startPoint: .topLeading, endPoint: .bottomTrailing)

    static func groupColor(_ g: String) -> Color {
        switch g {
        case "chest": return .red
        case "back": return .blue
        case "shoulders": return .orange
        case "biceps", "triceps", "forearms": return .purple
        case "quads", "hams", "glutes", "calves": return .yellow
        case "abs": return .teal
        default: return .gray
        }
    }
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.06)))
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
}

struct BigButtonStyle: ButtonStyle {
    var filled = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.heavy))
            .textCase(.uppercase)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(filled ? .white : Theme.accent)
            .background {
                if filled { RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.gradient) }
                else { RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.accent, lineWidth: 2) }
            }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}
