import SwiftUI

// MARK: - The website's body map. Artwork: react-native-body-highlighter © 2022 ELABBASSI Hicham, MIT licence.

enum BodyArt {
    struct Region { let slug: String; let paths: [Path] }
    struct Side { let regions: [Region]; let outline: Path; let box: CGRect }

    private struct Raw: Decodable {
        struct Part: Decodable { let s: String; let d: [String] }
        struct Set: Decodable { let front: [Part]; let back: [Part]; let outline: [String] }
        let m: Set, f: Set
    }

    private static let raw: Raw? = {
        guard let u = Bundle.main.url(forResource: "body", withExtension: "json"), let d = try? Data(contentsOf: u) else { return nil }
        return try? JSONDecoder().decode(Raw.self, from: d)
    }()
    private static var cache: [String: Side] = [:]

    static let boxes: [String: CGRect] = [
        "m-front": CGRect(x: 0, y: 0, width: 724, height: 1448), "m-back": CGRect(x: 724, y: 0, width: 724, height: 1448),
        "f-front": CGRect(x: -50, y: -40, width: 734, height: 1538), "f-back": CGRect(x: 756, y: 0, width: 774, height: 1448)
    ]

    static func side(female: Bool, back: Bool) -> Side? {
        let key = (female ? "f" : "m") + (back ? "-back" : "-front")
        if let c = cache[key] { return c }
        guard let r = raw else { return nil }
        let set = female ? r.f : r.m
        let parts = back ? set.back : set.front
        let s = Side(regions: parts.map { Region(slug: $0.s, paths: $0.d.map(SVGPath.parse)) },
                     outline: SVGPath.parse(set.outline[back ? 1 : 0]), box: boxes[key]!)
        cache[key] = s
        return s
    }

    /// Which tracked muscles each drawn region stands for (same as the website's REG).
    static func muscles(_ slug: String, back: Bool) -> [String] {
        switch slug {
        case "chest": return ["chest", "upperChest"]
        case "abs": return ["abs"]
        case "obliques": return ["obliques"]
        case "biceps": return ["biceps"]
        case "triceps": return ["triceps"]
        case "deltoids": return back ? ["rearDelt", "sideDelt"] : ["frontDelt", "sideDelt"]
        case "trapezius": return ["traps"]
        case "upper-back": return ["lats", "rhomboids", "rotator"]
        case "lower-back": return ["lowerBack"]
        case "forearm": return ["forearms"]
        case "quadriceps": return ["quads"]
        case "adductors": return ["adductors"]
        case "hamstring": return ["hams"]
        case "gluteal": return ["glutes"]
        case "calves": return ["calves"]
        default: return []
        }
    }
    static let regionName: [String: String] = ["chest": "Chest", "abs": "Abs", "obliques": "Obliques", "biceps": "Biceps", "triceps": "Triceps", "deltoids": "Shoulders",
        "trapezius": "Traps", "upper-back": "Upper back", "lower-back": "Lower back", "forearm": "Forearms", "quadriceps": "Quads", "adductors": "Inner thighs",
        "hamstring": "Hamstrings", "gluteal": "Glutes", "calves": "Calves", "tibialis": "Shins", "neck": "Neck", "knees": "Knees", "ankles": "Ankles",
        "hands": "Hands", "feet": "Feet", "head": "Head", "hair": "Hair"]

    /// Website order of the 20 tracked muscles.
    static let order = ["upperChest", "chest", "frontDelt", "sideDelt", "rearDelt", "traps", "rhomboids", "rotator", "lats", "lowerBack",
                        "biceps", "triceps", "forearms", "abs", "obliques", "glutes", "quads", "adductors", "hams", "calves"]

    /// Darker red for a few sets, glowing orange-red for lots.
    static func heat(_ k: Double) -> Color { ramp(k, [(0, [92, 22, 28]), (0.35, [150, 32, 38]), (0.7, [226, 59, 59]), (1, [255, 128, 60])]) }
    /// Recovery: near-black when fatigued, bright green when ready.
    static func rec(_ p: Double) -> Color { ramp(p, [(0, [11, 11, 14]), (0.25, [27, 29, 36]), (0.55, [36, 67, 58]), (0.8, [47, 143, 85]), (1, [62, 207, 110])]) }
    private static func ramp(_ k: Double, _ st: [(Double, [Double])]) -> Color {
        for i in 1..<st.count where k <= st[i].0 {
            let (a, ca) = st[i - 1], (b, cb) = st[i], t = (k - a) / (b - a)
            return Color(red: (ca[0] + (cb[0] - ca[0]) * t) / 255, green: (ca[1] + (cb[1] - ca[1]) * t) / 255, blue: (ca[2] + (cb[2] - ca[2]) * t) / 255)
        }
        let l = st.last!.1
        return Color(red: l[0] / 255, green: l[1] / 255, blue: l[2] / 255)
    }
}

/// Front or back figure. `fill` gives each region's colour (nil = not a tracked muscle).
struct BodyFigure: View {
    let back: Bool
    let fill: (String) -> Color?
    var glow: (String) -> Bool = { _ in false }
    @Binding var picked: String?

    var body: some View {
        let female = Store.shared.data.profile.sex == "f"
        if let side = BodyArt.side(female: female, back: back) {
            GeometryReader { g in
                let sc = min(g.size.width / side.box.width, g.size.height / side.box.height)
                let dx = (g.size.width - side.box.width * sc) / 2 - side.box.minX * sc
                let dy = (g.size.height - side.box.height * sc) / 2 - side.box.minY * sc
                let tf = CGAffineTransform(a: sc, b: 0, c: 0, d: sc, tx: dx, ty: dy)
                Canvas { ctx, _ in
                    let ol = side.outline.applying(tf)
                    ctx.fill(ol, with: .color(Color(hex: 0x272c36)))
                    ctx.stroke(ol, with: .color(.white.opacity(0.22)), lineWidth: 3 * sc)
                    for r in side.regions {
                        let c: Color
                        if let f = fill(r.slug) { c = f }
                        else if r.slug == "hair" { c = Color(hex: 0x1f232b) }
                        else { c = Color(hex: 0x3b4252) }
                        for p in r.paths {
                            let tp = p.applying(tf)
                            if glow(r.slug) {
                                var gctx = ctx
                                gctx.addFilter(.shadow(color: c.opacity(0.9), radius: 6))
                                gctx.fill(tp, with: .color(c))
                            } else {
                                ctx.fill(tp, with: .color(c))
                            }
                            let b = tp.boundingRect
                            ctx.fill(tp, with: .radialGradient(Gradient(stops: [.init(color: .white.opacity(0.3), location: 0), .init(color: .white.opacity(0), location: 0.5),
                                                                                  .init(color: .black.opacity(0.14), location: 0.85), .init(color: .black.opacity(0.42), location: 1)]),
                                                               center: CGPoint(x: b.minX + b.width * 0.36, y: b.minY + b.height * 0.3), startRadius: 0, endRadius: max(b.width, b.height) * 0.85))
                            if picked == r.slug { ctx.stroke(tp, with: .color(.white), lineWidth: 2) }
                        }
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { pt in
                    let inv = tf.inverted()
                    let p = pt.applying(inv)
                    let hit = side.regions.last { r in !BodyArt.muscles(r.slug, back: back).isEmpty && r.paths.contains { $0.contains(p) } }
                    withAnimation(.easeOut(duration: 0.15)) { picked = hit?.slug == picked ? nil : hit?.slug }
                }
            }
            .aspectRatio(side.box.width / side.box.height, contentMode: .fit)
            .accessibilityLabel(back ? "Back of the body" : "Front of the body")
        }
    }
}

// MARK: - A small SVG path reader (M L H V C S Q T A Z, absolute and relative)

enum SVGPath {
    static func parse(_ d: String) -> Path {
        var p = Path()
        let b = Array(d.utf8)
        var i = 0
        var cmd: UInt8 = 0
        var cur = CGPoint.zero, start = CGPoint.zero, lastCtl: CGPoint? = nil, lastQ: CGPoint? = nil

        func skip() { while i < b.count, b[i] == 32 || b[i] == 44 || b[i] == 10 || b[i] == 13 || b[i] == 9 { i += 1 } }
        func isNumStart(_ c: UInt8) -> Bool { (c >= 48 && c <= 57) || c == 45 || c == 43 || c == 46 }
        func num() -> CGFloat? {
            skip()
            guard i < b.count, isNumStart(b[i]) else { return nil }
            let s = i
            if b[i] == 45 || b[i] == 43 { i += 1 }
            var dot = false
            while i < b.count {
                let c = b[i]
                if c >= 48 && c <= 57 { i += 1 }
                else if c == 46 && !dot { dot = true; i += 1 }
                else if (c == 101 || c == 69) && i + 1 < b.count {
                    i += 1; if b[i] == 45 || b[i] == 43 { i += 1 }
                    while i < b.count, b[i] >= 48 && b[i] <= 57 { i += 1 }
                    break
                } else { break }
            }
            return Double(String(decoding: b[s..<i], as: UTF8.self)).map { CGFloat($0) }
        }
        func flag() -> Bool? { skip(); guard i < b.count, b[i] == 48 || b[i] == 49 else { return nil }; let v = b[i] == 49; i += 1; return v }

        while true {
            skip()
            if i >= b.count { break }
            let c = b[i]
            if (c >= 65 && c <= 90) || (c >= 97 && c <= 122) { cmd = c; i += 1 }
            else if cmd == 0 { i += 1; continue }
            let rel = cmd >= 97
            let up = rel ? cmd - 32 : cmd
            let o = rel ? cur : .zero
            switch up {
            case 77: // M
                guard let x = num(), let y = num() else { i += 1; continue }
                cur = CGPoint(x: o.x + x, y: o.y + y); start = cur; p.move(to: cur)
                cmd = rel ? 108 : 76   // further pairs are line-tos
                lastCtl = nil; lastQ = nil
            case 76:
                guard let x = num(), let y = num() else { i += 1; continue }
                cur = CGPoint(x: o.x + x, y: o.y + y); p.addLine(to: cur); lastCtl = nil; lastQ = nil
            case 72:
                guard let x = num() else { i += 1; continue }
                cur = CGPoint(x: (rel ? cur.x : 0) + x, y: cur.y); p.addLine(to: cur); lastCtl = nil; lastQ = nil
            case 86:
                guard let y = num() else { i += 1; continue }
                cur = CGPoint(x: cur.x, y: (rel ? cur.y : 0) + y); p.addLine(to: cur); lastCtl = nil; lastQ = nil
            case 67:
                guard let x1 = num(), let y1 = num(), let x2 = num(), let y2 = num(), let x = num(), let y = num() else { i += 1; continue }
                let c2 = CGPoint(x: o.x + x2, y: o.y + y2)
                let e = CGPoint(x: o.x + x, y: o.y + y)
                p.addCurve(to: e, control1: CGPoint(x: o.x + x1, y: o.y + y1), control2: c2)
                cur = e; lastCtl = c2; lastQ = nil
            case 83:
                guard let x2 = num(), let y2 = num(), let x = num(), let y = num() else { i += 1; continue }
                let c1 = lastCtl.map { CGPoint(x: 2 * cur.x - $0.x, y: 2 * cur.y - $0.y) } ?? cur
                let c2 = CGPoint(x: o.x + x2, y: o.y + y2), e = CGPoint(x: o.x + x, y: o.y + y)
                p.addCurve(to: e, control1: c1, control2: c2); cur = e; lastCtl = c2; lastQ = nil
            case 81:
                guard let x1 = num(), let y1 = num(), let x = num(), let y = num() else { i += 1; continue }
                let q = CGPoint(x: o.x + x1, y: o.y + y1), e = CGPoint(x: o.x + x, y: o.y + y)
                p.addQuadCurve(to: e, control: q); cur = e; lastQ = q; lastCtl = nil
            case 84:
                guard let x = num(), let y = num() else { i += 1; continue }
                let q = lastQ.map { CGPoint(x: 2 * cur.x - $0.x, y: 2 * cur.y - $0.y) } ?? cur
                let e = CGPoint(x: o.x + x, y: o.y + y)
                p.addQuadCurve(to: e, control: q); cur = e; lastQ = q; lastCtl = nil
            case 65:
                guard let rx = num(), let ry = num(), let rot = num(), let la = flag(), let sw = flag(), let x = num(), let y = num() else { i += 1; continue }
                let e = CGPoint(x: o.x + x, y: o.y + y)
                arc(&p, from: cur, to: e, rx: rx, ry: ry, rot: rot, large: la, sweep: sw)
                cur = e; lastCtl = nil; lastQ = nil
            case 90:
                p.closeSubpath(); cur = start; lastCtl = nil; lastQ = nil
                cmd = 0
            default:
                i += 1
            }
        }
        return p
    }

    /// SVG elliptical arc → cubic curves.
    private static func arc(_ p: inout Path, from a: CGPoint, to b: CGPoint, rx: CGFloat, ry: CGFloat, rot: CGFloat, large: Bool, sweep: Bool) {
        var rx = abs(rx), ry = abs(ry)
        if rx == 0 || ry == 0 || a == b { p.addLine(to: b); return }
        let phi = rot * .pi / 180, cp = cos(phi), sp = sin(phi)
        let dx = (a.x - b.x) / 2, dy = (a.y - b.y) / 2
        let x1 = cp * dx + sp * dy, y1 = -sp * dx + cp * dy
        let lam = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lam > 1 { let s = sqrt(lam); rx *= s; ry *= s }
        let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        var co = den == 0 ? 0 : sqrt(max(0, num / den))
        if large == sweep { co = -co }
        let cx1 = co * rx * y1 / ry, cy1 = -co * ry * x1 / rx
        let cx = cp * cx1 - sp * cy1 + (a.x + b.x) / 2, cy = sp * cx1 + cp * cy1 + (a.y + b.y) / 2
        func ang(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let d = (ux * vx + uy * vy) / (sqrt(ux * ux + uy * uy) * sqrt(vx * vx + vy * vy))
            let s: CGFloat = ux * vy - uy * vx < 0 ? -1 : 1
            return s * acos(min(1, max(-1, d)))
        }
        let t1 = ang(1, 0, (x1 - cx1) / rx, (y1 - cy1) / ry)
        var dt = ang((x1 - cx1) / rx, (y1 - cy1) / ry, (-x1 - cx1) / rx, (-y1 - cy1) / ry)
        if !sweep && dt > 0 { dt -= 2 * .pi } else if sweep && dt < 0 { dt += 2 * .pi }
        let n = max(1, Int(ceil(abs(dt) / (.pi / 2))))
        let seg = dt / CGFloat(n)
        let k = 4 / 3 * tan(seg / 4)
        func pt(_ t: CGFloat) -> (CGPoint, CGPoint) {
            let ct = cos(t), st = sin(t)
            let pnt = CGPoint(x: cx + rx * ct * cp - ry * st * sp, y: cy + rx * ct * sp + ry * st * cp)
            let der = CGPoint(x: -rx * st * cp - ry * ct * sp, y: -rx * st * sp + ry * ct * cp)
            return (pnt, der)
        }
        var t = t1
        for _ in 0..<n {
            let (p0, d0) = pt(t), (p1, d1) = pt(t + seg)
            p.addCurve(to: p1, control1: CGPoint(x: p0.x + k * d0.x, y: p0.y + k * d0.y), control2: CGPoint(x: p1.x - k * d1.x, y: p1.y - k * d1.y))
            t += seg
        }
    }
}
