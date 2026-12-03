import UIKit
import SwiftUI

struct RootView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var timer: RestTimer
    @State private var tab = UserDefaults.standard.integer(forKey: "tab")

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { TodayView() }
                .tabItem { Label("Workout", systemImage: "dumbbell.fill") }.tag(0)
            NavigationStack { PlanView() }
                .tabItem { Label("Plan", systemImage: "calendar") }.tag(1)
            NavigationStack { ProgressTab() }
                .tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }.tag(2)
            NavigationStack { BodyTab() }
                .tabItem { Label("Body", systemImage: "figure.stand") }.tag(3)
            NavigationStack { SettingsTab() }
                .tabItem { Label("You", systemImage: "person.crop.circle") }.tag(4)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if timer.isRunning { RestBar().padding(.bottom, 52) }
        }
        .overlay {
            if let c = store.celebration { CelebrationView(c: c) { store.celebration = nil } }
        }
    }
}

/// The rest countdown that sits above the tab bar while you rest.
struct RestBar: View {
    @EnvironmentObject var timer: RestTimer

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.12), lineWidth: 5)
                Circle().trim(from: 0, to: timer.progress).stroke(Theme.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90))
            }
            .frame(width: 38, height: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(timeString(timer.remaining)).font(.title2.monospacedDigit().weight(.heavy))
                Text(timer.nextUp.isEmpty ? "Rest" : "Next: \(timer.nextUp)").font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
            }
            Spacer()
            Button("−15") { timer.add(-15) }.buttonStyle(.bordered)
            Button("+15") { timer.add(15) }.buttonStyle(.bordered)
            Button { timer.stop() } label: { Image(systemName: "xmark") }.buttonStyle(.bordered).accessibilityLabel("Skip rest")
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 10)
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
            Color.black.opacity(0.7).ignoresSafeArea().onTapGesture(perform: close)
            VStack(spacing: 12) {
                Image(systemName: "trophy.fill").font(.system(size: 64)).foregroundStyle(.yellow)
                    .scaleEffect(pop ? 1 : 0.3).rotationEffect(.degrees(pop ? 0 : -30))
                Text(c.headline.uppercased()).font(.caption.weight(.heavy)).tracking(2).foregroundStyle(Theme.accent)
                Text(c.exercise).font(.title.weight(.heavy)).multilineTextAlignment(.center)
                Text(c.detail).font(.headline).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                Button("Nice!", action: close).buttonStyle(BigButtonStyle()).padding(.top, 8)
            }
            .padding(28)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(32)
            .scaleEffect(pop ? 1 : 0.8).opacity(pop ? 1 : 0)
        }
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(duration: 0.5, bounce: 0.5)) { pop = true }
        }
    }
}
