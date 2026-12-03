import SwiftUI
import UIKit
import UserNotifications

@main
struct GymWeekApp: App {
    @StateObject private var store = Store.shared
    @StateObject private var timer = RestTimer.shared
    @Environment(\.scenePhase) private var phase

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        PhoneConnectivity.shared.activate()
        Theme.styleUIKit()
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
            .font(.gw(16))
            .foregroundStyle(Theme.ink)
            .tint(Theme.accent)
            .preferredColorScheme(.dark)
            .id(store.data.profile.sex)       // redraw everything when the men's/women's colours switch
            .onAppear {
                Theme.female = store.data.profile.sex == "f"
                var pending: DispatchWorkItem?
                store.onChange = {
                    Theme.female = Store.shared.data.profile.sex == "f"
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

// MARK: - Fonts (the same ones the website uses: Barlow, Barlow Condensed, Anton, Playfair Display)

extension Font {
    /// Body text: Barlow.
    static func gw(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name: String
        switch weight {
        case .bold, .heavy, .black: name = "Barlow-Bold"
        case .semibold: name = "Barlow-SemiBold"
        case .medium: name = "Barlow-Medium"
        default: name = "Barlow-Regular"
        }
        return .custom(name, size: size, relativeTo: .body)
    }
    /// Headings and buttons: Barlow Condensed, heavy italic (Playfair Display italic on the women's version).
    static func gwTitle(_ size: CGFloat) -> Font {
        Theme.female ? .custom("PlayfairDisplay-BlackItalic", size: size * 0.92, relativeTo: .title)
                     : .custom("BarlowCondensed-BlackItalic", size: size, relativeTo: .title)
    }
    static func gwButton(_ size: CGFloat = 16) -> Font { .custom("BarlowCondensed-ExtraBoldItalic", size: size, relativeTo: .headline) }
    /// Small capitals labels like "TODAY'S TARGET".
    static func gwLabel(_ size: CGFloat = 12.5) -> Font { .custom("BarlowCondensed-Bold", size: size, relativeTo: .caption) }
    /// Big numbers.
    static func gwNumber(_ size: CGFloat) -> Font { .custom("BarlowCondensed-Bold", size: size, relativeTo: .title) }
    /// The day name on the workout screen: Anton.
    static func gwDisplay(_ size: CGFloat) -> Font {
        Theme.female ? .custom("PlayfairDisplay-BlackItalic", size: size * 0.9, relativeTo: .largeTitle)
                     : .custom("Anton-Regular", size: size, relativeTo: .largeTitle)
    }
}

// MARK: - Colours

enum Theme {
    nonisolated(unsafe) static var female = false

    static let bg = Color(red: 10/255, green: 10/255, blue: 12/255)
    static let ink = Color(red: 246/255, green: 244/255, blue: 239/255)
    static let muted = Color(red: 141/255, green: 141/255, blue: 150/255)
    static let line = Color.white.opacity(0.08)
    static let card = Color(red: 25/255, green: 25/255, blue: 29/255)
    static let card2 = Color(red: 28/255, green: 28/255, blue: 33/255)
    static let inset = Color(red: 20/255, green: 20/255, blue: 22/255)
    static let good = Color(red: 0.30, green: 0.82, blue: 0.45)
    static let gold = Color(red: 1.0, green: 0.83, blue: 0.23)

    /// The orange of the website (pink on the women's version).
    static var accent: Color { female ? Color(red: 1.0, green: 0.435, blue: 0.682) : Color(red: 1.0, green: 0.478, blue: 0.18) }
    static var accentDeep: Color { female ? Color(red: 0.76, green: 0.094, blue: 0.357) : Color(red: 0.788, green: 0.31, blue: 0.059) }
    /// The red of the Workout button.
    static var hot: Color { female ? Color(red: 1.0, green: 0.435, blue: 0.682) : Color(red: 1.0, green: 0.353, blue: 0.322) }
    static var hotDeep: Color { female ? Color(red: 0.76, green: 0.094, blue: 0.357) : Color(red: 0.851, green: 0.149, blue: 0.173) }

    static var gradient: LinearGradient { LinearGradient(colors: [accent, accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing) }
    static var hotGradient: LinearGradient { LinearGradient(colors: [hot, hotDeep], startPoint: .topLeading, endPoint: .bottomTrailing) }
    static let cardGradient = LinearGradient(colors: [Color(red: 25/255, green: 25/255, blue: 29/255), Color(red: 19/255, green: 19/255, blue: 22/255), Color(red: 16/255, green: 16/255, blue: 18/255)], startPoint: .top, endPoint: .bottom)

    static func groupColor(_ g: String) -> Color {
        switch g {
        case "chest": return Color(red: 0.898, green: 0.282, blue: 0.302)
        case "back": return Color(red: 0.357, green: 0.529, blue: 0.902)
        case "shoulders": return Color(red: 0.608, green: 0.773, blue: 0.239)
        case "biceps", "triceps", "forearms": return Color(red: 0.851, green: 0.396, blue: 0.722)
        case "quads", "hams", "glutes", "calves": return Color(red: 0.91, green: 0.639, blue: 0.239)
        case "abs": return Color(red: 0.247, green: 0.722, blue: 0.659)
        default: return Color(red: 0.43, green: 0.42, blue: 0.40)
        }
    }

    /// Colour for a planned day, from what it mostly trains.
    static func dayColor(_ d: PlanDay) -> Color {
        if d.isRest { return Color(red: 0.43, green: 0.42, blue: 0.40) }
        var count: [String: Int] = [:]
        for e in d.exercises { count[ExerciseLibrary.shared.info(e.name).group, default: 0] += 1 }
        let top = count.max { $0.value < $1.value }?.key ?? "other"
        return groupColor(top)
    }

    static func styleUIKit() {
        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        nav.backgroundColor = UIColor(red: 10/255, green: 10/255, blue: 12/255, alpha: 0.92)
        let ink = UIColor(red: 246/255, green: 244/255, blue: 239/255, alpha: 1)
        if let t = UIFont(name: "BarlowCondensed-BlackItalic", size: 20) { nav.titleTextAttributes = [.font: t, .foregroundColor: ink] }
        if let t = UIFont(name: "BarlowCondensed-BlackItalic", size: 38) { nav.largeTitleTextAttributes = [.font: t, .foregroundColor: ink] }
        if let b = UIFont(name: "Barlow-SemiBold", size: 17) {
            nav.buttonAppearance.normal.titleTextAttributes = [.font: b]
            nav.doneButtonAppearance.normal.titleTextAttributes = [.font: b]
        }
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        if let seg = UIFont(name: "BarlowCondensed-Bold", size: 15) {
            UISegmentedControl.appearance().setTitleTextAttributes([.font: seg], for: .normal)
        }
        UITableView.appearance().backgroundColor = .clear
    }
}

// MARK: - The website's background: dark, a warm glow at the top and a fine dot texture

struct GWBackground: View {
    var body: some View {
        ZStack {
            Theme.bg
            RadialGradient(colors: [Theme.accent.opacity(0.16), .clear], center: UnitPoint(x: 0.5, y: -0.1), startRadius: 0, endRadius: 520)
            Canvas { ctx, size in
                let step: CGFloat = 4
                var p = Path()
                var y: CGFloat = 0
                while y < size.height {
                    var x: CGFloat = 0
                    while x < size.width { p.addEllipse(in: CGRect(x: x, y: y, width: 1, height: 1)); x += step }
                    y += step
                }
                ctx.fill(p, with: .color(.white.opacity(0.035)))
            }
            .drawingGroup()
        }
        .ignoresSafeArea()
    }
}

// MARK: - Cards, labels and buttons in the website's style

struct GWCard: ViewModifier {
    var tint: Color? = nil
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Theme.cardGradient)
                    .overlay(alignment: .topLeading) {
                        RadialGradient(colors: [(tint ?? .white).opacity(tint == nil ? 0.05 : 0.18), .clear], center: .topLeading, startRadius: 0, endRadius: 260)
                            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    }
            }
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(tint.map { $0.opacity(0.4) } ?? Theme.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.7), radius: 18, y: 14)
    }
}

extension View {
    func card(tint: Color? = nil, padding: CGFloat = 16) -> some View { modifier(GWCard(tint: tint, padding: padding)) }
    /// An inset well, like the website's input boxes and day strip.
    func well(radius: CGFloat = 16) -> some View {
        background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Theme.inset)
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Color.white.opacity(0.04))))
    }
    func gwScreen() -> some View {
        background(GWBackground()).scrollContentBackground(.hidden)
    }
}

struct GWLabel: View {
    let text: String
    var color: Color = Theme.muted
    init(_ text: String, color: Color = Theme.muted) { self.text = text; self.color = color }
    var body: some View {
        Text(text.uppercased()).font(.gwLabel(12.5)).tracking(1.4).foregroundStyle(color)
    }
}

/// Orange pill button with the website's glossy highlight.
struct BigButtonStyle: ButtonStyle {
    var filled = true
    var hot = false
    var height: CGFloat = 52
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.gwButton(18))
            .textCase(.uppercase)
            .tracking(0.9)
            .frame(maxWidth: .infinity, minHeight: height)
            .foregroundStyle(filled ? Color.white : Theme.accent)
            .background {
                if filled {
                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(hot ? Theme.hotGradient : Theme.gradient)
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(LinearGradient(colors: [.white.opacity(0.22), .clear], startPoint: .top, endPoint: .center)).padding(1))
                        .shadow(color: (hot ? Theme.hot : Theme.accent).opacity(0.55), radius: 12, y: 6)
                } else {
                    RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.accent.opacity(0.9), lineWidth: 1.5)
                }
            }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

/// Small rounded pill button, like SESSION SUMMARY / REORDER on the website.
struct PillButtonStyle: ButtonStyle {
    var filled = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.gwButton(15))
            .textCase(.uppercase)
            .tracking(0.8)
            .padding(.horizontal, 16).frame(minHeight: 40)
            .foregroundStyle(filled ? Color.white : Theme.accent)
            .background {
                if filled {
                    Capsule().fill(Theme.gradient)
                        .overlay(Capsule().fill(LinearGradient(colors: [.white.opacity(0.22), .clear], startPoint: .top, endPoint: .center)).padding(1))
                        .shadow(color: Theme.accent.opacity(0.5), radius: 10, y: 5)
                } else {
                    Capsule().stroke(Theme.accent.opacity(0.9), lineWidth: 1.5)
                }
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}

/// Square icon button like the website's search and settings buttons.
struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(Theme.muted)
            .frame(width: 44, height: 44)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.04)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.1)))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Anton is upright only, so lean it like the website does, keeping its left edge in place.
struct Lean: GeometryEffect {
    var animatableData: CGFloat { get { 0 } set {} }
    func effectValue(size: CGSize) -> ProjectionTransform {
        let k: CGFloat = Theme.female ? 0 : -0.18
        return ProjectionTransform(CGAffineTransform(a: 1, b: 0, c: k, d: 1, tx: -k * size.height, ty: 0))
    }
}
