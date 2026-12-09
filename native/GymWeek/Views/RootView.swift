import SwiftUI
import UIKit

enum Tab: Int, CaseIterable {
    case coach, body, workout, progress, arena
    var title: String { ["Coach", "Body", "Workout", "Progress", "Arena"][rawValue] }
    var icon: String { ["figure.arms.open", "scalemass", "dumbbell.fill", "trophy", "figure.fencing"][rawValue] }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var timer: RestTimer
    @State private var tab: Tab = Tab(rawValue: UserDefaults.standard.object(forKey: "tab") == nil ? 2 : UserDefaults.standard.integer(forKey: "tab")) ?? .workout
    @State private var showSettings = UserDefaults.standard.bool(forKey: "showSettings")
    @State private var showSearch = false
    @State private var showLooks = UserDefaults.standard.bool(forKey: "showLooks") || LookPicker.consumeReopen()

    var body: some View {
        TabView(selection: $tab) {
            screen(.coach) { CoachTab() }
            screen(.body) { BodyTab() }
            screen(.workout) { TodayView() }
            screen(.progress) { ProgressTab() }
            screen(.arena) { ArenaTab() }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                UndoToast()
                if timer.isRunning { RestBar().transition(.move(edge: .bottom).combined(with: .opacity)) }
                GWTabBar(tab: $tab)
            }
            .animation(.spring(duration: 0.35), value: timer.isRunning)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .overlay { CRTOverlay() }
        .overlay {
            if let f = store.extraFX { ExtraFX(pb: f) { store.extraFX = nil } }
        }
        .overlay {
            if let c = store.celebration {
                let parts = c.detail.components(separatedBy: ", ")
                PopCard(tag: c.headline.lowercased().contains("badge") ? "Badge unlocked" : (c.headline.lowercased().contains("rep") ? "Rep PB" : "New PB"),
                        big: parts.first ?? c.detail, ex: c.exercise, sub: parts.dropFirst().joined(separator: ", ").capitalizedFirst,
                        isRep: c.headline.lowercased().contains("rep")) { store.celebration = nil }
            } else if let f = store.fightCard {
                ScorecardView(card: f) { store.fightCard = nil }
            } else { ArenaPopView() }
        }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { store.checkArenaPops() } }
        .sheet(isPresented: $showSettings) { NavigationStack { SettingsTab() } }
        .sheet(isPresented: $showSearch) { NavigationStack { LibraryBrowser() } }
        .environment(\.openSettings, { showSettings = true })
        .sheet(isPresented: $showLooks) { NavigationStack { LookPicker() }.presentationDetents([.large]) }
        .environment(\.openSearch, { showSearch = true })
        .environment(\.openLooks, { showLooks = true })
    }

    private func screen<V: View>(_ t: Tab, @ViewBuilder _ v: () -> V) -> some View {
        NavigationStack { v() }
            .toolbar(.hidden, for: .tabBar)
            .tag(t)
    }
}

// MARK: - Actions the header buttons need

private struct OpenSettingsKey: EnvironmentKey { static let defaultValue: () -> Void = {} }
private struct OpenSearchKey: EnvironmentKey { static let defaultValue: () -> Void = {} }
private struct OpenLooksKey: EnvironmentKey { static let defaultValue: () -> Void = {} }
extension EnvironmentValues {
    var openSettings: () -> Void { get { self[OpenSettingsKey.self] } set { self[OpenSettingsKey.self] = newValue } }
    var openSearch: () -> Void { get { self[OpenSearchKey.self] } set { self[OpenSearchKey.self] = newValue } }
    var openLooks: () -> Void { get { self[OpenLooksKey.self] } set { self[OpenLooksKey.self] = newValue } }
}

// MARK: - The website's header: GYM WEEK, NAME'S TRAINING, ♂/♀, search and settings

struct GWHeader: View {
    @EnvironmentObject var store: Store
    @Environment(\.openSettings) var openSettings
    @Environment(\.openSearch) var openSearch

    var body: some View {
        let s = Theme.skin
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    if s.titleSlash {
                        Rectangle().fill(LinearGradient(colors: [s.hot, s.hotDeep], startPoint: .top, endPoint: .bottom)).frame(width: 6, height: 26)
                            .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.3, d: 1, tx: 6, ty: 0))
                            .shadow(color: s.hot.opacity(0.8), radius: 6)
                    }
                    Text(s.titleUpper ? "GYM WEEK" : "Gym week")
                        .font(.gwHeader(36))
                        .foregroundStyle(s.titleColor)
                        .shadow(color: s.titleGlow.map { _ in Color.white } ?? .clear, radius: 1)
                        .shadow(color: s.titleGlow ?? .clear, radius: 8)
                        .shadow(color: (s.titleGlow ?? .clear).opacity(s.glow >= 1 ? 1 : 0.8), radius: 18)
                        .shadow(color: (s.titleGlow ?? .clear).opacity(0.5), radius: 34)
                        .shadow(color: s.titleHard ?? .clear, radius: 0, x: 3, y: 3)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                Button { openSettings() } label: {
                    HStack(spacing: 6) {
                        Text(store.data.profile.name.isEmpty ? "YOUR TRAINING" : "\(store.data.profile.name.uppercased())'S TRAINING")
                        Text("✎").font(.system(size: 12))
                    }
                    .font(.gw(12.5, .bold)).tracking(1.5).foregroundStyle(s.who)
                    .lineLimit(1).minimumScaleFactor(0.7)
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 8)
            HStack(spacing: 8) {
                SexSwitch()
                Button(action: openSearch) { Image(systemName: "magnifyingglass") }.buttonStyle(IconButtonStyle()).accessibilityLabel("Search exercises")
                Button(action: openSettings) { Image(systemName: "gearshape") }.buttonStyle(IconButtonStyle()).accessibilityLabel("Settings")
            }
        }
        .padding(.top, 4)
    }
}

struct SexSwitch: View {
    @EnvironmentObject var store: Store
    var body: some View {
        HStack(spacing: 2) {
            ForEach(["m", "f"], id: \.self) { s in
                let on = store.data.profile.sex == s
                Button {
                    store.data.profile.sex = s
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    Text(s == "m" ? "♂" : "♀").font(.system(size: 19, weight: .bold))
                        .frame(width: 34, height: 36)
                        .foregroundStyle(on ? Theme.onAccent : Theme.muted)
                        .background { if on { RoundedRectangle(cornerRadius: min(10, Theme.skin.iconRadius)).fill(Theme.gradient).shadow(color: Theme.accent.opacity(0.7), radius: 6, y: 3) } }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(s == "m" ? "Men's version" : "Women's version")
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: min(13, Theme.skin.iconRadius)).fill(Theme.skin.iconBg))
        .overlay(RoundedRectangle(cornerRadius: min(13, Theme.skin.iconRadius)).stroke(Theme.skin.iconBorder))
    }
}

// MARK: - The website's bottom bar with the raised red Workout button

struct GWTabBar: View {
    @Binding var tab: Tab

    var body: some View {
        let s = Theme.skin
        let top = UnevenRoundedRectangle(topLeadingRadius: s.navRadius, topTrailingRadius: s.navRadius, style: .continuous)
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { t in
                if t == .workout {
                    Button { select(t) } label: {
                        VStack(spacing: 3) {
                            Image(systemName: t.icon).font(.system(size: 21, weight: .bold))
                            Text(t.title).font(.gwTab(10.5))
                        }
                        .foregroundStyle(s.onHot)
                        .frame(width: 64, height: 64)
                        .background(RoundedRectangle(cornerRadius: s.pillRadius == 0 ? 2 : 22, style: .continuous)
                            .fill(LinearGradient(colors: [s.hot, s.hotDeep], startPoint: UnitPoint(x: 0.33, y: 0), endPoint: UnitPoint(x: 0.67, y: 1)))
                            .shadow(color: s.hotDeep.opacity(s.isLight ? 0.35 : 0.85), radius: 8, y: 10))
                        // the website's two rings: a 4 pt gap in the bar colour, then a 2 pt glow ring
                        .background(RoundedRectangle(cornerRadius: s.pillRadius == 0 ? 4 : 26, style: .continuous).fill(s.navTop).padding(-4))
                        .background(RoundedRectangle(cornerRadius: s.pillRadius == 0 ? 6 : 28, style: .continuous).fill(s.hot.opacity(0.55)).padding(-6))
                    }
                    .buttonStyle(.plain)
                    .offset(y: -16)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("Workout")
                } else {
                    Button { select(t) } label: {
                        VStack(spacing: 4) {
                            Image(systemName: t.icon).font(.system(size: 20, weight: .regular))
                            Text(t.title).font(.gwTab(11))
                        }
                        .foregroundStyle(tab == t ? s.ink : s.tabInk)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .overlay(alignment: .top) {
                            if tab == t { Capsule().fill(s.accent).frame(width: 22, height: 3).offset(y: -6) }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(t.title)
                }
            }
        }
        .padding(.horizontal, 6).padding(.top, 8)
        .background {
            top.fill(LinearGradient(colors: [s.navTop, s.navBottom], startPoint: .top, endPoint: .bottom))
                .overlay(alignment: .top) { top.stroke(s.navBorder, lineWidth: s.navBorderWidth).mask(Rectangle().frame(height: 30).frame(maxHeight: .infinity, alignment: .top)) }
                .shadow(color: .black.opacity(s.isLight ? 0.12 : 0.9), radius: 15, y: -6)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func select(_ t: Tab) {
        if tab != t { UISelectionFeedbackGenerator().selectionChanged() }
        tab = t
    }
}

/// The rest countdown that sits above the bottom bar while you rest.
struct RestBar: View {
    @EnvironmentObject var timer: RestTimer

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().stroke(Theme.fg.opacity(0.12), lineWidth: 5)
                Circle().trim(from: 0, to: timer.progress).stroke(Theme.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90))
            }
            .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 0) {
                Text(timeString(timer.remaining)).font(.gwNumber(30)).monospacedDigit()
                Text(timer.nextUp.isEmpty ? "Rest" : "Next: \(timer.nextUp)").font(.gw(12)).foregroundStyle(Theme.muted).lineLimit(1)
            }
            Spacer()
            Button("−15") { timer.add(-15) }.buttonStyle(PillButtonStyle(filled: false))
            Button("+15") { timer.add(15) }.buttonStyle(PillButtonStyle(filled: false))
            Button { timer.stop() } label: { Image(systemName: "xmark") }.buttonStyle(IconButtonStyle()).accessibilityLabel("Skip rest")
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.card.opacity(0.97)))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.accent.opacity(0.45)))
        .shadow(color: .black.opacity(Theme.skin.isLight ? 0.15 : 0.8), radius: 16, y: 6)
        .padding(.horizontal, 12)
    }
}

func timeString(_ t: TimeInterval) -> String {
    let s = Int(t.rounded(.up))
    return String(format: "%d:%02d", s / 60, s % 60)
}

struct CelebrationView: View {
    let c: Celebration
    var close: () -> Void
    @State private var pop = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea().onTapGesture(perform: close)
            VStack(spacing: 12) {
                Image(systemName: "trophy.fill").font(.system(size: 64)).foregroundStyle(Theme.gold)
                    .shadow(color: Theme.gold.opacity(0.6), radius: 18)
                    .scaleEffect(pop ? 1 : 0.3).rotationEffect(.degrees(pop ? 0 : -30))
                GWLabel(c.headline, color: Theme.accent)
                Text(c.exercise).font(.gwTitle(34)).gwTitleCase().multilineTextAlignment(.center)
                Text(c.detail).font(.gw(17, .semibold)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                Button("Nice!", action: close).buttonStyle(BigButtonStyle()).padding(.top, 8)
            }
            .padding(28)
            .card(tint: Theme.accent)
            .padding(28)
            .scaleEffect(pop ? 1 : 0.8).opacity(pop ? 1 : 0)
        }
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(duration: 0.5, bounce: 0.5)) { pop = true }
        }
    }
}

/// A page title in the website's style, used at the top of each tab under the header.
struct GWTitle: View {
    let text: String
    var body: some View {
        Text(text).font(.gwDisplay(32)).gwDayCase().modifier(Lean())
    }
}
