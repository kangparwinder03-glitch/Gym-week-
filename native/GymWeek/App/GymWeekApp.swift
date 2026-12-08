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
        Theme.apply(Store.shared.data.profile)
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
            .preferredColorScheme(Theme.skin.isLight ? .light : .dark)
            .id(store.data.profile.sex + (store.data.profile.look ?? "normal"))   // redraw everything when the look changes
            .onAppear {
                Theme.apply(store.data.profile)
                store.checkBadges()
                var pending: DispatchWorkItem?
                store.onChange = {
                    Theme.apply(Store.shared.data.profile)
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

// MARK: - Fonts: each look has its own (the default look uses Barlow, Barlow Condensed and Anton like the website)

extension Font {
    private static func spec(_ f: FontSpec, _ size: CGFloat, _ style: Font.TextStyle) -> Font {
        .custom(f.name, size: size * f.scale, relativeTo: style)
    }
    /// Body text.
    static func gw(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let s = Theme.skin
        switch weight {
        case .bold, .heavy, .black: return spec(s.bodyBold, size, .body)
        case .semibold: return spec(s.bodySemibold, size, .body)
        case .medium: return spec(s.bodyMedium, size, .body)
        default: return spec(s.bodyRegular, size, .body)
        }
    }
    /// Headings.
    static func gwTitle(_ size: CGFloat) -> Font { spec(Theme.skin.title, size, .title) }
    static func gwButton(_ size: CGFloat = 16) -> Font { spec(Theme.skin.button, size, .headline) }
    /// Small capitals labels like "TODAY'S TARGET".
    static func gwLabel(_ size: CGFloat = 12.5) -> Font { spec(Theme.skin.label, size, .caption) }
    /// Big numbers.
    static func gwNumber(_ size: CGFloat) -> Font { spec(Theme.skin.number, size, .title) }
    /// The day name on the workout screen and page titles.
    static func gwDisplay(_ size: CGFloat) -> Font { spec(Theme.skin.display, size, .largeTitle) }
}

// MARK: - Colours (from the current look)

enum Theme {
    nonisolated(unsafe) static var female = false
    nonisolated(unsafe) static var skin: Skin = Skin.normal(female: false)

    /// Switch to the profile's look and men's/women's colours.
    static func apply(_ p: Profile) {
        female = p.sex == "f"
        skin = Skin.make(p.look ?? "normal", female: female)
        styleUIKit()
    }

    static var bg: Color { skin.bg }
    static var ink: Color { skin.ink }
    static var muted: Color { skin.muted }
    static var line: Color { skin.line }
    static var card: Color { skin.card }
    static var card2: Color { skin.card2 }
    static var inset: Color { skin.inset }
    /// White on dark looks, black on light looks, for faint fills and strokes.
    static var fg: Color { skin.fg }
    static var onAccent: Color { skin.onAccent }
    static var onHot: Color { skin.onHot }
    /// A slightly sunken fill for boxes inside cards.
    static var sunk: Color { skin.isLight ? Color.black.opacity(0.05) : Color.black.opacity(0.25) }
    static var good: Color { skin.isLight ? Color(red: 0.12, green: 0.6, blue: 0.3) : Color(red: 0.30, green: 0.82, blue: 0.45) }
    static var gold: Color { skin.isLight ? Color(red: 0.78, green: 0.55, blue: 0.0) : Color(red: 1.0, green: 0.83, blue: 0.23) }
    static var upperTitles: Bool { skin.upperTitles }

    static var accent: Color { skin.accent }
    static var accentDeep: Color { skin.accentDeep }
    static var hot: Color { skin.hot }
    static var hotDeep: Color { skin.hotDeep }

    static var gradient: LinearGradient { LinearGradient(colors: [accent, accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing) }
    static var hotGradient: LinearGradient { LinearGradient(colors: [hot, hotDeep], startPoint: .topLeading, endPoint: .bottomTrailing) }
    static var cardGradient: LinearGradient { LinearGradient(colors: [skin.card, skin.card, skin.card2.opacity(skin.isLight ? 1 : 0.85)], startPoint: .top, endPoint: .bottom) }

    static func groupColor(_ g: String) -> Color {
        if skin.id == "dark" {
            switch g {
            case "chest": return Color(hex: 0xb8b8b8)
            case "back": return Color(hex: 0xa4a4a4)
            case "quads", "hams", "glutes", "calves": return Color(hex: 0xcfcfcf)
            default: return Color(hex: 0x8f8f8f)
            }
        }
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
        nav.backgroundColor = UIColor(skin.bg).withAlphaComponent(0.94)
        let ink = UIColor(skin.ink)
        if let t = UIFont(name: skin.title.name, size: 20 * skin.title.scale) { nav.titleTextAttributes = [.font: t, .foregroundColor: ink] }
        if let t = UIFont(name: skin.title.name, size: 36 * skin.title.scale) { nav.largeTitleTextAttributes = [.font: t, .foregroundColor: ink] }
        if let b = UIFont(name: skin.bodySemibold.name, size: 17 * skin.bodySemibold.scale) {
            nav.buttonAppearance.normal.titleTextAttributes = [.font: b]
            nav.doneButtonAppearance.normal.titleTextAttributes = [.font: b]
        }
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        if let seg = UIFont(name: skin.label.name, size: 15 * skin.label.scale) {
            UISegmentedControl.appearance().setTitleTextAttributes([.font: seg], for: .normal)
        }
        UITableView.appearance().backgroundColor = .clear
    }
}

// MARK: - Background of every screen

struct GWBackground: View {
    var body: some View { SkinTexture(skin: Theme.skin) }
}

// MARK: - Cards, labels and buttons in the current look's style

struct GWCard: ViewModifier {
    var tint: Color? = nil
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        let s = Theme.skin
        let shape = RoundedRectangle(cornerRadius: s.radius, style: .continuous)
        return content
            .padding(padding)
            .background {
                ZStack {
                    if let h = s.hardShadow { shape.fill(tint ?? h).offset(x: 4, y: 4) }
                    shape.fill(Theme.cardGradient)
                        .overlay(alignment: .topLeading) {
                            RadialGradient(colors: [(tint ?? s.fg).opacity(tint == nil ? (s.isLight ? 0 : 0.05) : (s.isLight ? 0.1 : 0.18)), .clear], center: .topLeading, startRadius: 0, endRadius: 260)
                                .clipShape(shape)
                        }
                }
            }
            .overlay(
                shape.stroke(s.hardShadow != nil ? s.line : (tint.map { $0.opacity(s.isLight ? 0.7 : 0.4) } ?? s.line),
                             style: StrokeStyle(lineWidth: s.borderWidth, dash: s.dashed ? [7, 4] : []))
            )
            .overlay {
                if s.id == "news" { shape.inset(by: 3).stroke(s.line.opacity(0.5), lineWidth: 0.5) }
            }
            .shadow(color: .black.opacity(s.shadowOpacity), radius: s.isLight ? 8 : 18, y: s.isLight ? 4 : 14)
            .shadow(color: (tint ?? s.accent).opacity(s.glow > 0.5 && tint != nil ? 0.25 : 0), radius: 18)
    }
}

extension View {
    func card(tint: Color? = nil, padding: CGFloat = 16) -> some View { modifier(GWCard(tint: tint, padding: padding)) }
    /// An inset well, like the website's input boxes and day strip.
    func well(radius: CGFloat = 16) -> some View {
        let r = min(radius, Theme.skin.radius == 0 ? 0 : radius)
        return background(RoundedRectangle(cornerRadius: r, style: .continuous).fill(Theme.inset)
            .overlay(RoundedRectangle(cornerRadius: r, style: .continuous).stroke(Theme.skin.hardShadow != nil ? Theme.line.opacity(0.6) : Theme.fg.opacity(0.06), lineWidth: Theme.skin.hardShadow != nil ? 1.5 : 1)))
    }
    func gwScreen() -> some View {
        background(GWBackground()).scrollContentBackground(.hidden)
    }
    /// Titles in upper case on looks that use capitals.
    func gwTitleCase() -> some View { textCase(Theme.upperTitles ? .uppercase : nil) }
}

struct GWLabel: View {
    let text: String
    var color: Color = Theme.muted
    init(_ text: String, color: Color = Theme.muted) { self.text = text; self.color = color }
    var body: some View {
        Text(text.uppercased()).font(.gwLabel(12.5)).tracking(Theme.skin.id == "arcade" ? 0.3 : 1.4).foregroundStyle(color)
    }
}

/// The main button, in the look's accent colour.
struct BigButtonStyle: ButtonStyle {
    var filled = true
    var hot = false
    var height: CGFloat = 52
    func makeBody(configuration: Configuration) -> some View {
        let s = Theme.skin
        let shape = RoundedRectangle(cornerRadius: s.buttonRadius, style: .continuous)
        let base = hot ? Theme.hot : Theme.accent
        return configuration.label
            .font(.gwButton(18))
            .textCase(s.upperTitles || s.id == "news" ? .uppercase : nil)
            .tracking(s.id == "arcade" ? 0 : 0.9)
            .frame(maxWidth: .infinity, minHeight: height)
            .foregroundStyle(filled ? (hot ? Theme.onHot : Theme.onAccent) : base)
            .background {
                if filled {
                    ZStack {
                        if let h = s.hardShadow { shape.fill(h).offset(x: 3, y: 3) }
                        shape.fill(hot ? Theme.hotGradient : Theme.gradient)
                            .overlay(shape.fill(LinearGradient(colors: [.white.opacity(s.isLight || s.hardShadow != nil ? 0 : 0.22), .clear], startPoint: .top, endPoint: .center)).padding(1))
                            .overlay(shape.stroke(s.hardShadow != nil ? s.line : .clear, lineWidth: s.borderWidth))
                    }
                    .shadow(color: base.opacity(s.isLight ? 0 : 0.35 + s.glow * 0.3), radius: 12, y: 6)
                } else {
                    shape.stroke(base.opacity(0.9), style: StrokeStyle(lineWidth: max(1.5, s.borderWidth), dash: s.dashed ? [6, 4] : []))
                }
            }
            .offset(x: configuration.isPressed && s.hardShadow != nil ? 2 : 0, y: configuration.isPressed && s.hardShadow != nil ? 2 : 0)
            .scaleEffect(configuration.isPressed && s.hardShadow == nil ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

/// Small pill button, like SESSION SUMMARY / REORDER on the website.
struct PillButtonStyle: ButtonStyle {
    var filled = true
    func makeBody(configuration: Configuration) -> some View {
        let s = Theme.skin
        let shape = RoundedRectangle(cornerRadius: s.buttonRadius == 0 ? 0 : 40, style: .continuous)
        return configuration.label
            .font(.gwButton(15))
            .textCase(s.upperTitles || s.id == "news" ? .uppercase : nil)
            .tracking(s.id == "arcade" ? 0 : 0.8)
            .padding(.horizontal, 16).frame(minHeight: 40)
            .foregroundStyle(filled ? Theme.onAccent : Theme.accent)
            .background {
                if filled {
                    ZStack {
                        if let h = s.hardShadow { shape.fill(h).offset(x: 2.5, y: 2.5) }
                        shape.fill(Theme.gradient)
                            .overlay(shape.fill(LinearGradient(colors: [.white.opacity(s.isLight || s.hardShadow != nil ? 0 : 0.22), .clear], startPoint: .top, endPoint: .center)).padding(1))
                            .overlay(shape.stroke(s.hardShadow != nil ? s.line : .clear, lineWidth: min(s.borderWidth, 2.5)))
                    }
                    .shadow(color: Theme.accent.opacity(s.isLight ? 0 : 0.4 + s.glow * 0.2), radius: 10, y: 5)
                } else {
                    shape.stroke(Theme.accent.opacity(0.9), style: StrokeStyle(lineWidth: max(1.5, min(s.borderWidth, 2.5)), dash: s.dashed ? [6, 4] : []))
                }
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}

/// Square icon button like the website's search and settings buttons.
struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let s = Theme.skin
        let r: CGFloat = s.radius == 0 ? 0 : 14
        return configuration.label
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(s.isLight ? Theme.ink : Theme.muted)
            .frame(width: 44, height: 44)
            .background(RoundedRectangle(cornerRadius: r, style: .continuous).fill(s.isLight ? Theme.card : Color.white.opacity(0.04)))
            .overlay(RoundedRectangle(cornerRadius: r, style: .continuous).stroke(s.hardShadow != nil ? s.line : Theme.fg.opacity(0.1), lineWidth: s.hardShadow != nil ? 2 : 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Anton is upright only, so lean it like the website does, keeping its left edge in place.
struct Lean: GeometryEffect {
    var animatableData: CGFloat { get { 0 } set {} }
    func effectValue(size: CGSize) -> ProjectionTransform {
        let k: CGFloat = Theme.skin.lean ? -0.18 : 0
        return ProjectionTransform(CGAffineTransform(a: 1, b: 0, c: k, d: 1, tx: -k * size.height, ty: 0))
    }
}
