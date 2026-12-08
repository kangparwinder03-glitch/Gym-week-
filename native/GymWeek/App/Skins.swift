import SwiftUI
import UIKit

// MARK: - The website's looks, as native skins
//
// Every look from the website (Normal, Extra, Dark, Club, Golden, Fight, Zen,
// Blueprint, Arcade, Comic, Chalk and Gazette) with the same colours and fonts
// as its CSS, plus its background texture and card style.

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xff) / 255, green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255, opacity: alpha)
    }
}

enum Texture { case dots, flat, glow, stripes, scanlines, paper, grid, stars, halftone, chalk, newsprint }

struct FontSpec {
    var name: String
    var scale: CGFloat = 1
}

struct Skin: Identifiable {
    let id: String
    let name: String
    let emoji: String
    let blurb: String
    var isLight = false

    // Colours
    var bg: Color
    var card: Color
    var card2: Color
    var inset: Color
    var ink: Color
    var muted: Color
    var line: Color
    var accent: Color
    var accentDeep: Color
    var hot: Color
    var hotDeep: Color
    var onAccent: Color = .white
    var onHot: Color = .white
    var headerInk: Color? = nil

    // Fonts
    var title: FontSpec
    var display: FontSpec
    var button: FontSpec
    var label: FontSpec
    var number: FontSpec
    var bodyRegular: FontSpec
    var bodyMedium: FontSpec
    var bodySemibold: FontSpec
    var bodyBold: FontSpec
    var masthead: FontSpec? = nil
    var upperTitles = true
    var lean = false

    // Shapes and effects
    var radius: CGFloat = 26
    var buttonRadius: CGFloat = 16
    var borderWidth: CGFloat = 1
    var dashed = false
    var hardShadow: Color? = nil
    var shadowOpacity: Double = 0.7
    var glow: Double = 0          // neon glow strength on accents and titles
    var texture: Texture = .dots

    /// White on dark looks, black on light looks: used for faint lines and fills.
    var fg: Color { isLight ? .black : .white }
}

extension Skin {
    static let barlow = (r: FontSpec(name: "Barlow-Regular"), m: FontSpec(name: "Barlow-Medium"),
                         s: FontSpec(name: "Barlow-SemiBold"), b: FontSpec(name: "Barlow-Bold"))

    static func normal(female: Bool) -> Skin {
        Skin(id: "normal", name: "Normal", emoji: "🔥", blurb: "The classic Gym Week look",
             bg: Color(hex: 0x0a0a0c), card: Color(hex: 0x19191d), card2: Color(hex: 0x1c1c21), inset: Color(hex: 0x141416),
             ink: Color(hex: 0xf6f4ef), muted: Color(hex: 0x8d8d96), line: Color.white.opacity(0.08),
             accent: female ? Color(hex: 0xff6fae) : Color(hex: 0xff7a2e), accentDeep: female ? Color(hex: 0xc2185b) : Color(hex: 0xc94f0f),
             hot: female ? Color(hex: 0xff6fae) : Color(hex: 0xff5a52), hotDeep: female ? Color(hex: 0xc2185b) : Color(hex: 0xd9262c),
             headerInk: Color(hex: 0xffe8e6),
             title: female ? FontSpec(name: "PlayfairDisplay-BlackItalic", scale: 0.92) : FontSpec(name: "BarlowCondensed-BlackItalic"),
             display: female ? FontSpec(name: "PlayfairDisplay-BlackItalic", scale: 0.9) : FontSpec(name: "Anton-Regular"),
             button: FontSpec(name: "BarlowCondensed-ExtraBoldItalic"), label: FontSpec(name: "BarlowCondensed-Bold"),
             number: FontSpec(name: "BarlowCondensed-Bold"),
             bodyRegular: barlow.r, bodyMedium: barlow.m, bodySemibold: barlow.s, bodyBold: barlow.b,
             upperTitles: !female, lean: !female, glow: 0.55)
    }

    static func extra(female: Bool) -> Skin {
        var s = normal(female: female)
        s = Skin(id: "extra", name: "Extra", emoji: "⚡️", blurb: "Normal, turned up: neon glow everywhere",
                 bg: Color(hex: 0x06060a), card: Color(hex: 0x131318), card2: Color(hex: 0x17171d), inset: Color(hex: 0x0e0e12),
                 ink: .white, muted: Color(hex: 0x9a9aa6), line: s.accent.opacity(0.28),
                 accent: s.accent, accentDeep: s.accentDeep, hot: s.hot, hotDeep: s.hotDeep, headerInk: .white,
                 title: s.title, display: s.display, button: s.button, label: s.label, number: s.number,
                 bodyRegular: s.bodyRegular, bodyMedium: s.bodyMedium, bodySemibold: s.bodySemibold, bodyBold: s.bodyBold,
                 upperTitles: s.upperTitles, lean: s.lean, glow: 1.0, texture: .glow)
        return s
    }

    static let dark = Skin(id: "dark", name: "Dark", emoji: "🌑", blurb: "Quiet greyscale, no colour",
        bg: Color(hex: 0x121212), card: Color(hex: 0x1a1a1a), card2: Color(hex: 0x222222), inset: Color(hex: 0x161616),
        ink: Color(hex: 0xe6e6e6), muted: Color(hex: 0x8c8c8c), line: Color.white.opacity(0.09),
        accent: Color(hex: 0x9a9a9a), accentDeep: Color(hex: 0x5f5f5f), hot: Color(hex: 0x8f8f8f), hotDeep: Color(hex: 0x5f5f5f),
        onAccent: Color(hex: 0x111111), onHot: Color(hex: 0x111111),
        title: FontSpec(name: "BarlowCondensed-BlackItalic"), display: FontSpec(name: "BarlowCondensed-BlackItalic", scale: 1.05),
        button: FontSpec(name: "BarlowCondensed-ExtraBoldItalic"), label: FontSpec(name: "BarlowCondensed-Bold"), number: FontSpec(name: "BarlowCondensed-Bold"),
        bodyRegular: barlow.r, bodyMedium: barlow.m, bodySemibold: barlow.s, bodyBold: barlow.b,
        radius: 18, buttonRadius: 12, shadowOpacity: 0.5, texture: .flat)

    static let club = Skin(id: "club", name: "Club", emoji: "🥃", blurb: "Members' lounge: warm black and brass",
        bg: Color(hex: 0x141312), card: Color(hex: 0x1c1a18), card2: Color(hex: 0x24211e), inset: Color(hex: 0x181614),
        ink: Color(hex: 0xf1ebe1), muted: Color(hex: 0x9c9489), line: Color(hex: 0xe8dcc8, alpha: 0.12),
        accent: Color(hex: 0xc9a46a), accentDeep: Color(hex: 0xa7844b), hot: Color(hex: 0xd4b07a), hotDeep: Color(hex: 0xa7844b),
        onAccent: Color(hex: 0x141312), onHot: Color(hex: 0x141312),
        title: FontSpec(name: "PlayfairDisplay-Bold", scale: 0.95), display: FontSpec(name: "PlayfairDisplay-Bold"),
        button: FontSpec(name: "BarlowCondensed-Bold", scale: 1.0), label: FontSpec(name: "BarlowCondensed-SemiBold"), number: FontSpec(name: "PlayfairDisplay-Bold", scale: 0.9),
        bodyRegular: barlow.r, bodyMedium: barlow.m, bodySemibold: barlow.s, bodyBold: barlow.b,
        upperTitles: false, radius: 8, buttonRadius: 6, glow: 0.15, texture: .glow)

    static let golden = Skin(id: "golden", name: "Golden", emoji: "🏆", blurb: "Old-school iron gym in gold",
        bg: Color(hex: 0x0c0b09), card: Color(hex: 0x15120d), card2: Color(hex: 0x1d1912), inset: Color(hex: 0x110f0b),
        ink: Color(hex: 0xf4ead2), muted: Color(hex: 0xa99c80), line: Color(hex: 0xd9a827, alpha: 0.2),
        accent: Color(hex: 0xd9a827), accentDeep: Color(hex: 0xa87b14), hot: Color(hex: 0xe8bd3e), hotDeep: Color(hex: 0xa87b14),
        onAccent: Color(hex: 0x0c0b09), onHot: Color(hex: 0x0c0b09),
        title: FontSpec(name: "AlfaSlabOne-Regular", scale: 0.82), display: FontSpec(name: "AlfaSlabOne-Regular", scale: 0.85),
        button: FontSpec(name: "Oswald-SemiBold", scale: 0.95), label: FontSpec(name: "Oswald-SemiBold", scale: 0.95), number: FontSpec(name: "Oswald-SemiBold", scale: 0.92),
        bodyRegular: barlow.r, bodyMedium: barlow.m, bodySemibold: barlow.s, bodyBold: barlow.b,
        radius: 4, buttonRadius: 4, glow: 0.35, texture: .scanlines)

    static let fight = Skin(id: "fight", name: "Fight", emoji: "🥊", blurb: "Fight night: black and blood red",
        bg: Color(hex: 0x09090a), card: Color(hex: 0x141416), card2: Color(hex: 0x1b1b1e), inset: Color(hex: 0x101012),
        ink: .white, muted: Color(hex: 0x9a9aa2), line: Color.white.opacity(0.1),
        accent: Color(hex: 0xe01e26), accentDeep: Color(hex: 0x9c0f15), hot: Color(hex: 0xff2b33), hotDeep: Color(hex: 0x9c0f15),
        title: FontSpec(name: "Teko-SemiBold", scale: 1.3), display: FontSpec(name: "Teko-SemiBold", scale: 1.45),
        button: FontSpec(name: "Teko-SemiBold", scale: 1.35), label: FontSpec(name: "Teko-SemiBold", scale: 1.3), number: FontSpec(name: "Teko-SemiBold", scale: 1.3),
        bodyRegular: barlow.r, bodyMedium: barlow.m, bodySemibold: barlow.s, bodyBold: barlow.b,
        radius: 3, buttonRadius: 3, glow: 0.45, texture: .stripes)

    static let zen = Skin(id: "zen", name: "Zen", emoji: "🍃", blurb: "Calm rice paper and terracotta", isLight: true,
        bg: Color(hex: 0xf3eee3), card: Color(hex: 0xfbf8f1), card2: Color(hex: 0xf6f1e6), inset: Color(hex: 0xefe9dc),
        ink: Color(hex: 0x2d2924), muted: Color(hex: 0x7d7366), line: Color(hex: 0x46341e, alpha: 0.13),
        accent: Color(hex: 0xc4553e), accentDeep: Color(hex: 0xa64532), hot: Color(hex: 0xc4553e), hotDeep: Color(hex: 0xa64532),
        onAccent: Color(hex: 0xfffaf2), onHot: Color(hex: 0xfffaf2),
        title: FontSpec(name: "ShipporiMincho-Bold", scale: 0.88), display: FontSpec(name: "ShipporiMincho-Bold", scale: 0.92),
        button: FontSpec(name: "ZenKakuGothicNew-Medium", scale: 0.92), label: FontSpec(name: "ZenKakuGothicNew-Medium", scale: 0.92), number: FontSpec(name: "ShipporiMincho-Bold", scale: 0.9),
        bodyRegular: FontSpec(name: "ZenKakuGothicNew-Medium", scale: 0.95), bodyMedium: FontSpec(name: "ZenKakuGothicNew-Medium", scale: 0.95),
        bodySemibold: FontSpec(name: "ZenKakuGothicNew-Medium", scale: 0.95), bodyBold: FontSpec(name: "ShipporiMincho-Bold", scale: 0.92),
        upperTitles: false, radius: 20, buttonRadius: 22, shadowOpacity: 0.08, texture: .paper)

    static let blueprint = Skin(id: "bp", name: "Blueprint", emoji: "📐", blurb: "Drafting paper and yellow pencil",
        bg: Color(hex: 0x0f3d7a), card: Color(hex: 0x114281), card2: Color(hex: 0x164d92), inset: Color(hex: 0x0b3266),
        ink: Color(hex: 0xf2f8ff), muted: Color(hex: 0xa9c6ec), line: Color(hex: 0xdeecff, alpha: 0.42),
        accent: Color(hex: 0xffd84d), accentDeep: Color(hex: 0xffc61a), hot: Color(hex: 0xff7f6e), hotDeep: Color(hex: 0xe0584a),
        onAccent: Color(hex: 0x0c346a), onHot: .white,
        title: FontSpec(name: "IBMPlexSansCond-Bold"), display: FontSpec(name: "IBMPlexSansCond-Bold", scale: 1.0),
        button: FontSpec(name: "IBMPlexMono-Medium", scale: 0.85), label: FontSpec(name: "IBMPlexMono-Medium", scale: 0.85), number: FontSpec(name: "IBMPlexMono-Medium", scale: 0.85),
        bodyRegular: FontSpec(name: "IBMPlexSansCond-Regular"), bodyMedium: FontSpec(name: "IBMPlexSansCond-Regular"),
        bodySemibold: FontSpec(name: "IBMPlexSansCond-Bold"), bodyBold: FontSpec(name: "IBMPlexSansCond-Bold"),
        masthead: FontSpec(name: "ArchitectsDaughter-Regular", scale: 0.9),
        radius: 3, buttonRadius: 3, borderWidth: 1.2, shadowOpacity: 0.25, texture: .grid)

    static let arcade = Skin(id: "arcade", name: "Arcade", emoji: "👾", blurb: "8-bit neon: pixels, stars and coins",
        bg: Color(hex: 0x07040f), card: Color(hex: 0x110a22), card2: Color(hex: 0x1a1033), inset: Color(hex: 0x0c0718),
        ink: Color(hex: 0xf4f0ff), muted: Color(hex: 0xa597d6), line: Color(hex: 0x36e8ff, alpha: 0.55),
        accent: Color(hex: 0xffe600), accentDeep: Color(hex: 0xfff27a), hot: Color(hex: 0xff2bd6), hotDeep: Color(hex: 0xb5179a),
        onAccent: Color(hex: 0x07040f), onHot: .white, headerInk: Color(hex: 0xffe600),
        title: FontSpec(name: "PressStart2P-Regular", scale: 0.52), display: FontSpec(name: "PressStart2P-Regular", scale: 0.6),
        button: FontSpec(name: "PressStart2P-Regular", scale: 0.6), label: FontSpec(name: "PressStart2P-Regular", scale: 0.62), number: FontSpec(name: "VT323-Regular", scale: 1.35),
        bodyRegular: FontSpec(name: "VT323-Regular", scale: 1.3), bodyMedium: FontSpec(name: "VT323-Regular", scale: 1.3),
        bodySemibold: FontSpec(name: "VT323-Regular", scale: 1.3), bodyBold: FontSpec(name: "VT323-Regular", scale: 1.3),
        radius: 0, buttonRadius: 0, borderWidth: 2, hardShadow: Color(hex: 0xff2bd6), glow: 0.6, texture: .stars)

    static let comic = Skin(id: "comic", name: "Comic", emoji: "💥", blurb: "POW! Bold ink and halftone dots", isLight: true,
        bg: Color(hex: 0xfff4cf), card: .white, card2: Color(hex: 0xfffaf0), inset: Color(hex: 0xfff6d6),
        ink: Color(hex: 0x111111), muted: Color(hex: 0x47423a), line: Color(hex: 0x111111),
        accent: Color(hex: 0xe8262b), accentDeep: Color(hex: 0xb81419), hot: Color(hex: 0x1f6fd1), hotDeep: Color(hex: 0x16529c),
        title: FontSpec(name: "Bangers-Regular", scale: 1.1), display: FontSpec(name: "Bangers-Regular", scale: 1.2),
        button: FontSpec(name: "Bangers-Regular", scale: 1.15), label: FontSpec(name: "Bangers-Regular", scale: 1.05), number: FontSpec(name: "Bangers-Regular", scale: 1.1),
        bodyRegular: FontSpec(name: "ComicNeue-Regular", scale: 1.02), bodyMedium: FontSpec(name: "ComicNeue-Bold", scale: 1.02),
        bodySemibold: FontSpec(name: "ComicNeue-Bold", scale: 1.02), bodyBold: FontSpec(name: "ComicNeue-Bold", scale: 1.02),
        radius: 14, buttonRadius: 12, borderWidth: 3, hardShadow: Color(hex: 0x111111), shadowOpacity: 0, texture: .halftone)

    static let chalk = Skin(id: "chalk", name: "Chalk", emoji: "🖍️", blurb: "Chalkboard: hand-drawn on green slate",
        bg: Color(hex: 0x26332d), card: Color(hex: 0x2b3933), card2: Color(hex: 0x2e3c36), inset: Color(hex: 0x1f2a25),
        ink: Color(hex: 0xf4f1e6), muted: Color(hex: 0xb8c3ba), line: Color(hex: 0xf4f1e6, alpha: 0.62),
        accent: Color(hex: 0xf6e27a), accentDeep: Color(hex: 0xffd24a), hot: Color(hex: 0xff9b8e), hotDeep: Color(hex: 0xe67565),
        onAccent: Color(hex: 0x26332d), onHot: Color(hex: 0x26332d),
        title: FontSpec(name: "CabinSketch-Bold"), display: FontSpec(name: "CabinSketch-Bold", scale: 1.0),
        button: FontSpec(name: "CabinSketch-Bold", scale: 0.95), label: FontSpec(name: "CabinSketch-Bold", scale: 0.95), number: FontSpec(name: "CabinSketch-Bold"),
        bodyRegular: FontSpec(name: "Caveat-Bold", scale: 1.3), bodyMedium: FontSpec(name: "Caveat-Bold", scale: 1.3),
        bodySemibold: FontSpec(name: "Caveat-Bold", scale: 1.3), bodyBold: FontSpec(name: "Caveat-Bold", scale: 1.3),
        upperTitles: false, radius: 12, buttonRadius: 12, borderWidth: 1.6, dashed: true, shadowOpacity: 0.25, texture: .chalk)

    static let gazette = Skin(id: "news", name: "Gazette", emoji: "📰", blurb: "Read all about it: newsprint", isLight: true,
        bg: Color(hex: 0xf2eee3), card: Color(hex: 0xf7f4ec), card2: Color(hex: 0xf3efe5), inset: Color(hex: 0xebe6d8),
        ink: Color(hex: 0x151515), muted: Color(hex: 0x55524b), line: Color(hex: 0x141414, alpha: 0.85),
        accent: Color(hex: 0x151515), accentDeep: Color(hex: 0x333333), hot: Color(hex: 0xb3261e), hotDeep: Color(hex: 0x8a1c16),
        onAccent: Color(hex: 0xf7f4ec), onHot: Color(hex: 0xf7f4ec),
        title: FontSpec(name: "PlayfairDisplay-Bold", scale: 0.95), display: FontSpec(name: "PlayfairDisplay-Bold"),
        button: FontSpec(name: "OldStandardTT-Bold", scale: 0.95), label: FontSpec(name: "OldStandardTT-Bold", scale: 0.92), number: FontSpec(name: "PlayfairDisplay-Bold", scale: 0.95),
        bodyRegular: FontSpec(name: "OldStandardTT-Regular"), bodyMedium: FontSpec(name: "OldStandardTT-Regular"),
        bodySemibold: FontSpec(name: "OldStandardTT-Bold"), bodyBold: FontSpec(name: "OldStandardTT-Bold"),
        masthead: FontSpec(name: "UnifrakturMaguntia", scale: 1.0),
        upperTitles: false, radius: 0, buttonRadius: 0, borderWidth: 1, shadowOpacity: 0, texture: .newsprint)

    static let order = ["normal", "extra", "dark", "club", "golden", "fight", "zen", "bp", "arcade", "comic", "chalk", "news"]

    static func make(_ id: String, female: Bool) -> Skin {
        switch id {
        case "extra": return extra(female: female)
        case "dark": return dark
        case "club": return club
        case "golden": return golden
        case "fight": return fight
        case "zen": return zen
        case "bp": return blueprint
        case "arcade": return arcade
        case "comic": return comic
        case "chalk": return chalk
        case "news": return gazette
        default: return normal(female: female)
        }
    }
    static func all(female: Bool) -> [Skin] { order.map { make($0, female: female) } }
}

// MARK: - Backgrounds

/// A tiny deterministic random generator so textures look the same every time.
struct Seeded {
    var s: UInt64
    mutating func next() -> CGFloat {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((s >> 33) % 100_000) / 100_000
    }
}

struct SkinTexture: View {
    let skin: Skin
    var body: some View {
        ZStack {
            skin.bg
            switch skin.texture {
            case .dots:
                RadialGradient(colors: [skin.accent.opacity(0.16), .clear], center: UnitPoint(x: 0.5, y: -0.1), startRadius: 0, endRadius: 520)
                dots(step: 4, size: 1, color: .white.opacity(0.035))
            case .glow:
                RadialGradient(colors: [skin.accent.opacity(skin.glow > 0.5 ? 0.32 : 0.12), .clear], center: UnitPoint(x: 0.5, y: -0.12), startRadius: 0, endRadius: 560)
                if skin.glow > 0.5 {
                    RadialGradient(colors: [skin.hot.opacity(0.14), .clear], center: UnitPoint(x: 0.5, y: 1.1), startRadius: 0, endRadius: 420)
                    dots(step: 4, size: 1, color: .white.opacity(0.04))
                }
            case .flat:
                EmptyView()
            case .stripes:
                RadialGradient(colors: [skin.accent.opacity(0.2), .clear], center: UnitPoint(x: 0.5, y: -0.1), startRadius: 0, endRadius: 480)
                Canvas { ctx, size in
                    var p = Path()
                    var x: CGFloat = -size.height
                    while x < size.width { p.move(to: CGPoint(x: x, y: size.height)); p.addLine(to: CGPoint(x: x + size.height, y: 0)); x += 14 }
                    ctx.stroke(p, with: .color(.white.opacity(0.022)), lineWidth: 2)
                }
            case .scanlines:
                RadialGradient(colors: [skin.accent.opacity(0.14), .clear], center: UnitPoint(x: 0.5, y: -0.08), startRadius: 0, endRadius: 500)
                Canvas { ctx, size in
                    var p = Path(); var y: CGFloat = 0
                    while y < size.height { p.addRect(CGRect(x: 0, y: y, width: size.width, height: 1)); y += 3 }
                    ctx.fill(p, with: .color(.white.opacity(0.014)))
                }
            case .paper:
                noise(count: 2600, color: Color(hex: 0x735c3d), opacity: 0.09, seed: 7)
                LinearGradient(colors: [.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center)
            case .newsprint:
                noise(count: 3200, color: .black, opacity: 0.07, seed: 11)
                LinearGradient(stops: [.init(color: .black.opacity(0.045), location: 0), .init(color: .clear, location: 0.06),
                                       .init(color: .clear, location: 0.94), .init(color: .black.opacity(0.045), location: 1)],
                               startPoint: .leading, endPoint: .trailing)
            case .grid:
                Canvas { ctx, size in
                    var minor = Path(), major = Path()
                    var i = 0
                    var x: CGFloat = 0
                    while x < size.width {
                        if i % 4 == 0 { major.move(to: CGPoint(x: x, y: 0)); major.addLine(to: CGPoint(x: x, y: size.height)) }
                        else { minor.move(to: CGPoint(x: x, y: 0)); minor.addLine(to: CGPoint(x: x, y: size.height)) }
                        x += 18; i += 1
                    }
                    i = 0
                    var y: CGFloat = 0
                    while y < size.height {
                        if i % 4 == 0 { major.move(to: CGPoint(x: 0, y: y)); major.addLine(to: CGPoint(x: size.width, y: y)) }
                        else { minor.move(to: CGPoint(x: 0, y: y)); minor.addLine(to: CGPoint(x: size.width, y: y)) }
                        y += 18; i += 1
                    }
                    ctx.stroke(minor, with: .color(Color(hex: 0xc8e1ff, alpha: 0.055)), lineWidth: 1)
                    ctx.stroke(major, with: .color(Color(hex: 0xc8e1ff, alpha: 0.13)), lineWidth: 1)
                }
                RadialGradient(colors: [.white.opacity(0.07), .clear], center: UnitPoint(x: 0.3, y: 0.0), startRadius: 0, endRadius: 520)
            case .stars:
                Canvas { ctx, size in
                    var r = Seeded(s: 42)
                    let colors: [Color] = [.white, Color(hex: 0x36e8ff), Color(hex: 0xff2bd6), Color(hex: 0xffe600)]
                    for i in 0..<160 {
                        let x = r.next() * size.width, y = r.next() * size.height, s: CGFloat = r.next() < 0.15 ? 2.5 : 1.5
                        ctx.fill(Path(CGRect(x: x.rounded(), y: y.rounded(), width: s, height: s)), with: .color(colors[i % 4].opacity(0.25 + r.next() * 0.5)))
                    }
                    var p = Path(); var y: CGFloat = 0
                    while y < size.height { p.addRect(CGRect(x: 0, y: y, width: size.width, height: 1)); y += 3 }
                    ctx.fill(p, with: .color(.black.opacity(0.18)))
                }
                LinearGradient(colors: [.clear, Color(hex: 0xff2bd6, alpha: 0.12)], startPoint: .center, endPoint: .bottom)
            case .halftone:
                RadialGradient(colors: [Color(hex: 0xfffbe8), Color(hex: 0xfff4cf), Color(hex: 0xfbe7a6)], center: UnitPoint(x: 0.5, y: 0), startRadius: 0, endRadius: 900)
                dots(step: 9, size: 2.6, color: Color(hex: 0xe8262b, alpha: 0.16))
            case .chalk:
                Canvas { ctx, size in
                    var r = Seeded(s: 99)
                    for _ in 0..<9 {
                        let w = 120 + r.next() * 260, h = 80 + r.next() * 160
                        let rect = CGRect(x: r.next() * size.width - w / 2, y: r.next() * size.height - h / 2, width: w, height: h)
                        ctx.fill(Path(ellipseIn: rect), with: .radialGradient(Gradient(colors: [.white.opacity(0.06), .clear]),
                                 center: CGPoint(x: rect.midX, y: rect.midY), startRadius: 0, endRadius: max(w, h) / 2))
                    }
                    for _ in 0..<1400 {
                        let s = 0.6 + r.next() * 1.2
                        ctx.fill(Path(ellipseIn: CGRect(x: r.next() * size.width, y: r.next() * size.height, width: s, height: s)), with: .color(.white.opacity(0.05 + r.next() * 0.08)))
                    }
                }
            }
        }
        .drawingGroup()
        .ignoresSafeArea()
    }

    private func dots(step: CGFloat, size: CGFloat, color: Color) -> some View {
        Canvas { ctx, sz in
            var p = Path(); var y: CGFloat = 0
            while y < sz.height { var x: CGFloat = 0; while x < sz.width { p.addEllipse(in: CGRect(x: x, y: y, width: size, height: size)); x += step }; y += step }
            ctx.fill(p, with: .color(color))
        }
    }
    private func noise(count: Int, color: Color, opacity: Double, seed: UInt64) -> some View {
        Canvas { ctx, sz in
            var r = Seeded(s: seed)
            for _ in 0..<count {
                let s = 0.7 + r.next() * 1.1
                ctx.fill(Path(ellipseIn: CGRect(x: r.next() * sz.width, y: r.next() * sz.height, width: s, height: s)), with: .color(color.opacity(opacity * (0.4 + r.next()))))
            }
        }
    }
}

// MARK: - Look picker

struct SkinSwatch: View {
    let skin: Skin
    var selected: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .bottomLeading) {
                SkinTexture(skin: skin).frame(height: 86).clipped()
                VStack(alignment: .leading, spacing: 4) {
                    Text(skin.upperTitles ? skin.name.uppercased() : skin.name)
                        .font(.custom(skin.title.name, size: 20 * skin.title.scale))
                        .foregroundStyle(skin.ink)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: min(skin.buttonRadius, 6)).fill(skin.accent).frame(width: 30, height: 10)
                        RoundedRectangle(cornerRadius: min(skin.buttonRadius, 6)).fill(skin.hot).frame(width: 18, height: 10)
                        RoundedRectangle(cornerRadius: min(skin.buttonRadius, 6)).fill(skin.card).frame(width: 18, height: 10)
                            .overlay(RoundedRectangle(cornerRadius: min(skin.buttonRadius, 6)).stroke(skin.line, lineWidth: 1))
                    }
                }
                .padding(10)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(selected ? Theme.accent : Theme.fg.opacity(0.12), lineWidth: selected ? 3 : 1))
            HStack(spacing: 4) {
                Text(skin.emoji)
                Text(skin.blurb).font(.gw(12)).foregroundStyle(Theme.muted).lineLimit(2)
            }
        }
    }
}

struct LookPicker: View {
    /// Changing the look redraws the whole app, so remember to show the picker again afterwards.
    nonisolated(unsafe) static var reopen = false
    static func consumeReopen() -> Bool { defer { reopen = false }; return reopen }

    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Pick how Gym Week looks. Your workouts and data stay the same.").font(.gw(15)).foregroundStyle(Theme.muted)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 16) {
                    ForEach(Skin.all(female: store.data.profile.sex == "f")) { s in
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            LookPicker.reopen = true
                            store.data.profile.look = s.id
                        } label: { SkinSwatch(skin: s, selected: Theme.skin.id == s.id) }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(s.name) look")
                    }
                }
            }
            .padding(16)
        }
        .gwScreen()
        .navigationTitle("Looks")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
    }
}
