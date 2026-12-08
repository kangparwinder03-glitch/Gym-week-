import SwiftUI
import Charts

struct StatTile: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.gwTitle(30)).minimumScaleFactor(0.5).lineLimit(1)
            GWLabel(label).lineLimit(2).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 12)
    }
}

struct SessionDetail: View {
    @EnvironmentObject var store: Store
    let session: Session

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GWTitle(text: session.title)
                HStack(spacing: 10) {
                    StatTile(value: "\(session.setCount)", label: "sets")
                    StatTile(value: Units.formatBig(Units.display(session.volumeKg, unit: store.unit)), label: "\(store.unit) lifted")
                    if let e = session.end { StatTile(value: "\(Int(e.timeIntervalSince(session.start) / 60))", label: "minutes") }
                }
                ForEach(session.exercises) { e in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(e.name).font(.gwTitle(20)).gwTitleCase()
                        ForEach(Array(e.sets.enumerated()), id: \.element.id) { i, s in
                            HStack {
                                Text("Set \(i + 1)").foregroundStyle(Theme.muted)
                                Spacer()
                                Text("\(store.show(s.kg)) \(store.unit) × \(s.reps)").font(.gw(16, .semibold)).monospacedDigit()
                            }
                        }
                    }
                    .card(tint: Theme.groupColor(ExerciseLibrary.shared.info(e.name).group))
                }
            }
            .padding(16)
        }
        .gwScreen()
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }
}
