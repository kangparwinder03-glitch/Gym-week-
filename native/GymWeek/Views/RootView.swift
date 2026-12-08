import SwiftUI
import UIKit

enum Tab: Int, CaseIterable {
    case coach, body, workout, progress, plan
    var title: String { ["Coach", "Body", "Workout", "Progress", "Plan"][rawValue] }
    var icon: String { ["figure.strengthtraining.functional", "scalemass", "dumbbell.fill", "trophy", "calendar"][rawValue] }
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
            screen(.plan) { PlanView() }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                if timer.isRunning { RestBar().transition(.move(edge: .bottom).combined(with: .opacity)) }
                GWTabBar(tab: $tab)
            }
            .animation(.spring(duration: 0.35), value: timer.isRunning)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .overlay {
            if let c = store.celebration { CelebrationView(c: c) { store.celebration = nil } }
        }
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
    @Environment(\.openLooks) var openLooks

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    if Theme.skin.lean {
                        Rectangle().fill(Theme.hotGradient).frame(width: 7, height: 30)
                            .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.3, d: 1, tx: 6, ty: 0))
                    }
                    Text(Theme.upperTitles ? "GYM WEEK" : "Gym Week")
                        .font(Theme.skin.masthead.map { .custom($0.name, size: 38 * $0.scale, relativeTo: .title) } ?? .gwTitle(38))
                        .foregroundStyle(Theme.skin.headerInk ?? Theme.ink)
                        .shadow(color: Theme.hot.opacity(Theme.skin.glow * 0.6), radius: 14)
                        .shadow(color: Theme.skin.hardShadow ?? .clear, radius: 0, x: 3, y: 3)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                Button { openSettings() } label: {
                    HStack(spacing: 6) {
                        Text(store.data.profile.name.isEmpty ? "YOUR TRAINING" : "\(store.data.profile.name.uppercased())'S TRAINING")
                        Image(systemName: "pencil").font(.system(size: 11, weight: .bold))
                    }
                    .font(.gw(12.5, .bold)).tracking(1.5).foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 8)
            HStack(spacing: 8) {
                SexSwitch()
                Button(action: openLooks) { Image(systemName: "paintpalette") }.buttonStyle(IconButtonStyle()).accessibilityLabel("Change the look")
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
                        .background { if on { RoundedRectangle(cornerRadius: 10).fill(Theme.gradient).shadow(color: Theme.accent.opacity(0.7), radius: 6, y: 3) } }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(s == "m" ? "Men's version" : "Women's version")
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 13).fill(Theme.fg.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 13).stroke(Theme.fg.opacity(0.1)))
    }
}

// MARK: - The website's bottom bar with the raised red Workout button

struct GWTabBar: View {
    @Binding var tab: Tab

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { t in
                if t == .workout {
                    Button { select(t) } label: {
                        VStack(spacing: 2) {
                            Image(systemName: t.icon).font(.system(size: 22, weight: .bold))
                            Text(t.title).font(.gw(11, .bold))
                        }
                        .foregroundStyle(Theme.onHot)
                        .frame(width: 70, height: 66)
                        .background(RoundedRectangle(cornerRadius: min(22, Theme.skin.radius), style: .continuous).fill(Theme.hotGradient))
                        .overlay(RoundedRectangle(cornerRadius: min(22, Theme.skin.radius), style: .continuous).stroke(Theme.skin.hardShadow != nil ? Theme.line : Theme.fg.opacity(0.18), lineWidth: Theme.skin.hardShadow != nil ? 2 : 1).padding(1))
                        .padding(4)
                        .background(RoundedRectangle(cornerRadius: min(26, Theme.skin.radius + 4), style: .continuous).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: min(26, Theme.skin.radius + 4), style: .continuous).stroke(Theme.hot.opacity(tab == t ? 0.55 : 0.25), lineWidth: 2))
                        .shadow(color: Theme.hotDeep.opacity(Theme.skin.isLight ? 0.3 : 0.85), radius: 12, y: 8)
                    }
                    .buttonStyle(.plain)
                    .offset(y: -14)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("Workout")
                } else {
                    Button { select(t) } label: {
                        VStack(spacing: 4) {
                            Image(systemName: t.icon).font(.system(size: 20, weight: .regular))
                            Text(t.title).font(.gw(11, .semibold))
                        }
                        .foregroundStyle(tab == t ? Theme.ink : Theme.muted)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .overlay(alignment: .top) {
                            if tab == t { Capsule().fill(Theme.accent).frame(width: 22, height: 3).offset(y: -6) }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 6).padding(.top, 8)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 22, topTrailingRadius: 22, style: .continuous)
                .fill(LinearGradient(colors: [Theme.card.opacity(0.96), Theme.skin.isLight ? Theme.card : Theme.bg], startPoint: .top, endPoint: .bottom))
                .overlay(UnevenRoundedRectangle(topLeadingRadius: 22, topTrailingRadius: 22, style: .continuous).stroke(Theme.skin.hardShadow != nil || Theme.skin.id == "news" ? Theme.line : Theme.fg.opacity(0.06), lineWidth: Theme.skin.hardShadow != nil ? 2 : 1))
                .shadow(color: .black.opacity(Theme.skin.isLight ? 0.12 : 0.9), radius: 15, y: -6)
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
        Text(text).font(.gwDisplay(34)).gwTitleCase().modifier(Lean())
    }
}
