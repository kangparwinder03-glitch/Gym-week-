import Foundation

// MARK: - Body › Food and Measurements, ported from the website. Works offline.

struct FoodItem: Codable, Hashable, Identifiable {
    var id = UUID()
    var n: String
    var g: Double
    var k: Double, p: Double, c: Double, f: Double, fi: Double, s: Double
}

struct Meal: Codable, Hashable, Identifiable {
    var id = UUID()
    var type: String          // Breakfast, Lunch, Dinner, Snack
    var txt: String
    var items: [FoodItem]
    var at = Date()
}

struct FoodCfg: Codable, Hashable {
    var h: Double = 175
    var age: Int = 30
    var act: Double = 1.55
    var goal = "cut"
}

struct MeasEntry: Codable, Hashable, Identifiable {
    var id = UUID()
    var d: String             // yyyy-MM-dd
    var v: [String: Double]   // cm, body fat in %
}

enum Food {
    struct Entry { let n: String; let al: [String]; let k, p, c, f, fi, s, pg: Double; let pw: String }

    static let db: [Entry] = {
        guard let u = Bundle.main.url(forResource: "food", withExtension: "txt"), let t = try? String(contentsOf: u, encoding: .utf8) else { return [] }
        return t.split(separator: "\n").compactMap { line in
            let a = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard a.count >= 10 else { return nil }
            let al = ([a[0]] + a[1].split(separator: ",").map(String.init)).map { $0.trimmingCharacters(in: .whitespaces).lowercased() }.filter { !$0.isEmpty }
            let d = { (i: Int) in Double(a[i]) ?? 0 }
            return Entry(n: a[0], al: al, k: d(2), p: d(3), c: d(4), f: d(5), fi: d(6), s: d(7), pg: d(8), pw: a[9])
        }
    }()
    private static let alias: [(String, Entry)] = db.flatMap { d in d.al.map { ($0, d) } }.sorted { $0.0.count > $1.0.count }
    private static let numW: [String: Double] = ["a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "half": 0.5, "couple": 2, "few": 3]
    private static let junk: Set<String> = ["and", "with", "a", "an", "of", "the", "some", "on", "in", "x", "g", "ml", "kg", "grams", "gram", "slice", "slices", "bowl", "cup", "cups", "glass", "glasses", "tbsp", "tsp", "scoop", "scoops", "portion", "plate", "piece", "pieces", "handful", "can", "cans", "pint", "pints", "half", "one", "two", "three", "four", "five", "large", "small", "big", "little", "medium", "had", "ate", "for", "breakfast", "lunch", "dinner", "tea", "snack", "plus", "then", "also", "i", "my", "bit", "cooked", "grilled", "fried", "boiled", "raw", "fresh", "homemade", "toasted", "fat", "free", "low", "light", "couple", "few"]

    private static func match(_ pattern: String, _ s: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern), let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        return (0..<m.numberOfRanges).map { i in Range(m.range(at: i), in: s).map { String(s[$0]) } ?? "" }
    }

    private static func qtyBefore(_ seg: String) -> (g: Double?, n: Double?) {
        let s = seg.trimmingCharacters(in: .whitespaces)
        if let m = match(#"(\d+(?:\.\d+)?)\s*(kg|g|grams?|gram|ml)\s*(?:of\s*)?$"#, s) { return ((Double(m[1]) ?? 0) * (m[2] == "kg" ? 1000 : 1), nil) }
        if let m = match(#"(\d+(?:\.\d+)?)\s*(tbsp|tablespoons?)\s*(?:of\s*)?$"#, s) { return ((Double(m[1]) ?? 0) * 15, nil) }
        if let m = match(#"(\d+(?:\.\d+)?)\s*(tsp|teaspoons?)\s*(?:of\s*)?$"#, s) { return ((Double(m[1]) ?? 0) * 5, nil) }
        if let m = match(#"(\d+(?:\.\d+)?|1/2)\s*(?:x\s*)?(?:[a-z]+\s*(?:of\s*)?)?$"#, s) { return (nil, m[1] == "1/2" ? 0.5 : Double(m[1])) }
        if let m = match(#"\b(a|an|one|two|three|four|five|six|seven|eight|nine|ten|half|couple|few)\b(?:\s+(?:of|a|[a-z]+))*?\s*$"#, s) { return (nil, numW[m[1]]) }
        return (nil, nil)
    }
    private static func qtyAfter(_ seg: String) -> Double? {
        guard let m = match(#"^\s*(?:x\s*)?(\d+(?:\.\d+)?)\s*(kg|g|grams?|ml)\b"#, seg) else { return nil }
        return (Double(m[1]) ?? 0) * (m[2] == "kg" ? 1000 : 1)
    }

    static func item(_ d: Entry, g: Double) -> FoodItem {
        let f = g / 100, r1 = { (x: Double) in (x * 10).rounded() / 10 }
        return FoodItem(n: d.n, g: g.rounded(), k: (d.k * f).rounded(), p: r1(d.p * f), c: r1(d.c * f), f: r1(d.f * f), fi: r1(d.fi * f), s: r1(d.s * f))
    }

    /// "2 eggs, toast and a banana" → items, plus any words it couldn't place.
    static func parse(_ txt: String) -> (items: [FoodItem], unknown: [String]) {
        var t = " " + txt.lowercased().replacingOccurrences(of: "&", with: " and ") + " "
        t = t.replacingOccurrences(of: #"[()!?]"#, with: " ", options: .regularExpression).replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        t = t.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).replacingOccurrences(of: "[^\\x00-\\x7F]", with: " ", options: .regularExpression)
        let chars = Array(t)   // ASCII only now, so characters line up with NSString offsets
        var taken = [Bool](repeating: false, count: chars.count)
        var hits: [(s: Int, e: Int, d: Entry)] = []
        let ns = t as NSString
        for (a, d) in alias {
            let esc = NSRegularExpression.escapedPattern(for: a)
            guard let re = try? NSRegularExpression(pattern: "(^|[^a-z])(" + esc + ")(?:s|es)?(?=[^a-z]|$)") else { continue }
            for m in re.matches(in: t, range: NSRange(location: 0, length: ns.length)) {
                let s = m.range.location + m.range(at: 1).length, e = m.range.location + m.range.length
                guard s < e, e <= taken.count, !(s..<e).contains(where: { taken[$0] }) else { continue }
                for i in s..<e { taken[i] = true }
                hits.append((s, e, d))
            }
        }
        hits.sort { $0.s < $1.s }
        let split = #",|;|\+|\band\b|\bwith\b|\bplus\b"#
        func sub(_ a: Int, _ b: Int) -> String { a < b ? String(chars[a..<b]) : "" }
        var items: [FoodItem] = []
        for (i, h) in hits.enumerated() {
            let from = i > 0 ? hits[i - 1].e : 0
            let beforeAll = sub(from, h.s)
            let parts = beforeAll.components(separatedBy: try! NSRegularExpression(pattern: split), in: beforeAll)
            let before = parts.last ?? ""
            let to = i < hits.count - 1 ? hits[i + 1].s : chars.count
            let after = sub(h.e, to)
            var g = qtyAfter(after)
            var n: Double? = nil
            if g == nil { let q = qtyBefore(before); g = q.g; n = q.n }
            items.append(item(h.d, g: g ?? (n ?? 1) * h.d.pg))
        }
        var rest = ""
        for i in 0..<chars.count { rest.append(taken[i] ? " " : chars[i]) }
        let unknown = rest.components(separatedBy: try! NSRegularExpression(pattern: split), in: rest).map { seg in
            seg.replacingOccurrences(of: #"\d+(\.\d+)?"#, with: " ", options: .regularExpression)
                .split(separator: " ").map(String.init).filter { $0.count > 2 && !junk.contains($0) }.joined(separator: " ")
        }.filter { !$0.isEmpty }
        return (items, unknown)
    }

    struct Totals { var k = 0.0, p = 0.0, c = 0.0, f = 0.0, fi = 0.0, s = 0.0 }
    static func sum(_ items: [FoodItem]) -> Totals {
        items.reduce(into: Totals()) { a, x in a.k += x.k; a.p += x.p; a.c += x.c; a.f += x.f; a.fi += x.fi; a.s += x.s }
    }

    /// A–E: protein per calorie, fibre, sugar and size.
    static func grade(_ items: [FoodItem]) -> (g: String, why: String) {
        let T = sum(items)
        if T.k < 15 { return ("A", T.k > 0 ? "Barely any calories" : "Nothing to count") }
        let pp = T.p * 4 / T.k, fib = T.fi / T.k * 100, sp = T.s * 4 / T.k, fp = T.f * 9 / T.k
        var sc = 55 + 90 * (pp - 0.18) + 7 * (fib - 1) - 70 * max(0, sp - 0.12) - 25 * max(0, fp - 0.45) - (T.k > 1100 ? 15 : T.k > 850 ? 7 : 0)
        sc = max(5, min(98, sc.rounded()))
        let g = sc >= 80 ? "A" : sc >= 65 ? "B" : sc >= 50 ? "C" : sc >= 35 ? "D" : "E"
        let why: String
        if pp >= 0.3 { why = "\(Int(T.p.rounded())) g protein for \(Int(T.k.rounded())) kcal. Great for keeping muscle" }
        else if sp > 0.3 { why = "Lots of sugar and not much protein. Won't keep you full" }
        else if T.k > 1000 { why = "A big meal. Fine now and then, watch the rest of your day" }
        else if fp > 0.55 { why = "Mostly fat. Easy to overeat, light on protein" }
        else if pp < 0.12 { why = "Low protein. Add chicken, eggs, Greek yoghurt or a shake" }
        else if fib >= 2 { why = "Good fibre and balanced. Keeps you full" }
        else { why = "Balanced, nothing to worry about" }
        return (g, why)
    }
    static let gradeColor: [String: UInt32] = ["A": 0x2fbf71, "B": 0x8bc34a, "C": 0xf2b705, "D": 0xff8a3d, "E": 0xe5484d]

    static let acts: [(Double, String)] = [(1.2, "Desk job, little walking"), (1.375, "Light: some walking, training 2–3×"), (1.55, "Moderate: training 4–5× a week"), (1.725, "Very active: training 6× or a physical job")]
    static let goals: [(String, String, Double)] = [("cut", "Lose fat (about 0.5–0.8 kg a week)", -500), ("cut2", "Lose fat faster (about 1 kg a week)", -750), ("maint", "Stay the same, build muscle slowly", 0), ("gain", "Build muscle (lean bulk)", 250)]

    struct Targets { let kcal, p, c, f, fi, tdee, bmr: Int; let goal: String }
    static func targets(_ data: AppData) -> Targets? {
        guard let c = data.foodCfg else { return nil }
        let w = data.weights.sorted { $0.date < $1.date }.last?.kg ?? 80
        let male = data.profile.sex != "f"
        let bmr = 10 * w + 6.25 * c.h - 5 * Double(c.age) + (male ? 5 : -161)
        let tdee = (bmr * c.act).rounded()
        let gl = goals.first { $0.0 == c.goal } ?? goals[0]
        let kcal = max(male ? 1500 : 1200, ((tdee + gl.2) / 10).rounded() * 10)
        let gw = data.profile.targetWeightKg ?? 0
        let base = gw > 0 && gw < w ? gw : w * 0.9
        let p = (min(2.2 * w, 2 * base) / 5).rounded() * 5
        let f = (kcal * 0.27 / 9).rounded()
        let cb = max(60, ((kcal - p * 4 - f * 9) / 4).rounded())
        return Targets(kcal: Int(kcal), p: Int(p), c: Int(cb), f: Int(f), fi: male ? 30 : 25, tdee: Int(tdee), bmr: Int(bmr.rounded()), goal: gl.1)
    }

    static func iso(_ d: Date) -> String {
        let c = Calendar.gym.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 2000, c.month ?? 1, c.day ?? 1)
    }
    static func date(_ s: String) -> Date? {
        let p = s.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return nil }
        return Calendar.gym.date(from: DateComponents(year: p[0], month: p[1], day: p[2]))
    }
    static func autoMeal() -> String {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 11 ? "Breakfast" : h < 15 ? "Lunch" : h < 17 ? "Snack" : "Dinner"
    }
}

enum Meas {
    // key, name, goal direction (1 bigger, -1 smaller, 0 neutral)
    static let sites: [(String, String, Int)] = [("chest", "Chest", 1), ("shoulders", "Shoulders", 1), ("arms", "Arms", 1), ("forearms", "Forearms", 1), ("waist", "Waist", -1), ("hips", "Hips", 0),
                                                 ("thighs", "Thighs", 1), ("calves", "Calves", 1), ("neck", "Neck", 0), ("wrist", "Wrist", 0), ("bodyfat", "Body fat", -1)]
    static func name(_ k: String) -> String { sites.first { $0.0 == k }?.1 ?? k }
    static func dir(_ k: String) -> Int { sites.first { $0.0 == k }?.2 ?? 0 }
    static func series(_ data: AppData, _ k: String) -> [(d: String, v: Double)] {
        (data.meas ?? []).compactMap { m in m.v[k].map { (m.d, $0) } }.sorted { $0.d < $1.d }
    }
    static func show(_ k: String, _ cm: Double, unit: String) -> Double { k == "bodyfat" ? cm : (unit == "lb" ? cm / 2.54 : cm) }
    static func toStore(_ k: String, _ v: Double, unit: String) -> Double { k == "bodyfat" ? v : (unit == "lb" ? v * 2.54 : v) }
    static func unitOf(_ k: String, unit: String) -> String { k == "bodyfat" ? "%" : (unit == "lb" ? "in" : "cm") }
}

extension String {
    func components(separatedBy re: NSRegularExpression, in s: String) -> [String] {
        let ns = s as NSString
        var out: [String] = [], last = 0
        for m in re.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
            out.append(ns.substring(with: NSRange(location: last, length: m.range.location - last)))
            last = m.range.location + m.range.length
        }
        out.append(ns.substring(from: last))
        return out
    }
}
