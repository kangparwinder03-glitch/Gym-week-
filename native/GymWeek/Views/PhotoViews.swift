import SwiftUI
import PhotosUI
import UIKit

// MARK: - Body › progress photos and side-by-side compare (the website's photos + compare)

struct ProgressPhoto: Codable, Hashable, Identifiable {
    var id: String
    var d: String          // yyyy-MM-dd
    var pose: String       // front, side, back
    var note: String? = nil
}

enum PhotoStore {
    static var dir: URL {
        let u = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    static func url(_ id: String) -> URL { dir.appendingPathComponent(id + ".jpg") }
    static func save(_ img: UIImage, id: String) {
        let maxSide: CGFloat = 1600
        let sc = min(1, maxSide / max(img.size.width, img.size.height))
        let size = CGSize(width: img.size.width * sc, height: img.size.height * sc)
        let r = UIGraphicsImageRenderer(size: size).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        try? r.jpegData(compressionQuality: 0.82)?.write(to: url(id), options: [.atomic, .completeFileProtection])
    }
    static func image(_ id: String) -> UIImage? { UIImage(contentsOfFile: url(id).path) }
    static func delete(_ id: String) { try? FileManager.default.removeItem(at: url(id)) }
}

struct PhotosSection: View {
    @EnvironmentObject var store: Store
    @State private var pick: PhotosPickerItem?
    @State private var pose = "front"
    @State private var camera = false
    @State private var compare = false
    @State private var viewing: ProgressPhoto?

    var body: some View {
        let s = Theme.skin
        let photos = (store.data.photos ?? []).sorted { $0.d > $1.d }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Progress photos").font(.gwDisplay(24)).gwDayCase().modifier(Lean())
                Spacer()
                if photos.count >= 2 { Button("Compare") { compare = true }.buttonStyle(PillButtonStyle()) }
            }
            Picker("Pose", selection: $pose) { Text("Front").tag("front"); Text("Side").tag("side"); Text("Back").tag("back") }.pickerStyle(.segmented)
            HStack(spacing: 10) {
                PhotosPicker(selection: $pick, matching: .images) { Label("Add photo", systemImage: "photo.on.rectangle").frame(maxWidth: .infinity) }
                    .buttonStyle(BigButtonStyle(filled: false))
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button { camera = true } label: { Label("Take photo", systemImage: "camera").frame(maxWidth: .infinity) }.buttonStyle(BigButtonStyle(filled: false))
                }
            }
            if photos.isEmpty {
                Text("Same spot, same light, every 2–4 weeks. Photos stay on your phone.").font(.gw(13.5)).foregroundStyle(s.muted)
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(photos) { p in
                        Button { viewing = p } label: { thumb(p) }.buttonStyle(.plain)
                    }
                }
            }
        }
        .card()
        .onChange(of: pick) { _, item in
            guard let item else { return }
            Task {
                if let d = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: d) { add(img) }
                pick = nil
            }
        }
        .sheet(isPresented: $camera) { CameraPicker { add($0) }.ignoresSafeArea() }
        .fullScreenCover(isPresented: $compare) { CompareView() }
        .sheet(item: $viewing) { p in PhotoDetail(photo: p) }
    }

    private func thumb(_ p: ProgressPhoto) -> some View {
        ZStack(alignment: .topLeading) {
            Color.black
            if let img = PhotoStore.image(p.id) { Image(uiImage: img).resizable().scaledToFill() }
            Text(p.pose.uppercased()).font(.gwLabel(9)).foregroundStyle(.white).padding(.horizontal, 6).padding(.vertical, 2).background(Capsule().fill(.black.opacity(0.7))).padding(5)
        }
        .aspectRatio(3 / 4, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(alignment: .bottomLeading) {
            Text(Food.date(p.d)?.formatted(.dateTime.day().month(.abbreviated)) ?? p.d).font(.gw(11, .semibold)).foregroundStyle(.white).padding(5).shadow(radius: 2)
        }
    }

    private func add(_ img: UIImage) {
        let id = UUID().uuidString
        PhotoStore.save(img, id: id)
        var all = store.data.photos ?? []
        all.append(ProgressPhoto(id: id, d: Food.iso(Date()), pose: pose))
        store.data.photos = all
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

struct PhotoDetail: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let photo: ProgressPhoto

    var body: some View {
        NavigationStack {
            VStack {
                if let img = PhotoStore.image(photo.id) { Image(uiImage: img).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 12)) }
                Spacer()
            }
            .padding()
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("\(photo.pose.capitalized) · \(Food.date(photo.d)?.formatted(.dateTime.day().month().year()) ?? photo.d)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .destructiveAction) {
                    Button("Delete", role: .destructive) {
                        store.undoable("Photo deleted") { store.data.photos?.removeAll { $0.id == photo.id } }
                        dismiss()
                    }
                }
            }
        }
    }
}

/// Side by side, or one slider over the other, with how your measurements changed between the two dates.
struct CompareView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var a: String = ""
    @State private var b: String = ""
    @State private var slider = false
    @State private var x: CGFloat = 0.5

    var body: some View {
        let photos = (store.data.photos ?? []).sorted { $0.d < $1.d }
        let pa = photos.first { $0.id == a } ?? photos.first
        let pb = photos.first { $0.id == b } ?? photos.last
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Compare").font(.custom("Anton-Regular", size: 30))
                    Spacer()
                    Button { dismiss() } label: { Image(systemName: "xmark").frame(width: 34, height: 34).overlay(Circle().stroke(.white.opacity(0.25))) }
                }
                Picker("", selection: $slider) { Text("SIDE BY SIDE").tag(false); Text("SLIDER").tag(true) }.pickerStyle(.segmented)
                HStack(spacing: 8) {
                    picker("Before", photos, sel: $a, current: pa?.id)
                    picker("After", photos, sel: $b, current: pb?.id)
                }
                if let pa, let pb {
                    if slider {
                        GeometryReader { g in
                            ZStack(alignment: .topLeading) {
                                img(pb).frame(width: g.size.width, height: g.size.height)
                                img(pa).frame(width: g.size.width, height: g.size.height).mask(alignment: .leading) { Rectangle().frame(width: g.size.width * x) }
                                Rectangle().fill(.white).frame(width: 3).offset(x: g.size.width * x - 1.5)
                                Circle().fill(.white).frame(width: 38, height: 38).overlay(Text("⇆").foregroundStyle(.black)).offset(x: g.size.width * x - 19, y: g.size.height / 2 - 19)
                                cap(pa).padding(8)
                                cap(pb).padding(8).frame(maxWidth: .infinity, alignment: .trailing)
                            }
                            .contentShape(Rectangle())
                            .gesture(DragGesture(minimumDistance: 0).onChanged { v in x = min(1, max(0, v.location.x / g.size.width)) })
                        }
                        .aspectRatio(3 / 4, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        HStack(spacing: 6) {
                            img(pa).aspectRatio(3 / 4, contentMode: .fit).overlay(alignment: .topLeading) { cap(pa).padding(8) }.clipShape(RoundedRectangle(cornerRadius: 12))
                            img(pb).aspectRatio(3 / 4, contentMode: .fit).overlay(alignment: .topLeading) { cap(pb).padding(8) }.clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    table(pa.d, pb.d)
                }
            }
            .padding(14)
        }
        .foregroundStyle(.white)
        .background(Color(hex: 0x08080a).ignoresSafeArea())
    }

    private func img(_ p: ProgressPhoto) -> some View {
        ZStack { Color.black; if let i = PhotoStore.image(p.id) { Image(uiImage: i).resizable().scaledToFill() } }.clipped()
    }
    private func cap(_ p: ProgressPhoto) -> some View {
        Text((Food.date(p.d)?.formatted(.dateTime.day().month(.abbreviated).year()) ?? p.d).uppercased()).font(.gwLabel(11)).tracking(0.8)
            .padding(.horizontal, 9).padding(.vertical, 4).background(Capsule().fill(.black.opacity(0.7)))
    }
    private func picker(_ l: String, _ photos: [ProgressPhoto], sel: Binding<String>, current: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(l.uppercased()).font(.gwLabel(10)).foregroundStyle(.white.opacity(0.5))
            Menu {
                ForEach(photos) { p in Button("\(Food.date(p.d)?.formatted(.dateTime.day().month(.abbreviated).year()) ?? p.d) · \(p.pose)") { sel.wrappedValue = p.id } }
            } label: {
                let p = photos.first { $0.id == current }
                HStack { Text(p.map { "\(Food.date($0.d)?.formatted(.dateTime.day().month(.abbreviated)) ?? $0.d) · \($0.pose)" } ?? "–").font(.gw(14)); Spacer(); Image(systemName: "chevron.down") }
                    .padding(.horizontal, 10).frame(height: 40).background(RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.06)))
            }
        }
    }

    /// The measurements nearest each photo's date, and the change.
    @ViewBuilder private func table(_ da: String, _ db: String) -> some View {
        let M = store.data.meas ?? []
        let near = { (d: String) -> MeasEntry? in M.filter { $0.d <= d }.last ?? M.first }
        let wNear = { (d: String) -> Double? in store.data.weights.filter { Food.iso($0.date) <= d }.last?.kg ?? store.data.weights.first?.kg }
        let ma = near(da), mb = near(db)
        let rows: [(String, String, Double?, Double?, Int)] = [("Weight", "bw", wNear(da), wNear(db), 0)] + Meas.sites.map { ($0.1, $0.0, ma?.v[$0.0], mb?.v[$0.0], $0.2) }
        VStack(spacing: 0) {
            HStack { Text("").frame(maxWidth: .infinity, alignment: .leading); Text("BEFORE").frame(width: 70, alignment: .trailing); Text("AFTER").frame(width: 70, alignment: .trailing); Text("CHANGE").frame(width: 76, alignment: .trailing) }
                .font(.gwLabel(10)).foregroundStyle(.white.opacity(0.5)).padding(.vertical, 6)
            ForEach(rows.filter { $0.2 != nil || $0.3 != nil }, id: \.1) { r in
                let isW = r.1 == "bw"
                let show = { (v: Double?) -> String in v.map { isW ? store.show($0) : Units.format(Meas.show(r.1, $0, unit: store.unit)) } ?? "–" }
                let d = (r.3 ?? 0) - (r.2 ?? 0)
                let cls: Color = (r.2 == nil || r.3 == nil || abs(d) < 0.05 || r.4 == 0) ? .white.opacity(0.5) : ((d > 0) == (r.4 > 0) ? Color(hex: 0x3ecf6e) : Color(hex: 0xff8a3d))
                HStack {
                    Text(r.0).frame(maxWidth: .infinity, alignment: .leading)
                    Text(show(r.2)).frame(width: 70, alignment: .trailing)
                    Text(show(r.3)).frame(width: 70, alignment: .trailing)
                    Text(r.2 != nil && r.3 != nil ? (d > 0 ? "+" : "") + (isW ? store.show(d) : Units.format(Meas.show(r.1, d, unit: store.unit))) : "–").foregroundStyle(cls).frame(width: 76, alignment: .trailing)
                }
                .font(.gw(13.5)).padding(.vertical, 7)
                .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.06)).frame(height: 1) }
            }
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    var done: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController(); p.sourceType = .camera; p.delegate = context.coordinator; return p
    }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ p: CameraPicker) { parent = p }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage { parent.done(img) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
