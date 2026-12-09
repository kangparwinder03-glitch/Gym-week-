import SwiftUI
import UIKit
import UserNotifications

@main
struct GymWeekApp: App {
    @StateObject private var store = Store.shared
    @StateObject private var timer = RestTimer.shared
    @Environment(\.scenePhase) private var phase
    @State private var openedFile: URL?
    @State private var importNote: String?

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
            .onOpenURL { url in if url.isFileURL { openedFile = url } }
            .confirmationDialog("Bring in your Gym Week data from this file?", isPresented: Binding(get: { openedFile != nil }, set: { if !$0 { openedFile = nil } }), titleVisibility: .visible) {
                Button("Bring it in") {
                    if let u = openedFile { importNote = store.importFile(u) ? "Your data is in." : "That file isn't a Gym Week backup." }
                    openedFile = nil
                }
                Button("Cancel", role: .cancel) { openedFile = nil }
            } message: { Text("This replaces the plan and workouts in the app with the ones in the file.") }
            .alert(importNote ?? "", isPresented: Binding(get: { importNote != nil }, set: { if !$0 { importNote = nil } })) { Button("OK") {} }
            .onChange(of: phase) { _, p in
                if p == .background { store.saveNow() }
                if p == .active { PhoneConnectivity.shared.pushToday() }
            }
        }
    }
}

// MARK: - Fonts: each look has its own (the default look uses Barlow, Barlow Condensed and Anton like the website)

extension Font {
    static func spec(_ f: FontSpec, _ size: CGFloat, _ style: Font.TextStyle = .body) -> Font {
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
    /// Card headings and names (the website's h3 style).
    static func gwTitle(_ size: CGFloat) -> Font { spec(Theme.skin.exTitle, size, .title) }
    /// The GYM WEEK title in the header.
    static func gwHeader(_ size: CGFloat) -> Font { spec(Theme.skin.title, size, .title) }
    static func gwButton(_ size: CGFloat = 16) -> Font { spec(Theme.skin.button, size, .headline) }
    /// Small capitals labels like "TODAY'S TARGET".
    static func gwLabel(_ size: CGFloat = 12.5) -> Font { spec(Theme.skin.label, size, .caption) }
    /// Big numbers.
    static func gwNumber(_ size: CGFloat) -> Font { spec(Theme.skin.number, size, .title) }
    /// Day names and page titles.
    static func gwDisplay(_ size: CGFloat) -> Font { spec(Theme.skin.dayTitle, size, .largeTitle) }
    static func gwTab(_ size: CGFloat) -> Font { spec(Theme.skin.tabFont, size, .caption2) }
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

    /// The website's colours for muscle groups and workouts.
    static func groupColor(_ g: String) -> Color {
        switch g {
        case "chest": return Color(hex: 0xff6b6b)
        case "back": return Color(hex: 0x4dabf7)
        case "shoulders": return Color(hex: 0x69db7c)
        case "biceps", "triceps", "forearms": return Color(hex: 0xf783ac)
        case "quads", "hams", "calves": return Color(hex: 0xffd43b)
        case "glutes": return Color(hex: 0xff922b)
        case "abs": return Color(hex: 0x38d9a9)
        case "cardio": return Color(hex: 0xff5f8f)
        default: return Color(hex: 0xb197fc)
        }
    }

    /// The day's colour as hex, for the Watch.
    static func dayHex(_ d: PlanDay) -> String {
        if let c = d.color { return c }
        var count: [String: Int] = [:]
        for e in d.exercises { count[ExerciseLibrary.shared.info(e.name).group, default: 0] += 1 }
        switch count.max(by: { $0.value < $1.value })?.key ?? "" {
        case "chest": return "#ff6b6b"
        case "back": return "#4dabf7"
        case "shoulders": return "#69db7c"
        case "biceps", "triceps", "forearms": return "#f783ac"
        case "quads", "hams", "calves": return "#ffd43b"
        case "glutes": return "#ff922b"
        case "abs": return "#38d9a9"
        default: return "#ff3d3d"
        }
    }

    /// Colour for a planned day, from what it mostly trains.
    static func dayColor(_ d: PlanDay) -> Color {
        if d.isRest { return Color(red: 0.43, green: 0.42, blue: 0.40) }
        if let h = d.color, let v = UInt32(h.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) { return Color(hex: v) }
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
        let shape = RoundedRectangle(cornerRadius: min(s.cardRadius, 26), style: .continuous)
        let ring: Color = (s.cardDayRing ? tint?.opacity(0.4) : nil) ?? s.cardBorder
        return content
            .padding(padding)
            .background {
                ZStack {
                    if let h = s.hardShadow { shape.fill(h).offset(x: 5, y: 5) }
                    shape.fill(LinearGradient(colors: [s.card, s.card2], startPoint: .top, endPoint: .bottom))
                    if !s.isLight {
                        RadialGradient(colors: [Color.white.opacity(0.05), .clear], center: .topLeading, startRadius: 0, endRadius: 260).clipShape(shape)
                    }
                }
            }
            .overlay(shape.stroke(ring, style: StrokeStyle(lineWidth: s.cardBorderWidth, dash: s.dashed ? [7, 4] : [])))
            .overlay(alignment: .top) {
                if s.cardTopBar, let t = tint { Rectangle().fill(t).frame(height: 3) }
            }
            .shadow(color: .black.opacity(s.shadowOpacity), radius: s.isLight ? 8 : 20, y: s.isLight ? 4 : 16)
    }
}

extension View {
    func card(tint: Color? = nil, padding: CGFloat = 16) -> some View { modifier(GWCard(tint: tint, padding: padding)) }
    /// An inset well, like the website's Last time box and steppers.
    func well(radius: CGFloat = 14) -> some View {
        let s = Theme.skin
        let r = min(radius, s.wellRadius)
        return background(RoundedRectangle(cornerRadius: r, style: .continuous).fill(s.inset)
            .overlay(RoundedRectangle(cornerRadius: r, style: .continuous).stroke(s.hardShadow != nil ? s.line.opacity(0.6) : Theme.fg.opacity(0.05), lineWidth: s.hardShadow != nil ? 1.5 : 1)))
    }
    func gwScreen() -> some View {
        background(GWBackground()).scrollContentBackground(.hidden)
    }
    /// Titles in upper case on looks that use capitals.
    func gwTitleCase() -> some View { textCase(Theme.skin.exTitleUpper ? .uppercase : nil) }
    func gwDayCase() -> some View { textCase(Theme.skin.dayTitleUpper ? .uppercase : nil) }
}

struct GWLabel: View {
    let text: String
    var color: Color = Theme.muted
    init(_ text: String, color: Color = Theme.muted) { self.text = text; self.color = color }
    var body: some View {
        Text(text.uppercased()).font(.gwLabel(12.5)).tracking(Theme.skin.id == "arcade" ? 0.3 : 1.3).foregroundStyle(color)
    }
}

/// The shiny gradient fill the website puts on its buttons.
struct ButtonFill: View {
    let top: Color, bottom: Color, radius: CGFloat
    var border: Color? = nil
    var borderWidth: CGFloat = 0
    var shine = true
    var hard: Color? = nil
    var dashed = false
    var outline = false
    var glow: Color? = nil
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            if let h = hard { shape.fill(h).offset(x: 3, y: 3) }
            if outline {
                shape.fill(Color.white.opacity(0.03))
            } else {
                shape.fill(LinearGradient(colors: [top, bottom], startPoint: .topLeading, endPoint: .bottomTrailing))
                if shine {
                    shape.fill(LinearGradient(colors: [.white.opacity(0.22), .clear], startPoint: .top, endPoint: .center)).padding(1)
                    shape.stroke(LinearGradient(colors: [.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center), lineWidth: 1)
                }
            }
            if let b = border, borderWidth > 0 || outline {
                shape.stroke(b, style: StrokeStyle(lineWidth: max(borderWidth, 1), dash: dashed ? [5, 3] : []))
            }
        }
        .shadow(color: (glow ?? .clear).opacity(0.75), radius: 9, y: 6)
    }
}

/// Big buttons like ADD SET and SEE YOUR RECAP.
struct BigButtonStyle: ButtonStyle {
    var filled = true
    var hot = false
    var height: CGFloat = 52
    func makeBody(configuration: Configuration) -> some View {
        let s = Theme.skin
        let r = min(14, s.accentRadius)
        let top = hot ? s.hot : s.accent, bottom = hot ? s.hotDeep : s.accentDeep
        return configuration.label
            .font(.gwButton(17))
            .textCase(.uppercase)
            .tracking(s.id == "arcade" ? 0 : 0.9)
            .frame(maxWidth: .infinity, minHeight: height)
            .foregroundStyle(filled ? (hot ? s.onHot : s.onAccent) : top)
            .background {
                if filled {
                    ButtonFill(top: top, bottom: bottom, radius: r, border: s.buttonBorder, borderWidth: s.buttonBorderWidth, shine: s.buttonShine,
                               hard: s.hardShadow, glow: s.isLight || s.id == "dark" ? nil : top)
                } else {
                    RoundedRectangle(cornerRadius: r, style: .continuous).stroke(top.opacity(0.9), style: StrokeStyle(lineWidth: 1.5, dash: s.dashed ? [6, 4] : []))
                }
            }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

/// Small pill buttons like REORDER and FOCUS MODE.
struct PillButtonStyle: ButtonStyle {
    var filled = true
    func makeBody(configuration: Configuration) -> some View {
        let s = Theme.skin
        let r = min(s.pillRadius, 40)
        return configuration.label
            .font(.gwButton(13.5))
            .textCase(.uppercase)
            .tracking(s.id == "arcade" ? 0 : 1)
            .padding(.horizontal, 13).frame(minHeight: 32)
            .foregroundStyle(filled ? s.onPill : s.pill)
            .background {
                if filled {
                    ButtonFill(top: s.pill, bottom: s.pillDeep, radius: r, border: s.pillBorder ?? s.buttonBorder, borderWidth: s.pillBorder != nil ? 1 : s.buttonBorderWidth,
                               shine: s.buttonShine, hard: s.hardShadow, dashed: s.pillDashed, outline: s.pillOutline, glow: s.isLight || s.id == "dark" || s.pillOutline ? nil : s.pill)
                } else {
                    RoundedRectangle(cornerRadius: r, style: .continuous).stroke(s.pill.opacity(0.9), style: StrokeStyle(lineWidth: 1.5, dash: s.pillDashed ? [5, 3] : []))
                }
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}

/// The hero's LET'S GO button.
struct GoButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let s = Theme.skin
        let r = min(s.accentRadius, 40)
        return configuration.label
            .font(.gwButton(14.5))
            .textCase(.uppercase)
            .tracking(s.id == "arcade" ? 0 : 0.9)
            .padding(.horizontal, 18).padding(.vertical, 9)
            .foregroundStyle(s.onAccent)
            .background(ButtonFill(top: s.accent, bottom: s.accentDeep, radius: r, border: s.buttonBorder, borderWidth: s.buttonBorderWidth,
                                   shine: s.buttonShine, hard: s.hardShadow, glow: s.isLight || s.id == "dark" ? nil : s.accent))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}

/// Square icon button like the website's search and settings buttons.
struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let s = Theme.skin
        let r = min(s.iconRadius, 14)
        return configuration.label
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(s.isLight ? s.ink : s.muted)
            .frame(width: 42, height: 42)
            .background(RoundedRectangle(cornerRadius: r, style: .continuous).fill(s.iconBg))
            .overlay(RoundedRectangle(cornerRadius: r, style: .continuous).stroke(s.iconBorder, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Anton is upright only, so lean it like the website does, keeping its left edge in place.
struct Lean: GeometryEffect {
    var animatableData: CGFloat { get { 0 } set {} }
    func effectValue(size: CGSize) -> ProjectionTransform {
        let k: CGFloat = Theme.skin.lean ? -0.2 : 0
        return ProjectionTransform(CGAffineTransform(a: 1, b: 0, c: k, d: 1, tx: -k * size.height, ty: 0))
    }
}
