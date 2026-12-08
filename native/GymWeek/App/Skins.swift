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

/// Every look's design tokens, measured from the website's own styles for that look.
struct Skin: Identifiable {
    var id: String
    var name: String
    var emoji: String
    var blurb: String
    var isLight = false

    // Page
    var bg = Color(hex: 0x0a0a0c)
    var ink = Color(hex: 0xf6f4ef)
    var muted = Color(hex: 0x8d8d96)
    var line = Color.white.opacity(0.08)
    var who = Color(hex: 0xff3d3d)               // "SAM'S TRAINING" under the title
    var texture: Texture = .dots
    var glowColor = Color(hex: 0xff3d3d)          // the coloured light at the top of the page
    var glowStrength: Double = 0.16

    // Header title
    var title = FontSpec(name: "BarlowCondensed-BlackItalic")
    var titleColor = Color(hex: 0xffe9e6)
    var titleGlow: Color? = Color(hex: 0xff2a2a)  // neon glow
    var titleHard: Color? = nil                   // hard offset shadow (Arcade, Comic)
    var titleUpper = true
    var titleSlash = true                         // the red slash before GYM WEEK

    // Buttons: main (Let's go, Add set) and pills (Reorder, Focus mode)
    var accent = Color(hex: 0xff3d3d)
    var accentDeep = Color(hex: 0xd9142a)
    var onAccent = Color.white
    var accentRadius: CGFloat = 999
    var buttonBorder: Color? = nil
    var buttonBorderWidth: CGFloat = 0
    var buttonShine = true
    var pill = Color(hex: 0xff3d3d)
    var pillDeep = Color(hex: 0xd9142a)
    var onPill = Color.white
    var pillRadius: CGFloat = 999
    var pillBorder: Color? = nil
    var pillDashed = false
    var pillOutline = false                       // transparent pill with a border (Blueprint)

    // The raised Workout tab button
    var hot = Color(hex: 0xff5a52)
    var hotDeep = Color(hex: 0xd9262c)
    var onHot = Color.white

    // Text accents
    var labelColor = Color(hex: 0xff3d3d)          // TODAY'S TARGET and similar
    var dayInk: Color? = nil                       // today's workout name in the hero; nil = the day's colour

    // Hero card
    var heroTop = Color(hex: 0x1a1a1e)
    var heroBottom = Color(hex: 0x131316)
    var heroBorder = Color.white.opacity(0.08)
    var heroBorderWidth: CGFloat = 1
    var heroRadius: CGFloat = 26
    var heroWord = FontSpec(name: "Anton-Regular")
    var heroWordOutline = true
    var heroDiagonal = true                        // the darker panel behind the ring

    // Cards (exercises, banners)
    var card = Color(hex: 0x19191d)
    var card2 = Color(hex: 0x101012)
    var cardBorder = Color.white.opacity(0.07)
    var cardBorderWidth: CGFloat = 1
    var cardRadius: CGFloat = 26
    var cardDayRing = true                         // exercise cards outlined in the day's colour
    var cardTopBar = false                         // Fight: a thick top bar in the day's colour
    var dashed = false
    var hardShadow: Color? = nil
    var shadowOpacity: Double = 0.7

    // Wells (Last time, steppers), day strip, menus, icon buttons
    var inset = Color(hex: 0x1c1c21)
    var wellRadius: CGFloat = 14
    var strip = Color(hex: 0x141416)
    var stripRadius: CGFloat = 20
    var stripBorder: Color? = nil
    var menu = Color.white.opacity(0.04)
    var menuBorder = Color.white.opacity(0.12)
    var menuRadius: CGFloat = 14
    var iconBg = Color.white.opacity(0.04)
    var iconBorder = Color.white.opacity(0.1)
    var iconRadius: CGFloat = 14

    // Bottom bar
    var navTop = Color(hex: 0x141417)
    var navBottom = Color(hex: 0x0e0e10)
    var navBorder = Color.white.opacity(0.08)
    var navBorderWidth: CGFloat = 1
    var navRadius: CGFloat = 22
    var tabInk = Color(hex: 0x8d8d96)
    var tabFont = FontSpec(name: "Barlow-SemiBold")

    // Fonts
    var dayTitle = FontSpec(name: "Anton-Regular")
    var dayTitleUpper = true
    var lean = true                                // Anton has no italic, so lean it like the website
    var exTitle = FontSpec(name: "BarlowCondensed-ExtraBoldItalic")
    var exTitleUpper = true
    var button = FontSpec(name: "BarlowCondensed-ExtraBoldItalic")
    var label = FontSpec(name: "BarlowCondensed-Bold")
    var number = FontSpec(name: "Anton-Regular")
    var bodyRegular = FontSpec(name: "Barlow-Regular")
    var bodyMedium = FontSpec(name: "Barlow-Medium")
    var bodySemibold = FontSpec(name: "Barlow-SemiBold")
    var bodyBold = FontSpec(name: "Barlow-Bold")
    var masthead: FontSpec? = nil

    var glow: Double = 0.55

    // Older names still used around the app
    var radius: CGFloat { cardRadius }
    var buttonRadius: CGFloat { pillRadius }
    var display: FontSpec { dayTitle }
    var upperTitles: Bool { titleUpper }
    var headerInk: Color? { titleColor }
    var borderWidth: CGFloat { cardBorderWidth }
    var accent2: Color { accentDeep }
    /// White on dark looks, black on light looks: used for faint lines and fills.
    var fg: Color { isLight ? .black : .white }
}

extension Skin {
    private static func body(_ r: String, _ m: String? = nil, _ s: String? = nil, _ b: String? = nil, scale: CGFloat = 1) -> (FontSpec, FontSpec, FontSpec, FontSpec) {
        (FontSpec(name: r, scale: scale), FontSpec(name: m ?? r, scale: scale), FontSpec(name: s ?? b ?? r, scale: scale), FontSpec(name: b ?? s ?? r, scale: scale))
    }
    private mutating func setBody(_ f: (FontSpec, FontSpec, FontSpec, FontSpec)) { bodyRegular = f.0; bodyMedium = f.1; bodySemibold = f.2; bodyBold = f.3 }

    static func normal(female: Bool) -> Skin {
        var s = Skin(id: "normal", name: "Normal", emoji: "🔥", blurb: "The classic Gym Week look")
        if female {
            s.accent = Color(hex: 0xff6fae); s.accentDeep = Color(hex: 0xc2185b)
            s.pill = s.accent; s.pillDeep = s.accentDeep; s.labelColor = s.accent; s.who = s.accent
            s.hot = Color(hex: 0xff6fae); s.hotDeep = Color(hex: 0xc2185b)
            s.glowColor = s.accent; s.titleGlow = Color(hex: 0xff4fa0); s.titleColor = Color(hex: 0xffe6f1)
            s.title = FontSpec(name: "PlayfairDisplay-BlackItalic", scale: 0.92); s.titleUpper = false; s.titleSlash = false
            s.dayTitle = FontSpec(name: "PlayfairDisplay-BlackItalic", scale: 0.95); s.dayTitleUpper = false; s.lean = false
            s.heroWord = FontSpec(name: "PlayfairDisplay-BlackItalic")
        }
        return s
    }

    static func extra(female: Bool) -> Skin {
        var s = normal(female: female)
        s.id = "extra"; s.name = "Extra"; s.emoji = "⚡️"; s.blurb = "Normal, turned up: neon glow everywhere"
        s.bg = Color(hex: 0x06060a); s.titleColor = .white; s.glow = 1
        s.glowStrength = 0.3
        s.cardBorder = s.accent.opacity(0.85); s.menuBorder = s.accent.opacity(0.85)
        s.navBorder = s.accent.opacity(0.6); s.stripBorder = s.accent.opacity(0.7)
        s.texture = .glow
        return s
    }

    static var dark: Skin {
        var s = Skin(id: "dark", name: "Dark", emoji: "🌑", blurb: "Quiet greyscale buttons, no glow")
        s.bg = Color(hex: 0x121212); s.ink = Color(hex: 0xe6e6e6); s.muted = Color(hex: 0x8c8c8c); s.who = Color(hex: 0x858585)
        s.texture = .flat; s.titleGlow = nil; s.glow = 0
        s.accent = Color(hex: 0x858585); s.accentDeep = Color(hex: 0x5f5f5f)
        s.pill = Color(hex: 0x8f8f8f); s.pillDeep = Color(hex: 0x5f5f5f); s.labelColor = Color(hex: 0x8f8f8f)
        s.heroBottom = Color(hex: 0x161616); s.heroBorder = Color.white.opacity(0.09)
        s.card = Color(hex: 0x1a1a1a); s.card2 = Color(hex: 0x1a1a1a)
        s.inset = Color(hex: 0x222222); s.navTop = Color(hex: 0x1a1a1a); s.navBottom = Color(hex: 0x141414); s.tabInk = Color(hex: 0x8c8c8c)
        return s
    }

    static var club: Skin {
        var s = Skin(id: "club", name: "Club", emoji: "🥃", blurb: "Members' lounge: warm charcoal and brass")
        s.bg = Color(hex: 0x141312); s.ink = Color(hex: 0xf1ebe1); s.muted = Color(hex: 0x9c9489); s.who = Color(hex: 0xc9a46a)
        s.line = Color(hex: 0xe8dcc8, alpha: 0.1); s.texture = .glow; s.glowColor = Color(hex: 0xc9a46a); s.glowStrength = 0.09
        s.title = FontSpec(name: "PlayfairDisplay-Bold", scale: 0.95); s.titleColor = s.ink; s.titleGlow = nil; s.titleUpper = false; s.titleSlash = false; s.glow = 0
        s.accent = Color(hex: 0xc9a46a); s.accentDeep = Color(hex: 0xa7844b)
        s.pill = Color(hex: 0xd1ae74); s.pillDeep = Color(hex: 0xb28f55); s.onPill = Color(hex: 0x1a1712); s.labelColor = Color(hex: 0xd4b07a)
        s.heroBottom = Color(hex: 0x181614); s.heroBorder = Color(hex: 0xe8dcc8, alpha: 0.1)
        s.card = Color(hex: 0x1c1a18); s.card2 = Color(hex: 0x161412); s.cardBorder = Color(hex: 0xe8dcc8, alpha: 0.1)
        s.inset = Color(hex: 0x161412); s.navTop = Color(hex: 0x141312, alpha: 0.94); s.navBottom = Color(hex: 0x141312); s.navBorder = Color(hex: 0xe8dcc8, alpha: 0.1)
        s.dayTitle = FontSpec(name: "PlayfairDisplay-Bold", scale: 0.95); s.dayTitleUpper = false; s.lean = false
        s.exTitle = FontSpec(name: "PlayfairDisplay-Bold", scale: 0.95); s.exTitleUpper = false
        return s
    }

    static var golden: Skin {
        var s = Skin(id: "golden", name: "Golden", emoji: "🏆", blurb: "Golden era: black and gold, old-school iron")
        s.bg = Color(hex: 0x0c0b09); s.ink = Color(hex: 0xf4ead2); s.muted = Color(hex: 0xa99c80); s.who = Color(hex: 0xd9a827)
        s.line = Color(hex: 0xd9a827, alpha: 0.16); s.texture = .scanlines; s.glowColor = Color(hex: 0xd9a827); s.glowStrength = 0.1
        s.title = FontSpec(name: "AlfaSlabOne-Regular", scale: 0.8); s.titleColor = Color(hex: 0xe8bd3e); s.titleGlow = nil; s.titleSlash = false; s.glow = 0
        s.accent = Color(hex: 0xd9a827); s.accentDeep = Color(hex: 0xa87b14)
        s.pill = Color(hex: 0xf0cc5c); s.pillDeep = Color(hex: 0x9c720f); s.onPill = Color(hex: 0x140f05); s.pillBorder = Color(hex: 0x6e510b)
        s.labelColor = Color(hex: 0xe8bd3e)
        s.heroBottom = Color(hex: 0x110f0b); s.heroBorder = Color(hex: 0xd9a827, alpha: 0.16)
        s.card = Color(hex: 0x15120d); s.card2 = Color(hex: 0x100e0a); s.cardBorder = Color(hex: 0xd9a827, alpha: 0.55)
        s.inset = Color(hex: 0x100e0a); s.navTop = Color(hex: 0x0c0b09, alpha: 0.96); s.navBottom = Color(hex: 0x0c0b09); s.navBorder = Color(hex: 0xd9a827, alpha: 0.4)
        s.dayTitle = FontSpec(name: "AlfaSlabOne-Regular", scale: 0.8); s.lean = false
        s.exTitle = FontSpec(name: "Oswald-SemiBold", scale: 0.95)
        return s
    }

    static var fight: Skin {
        var s = Skin(id: "fight", name: "Fight", emoji: "🥊", blurb: "Fight night: black and blood red, square corners")
        s.bg = Color(hex: 0x09090a); s.ink = .white; s.muted = Color(hex: 0x9a9aa2); s.who = Color(hex: 0xe01e26)
        s.texture = .stripes; s.glowColor = Color(hex: 0xe01e26); s.glowStrength = 0.14
        s.title = FontSpec(name: "Teko-SemiBold", scale: 1.3); s.titleColor = .white; s.titleGlow = nil; s.glow = 0
        s.accent = Color(hex: 0xe01e26); s.accentDeep = Color(hex: 0x9c0f15)
        s.pill = Color(hex: 0xff2b33); s.pillDeep = Color(hex: 0xb3121a); s.pillRadius = 0; s.labelColor = Color(hex: 0xff2b33)
        s.heroBottom = Color(hex: 0x101012); s.heroBorder = Color.white.opacity(0.1)
        s.card = Color(hex: 0x17171a); s.card2 = Color(hex: 0x111113); s.cardRadius = 0; s.cardTopBar = true; s.cardDayRing = true
        s.inset = Color(hex: 0x0d0d0f); s.wellRadius = 0
        s.strip = .clear; s.stripRadius = 0; s.stripBorder = Color.white.opacity(0.08)
        s.menu = .clear; s.menuBorder = Color.white.opacity(0.08); s.menuRadius = 0
        s.navTop = .black; s.navBottom = .black; s.navBorder = Color(hex: 0xe01e26); s.navBorderWidth = 2; s.navRadius = 0; s.tabInk = Color(hex: 0x9a9aa2)
        s.dayTitle = FontSpec(name: "Teko-SemiBold", scale: 1.37); s.lean = false
        s.exTitle = FontSpec(name: "Teko-SemiBold", scale: 1.3)
        return s
    }

    static var zen: Skin {
        var s = Skin(id: "zen", name: "Zen", emoji: "🍃", blurb: "Calm rice paper and terracotta")
        s.isLight = true
        s.bg = Color(hex: 0xf3eee3); s.ink = Color(hex: 0x2d2924); s.muted = Color(hex: 0x7d7366); s.who = Color(hex: 0xc4553e)
        s.line = Color(hex: 0x46341e, alpha: 0.13); s.texture = .paper
        s.title = FontSpec(name: "ShipporiMincho-Bold", scale: 0.88); s.titleColor = s.ink; s.titleGlow = nil; s.titleUpper = false; s.titleSlash = false; s.glow = 0
        s.accent = Color(hex: 0xc4553e); s.accentDeep = Color(hex: 0xa64532); s.onAccent = Color(hex: 0xfffaf2); s.buttonShine = false
        s.pill = Color(hex: 0xc4553e); s.pillDeep = Color(hex: 0xc4553e); s.onPill = Color(hex: 0xfffaf2); s.labelColor = Color(hex: 0xc4553e)
        s.dayInk = s.ink
        s.heroTop = Color(hex: 0xfbf8f1); s.heroBottom = Color(hex: 0xf6f1e6); s.heroBorder = Color(hex: 0x46341e, alpha: 0.13)
        s.card = Color(hex: 0xfbf8f1); s.card2 = Color(hex: 0xfbf8f1); s.cardBorder = Color(hex: 0x46341e, alpha: 0.12); s.cardRadius = 16; s.shadowOpacity = 0.08
        s.inset = Color(hex: 0xf1ebdf); s.strip = Color(hex: 0xfbf8f1); s.stripRadius = 16; s.stripBorder = Color(hex: 0x46341e, alpha: 0.12)
        s.menu = Color(hex: 0xfbf8f1); s.menuBorder = Color(hex: 0x46341e, alpha: 0.12); s.menuRadius = 16
        s.iconBg = Color(hex: 0xfbf8f1); s.iconBorder = Color(hex: 0x46341e, alpha: 0.12)
        s.navTop = Color(hex: 0xfaf6ee); s.navBottom = Color(hex: 0xfaf6ee); s.navBorder = Color(hex: 0x46341e, alpha: 0.12); s.tabInk = Color(hex: 0x7d7366)
        s.dayTitle = FontSpec(name: "ShipporiMincho-Bold", scale: 0.92); s.dayTitleUpper = false; s.lean = false
        s.exTitle = FontSpec(name: "ShipporiMincho-Bold", scale: 0.9); s.exTitleUpper = false
        s.button = FontSpec(name: "BarlowCondensed-Bold")
        s.setBody(body("ZenKakuGothicNew-Medium", scale: 0.95))
        return s
    }

    static var blueprint: Skin {
        var s = Skin(id: "bp", name: "Blueprint", emoji: "📐", blurb: "Drafting paper and yellow pencil")
        s.bg = Color(hex: 0x0f3d7a); s.ink = Color(hex: 0xf2f8ff); s.muted = Color(hex: 0xa9c6ec); s.who = Color(hex: 0xffd84d)
        s.line = Color(hex: 0xdeecff, alpha: 0.42); s.texture = .grid
        s.title = FontSpec(name: "IBMPlexSansCond-Bold"); s.titleColor = s.ink; s.titleGlow = nil; s.titleSlash = false; s.glow = 0
        s.accent = Color(hex: 0xf2f8ff); s.accentDeep = Color(hex: 0xf2f8ff); s.onAccent = Color(hex: 0x0c346a); s.accentRadius = 2; s.buttonShine = false
        s.pill = .clear; s.pillDeep = .clear; s.onPill = s.ink; s.pillRadius = 2; s.pillOutline = true; s.pillDashed = true; s.pillBorder = Color(hex: 0xdeecff, alpha: 0.6)
        s.labelColor = Color(hex: 0xffd84d); s.dayInk = Color(hex: 0xffd43b)
        s.heroTop = Color(hex: 0x114281, alpha: 0.6); s.heroBottom = Color(hex: 0x0f3d7a, alpha: 0.6); s.heroBorder = Color(hex: 0xdeecff, alpha: 0.42); s.heroRadius = 2
        s.heroWord = FontSpec(name: "ArchitectsDaughter-Regular"); s.heroDiagonal = false
        s.card = Color(hex: 0x104282, alpha: 0.86); s.card2 = Color(hex: 0x104282, alpha: 0.86); s.cardBorder = Color(hex: 0xdeecff, alpha: 0.42); s.cardRadius = 2
        s.cardDayRing = false; s.shadowOpacity = 0.25
        s.inset = Color(hex: 0x165098, alpha: 0.9); s.strip = Color(hex: 0x0b3266, alpha: 0.5)
        s.menuRadius = 2; s.iconRadius = 2; s.iconBorder = Color(hex: 0xdeecff, alpha: 0.42)
        s.navTop = Color(hex: 0x0b3369); s.navBottom = Color(hex: 0x0b3369); s.navBorder = Color(hex: 0xdeecff, alpha: 0.42); s.navRadius = 0
        s.tabInk = Color(hex: 0xa9c6ec); s.tabFont = FontSpec(name: "IBMPlexMono-Medium", scale: 0.95)
        s.dayTitle = FontSpec(name: "IBMPlexMono-Medium"); s.lean = false
        s.exTitle = FontSpec(name: "ArchitectsDaughter-Regular"); s.button = FontSpec(name: "IBMPlexMono-Medium", scale: 0.9)
        s.label = FontSpec(name: "IBMPlexMono-Medium", scale: 0.9); s.number = FontSpec(name: "IBMPlexMono-Medium")
        s.setBody(body("IBMPlexSansCond-Regular", nil, "IBMPlexSansCond-Bold", "IBMPlexSansCond-Bold"))
        s.masthead = FontSpec(name: "ArchitectsDaughter-Regular", scale: 0.9)
        return s
    }

    static var arcade: Skin {
        var s = Skin(id: "arcade", name: "Arcade", emoji: "👾", blurb: "8-bit neon: pixels, stars and coins")
        s.bg = Color(hex: 0x07040f); s.ink = Color(hex: 0xf4f0ff); s.muted = Color(hex: 0xa597d6); s.who = Color(hex: 0x36e8ff)
        s.line = Color(hex: 0x36e8ff, alpha: 0.55); s.texture = .stars
        s.title = FontSpec(name: "VT323-Regular", scale: 1.25); s.titleColor = Color(hex: 0xffe600); s.titleGlow = nil; s.titleHard = Color(hex: 0xff2bd6); s.titleSlash = false; s.glow = 0.4
        s.accent = Color(hex: 0xffe600); s.accentDeep = Color(hex: 0xffe600); s.onAccent = Color(hex: 0x07040f); s.accentRadius = 0; s.buttonShine = false
        s.buttonBorder = Color(hex: 0x07040f); s.buttonBorderWidth = 2
        s.pill = Color(hex: 0xffe600); s.pillDeep = Color(hex: 0xffe600); s.onPill = Color(hex: 0x07040f); s.pillRadius = 0
        s.labelColor = Color(hex: 0xffe600); s.dayInk = Color(hex: 0xffe600)
        s.heroTop = Color(hex: 0x110a22); s.heroBottom = Color(hex: 0x0c0718); s.heroBorder = Color(hex: 0x36e8ff, alpha: 0.55); s.heroRadius = 2; s.heroBorderWidth = 2
        s.heroWord = FontSpec(name: "PressStart2P-Regular", scale: 0.7); s.heroDiagonal = false
        s.card = Color(hex: 0x110a22); s.card2 = Color(hex: 0x110a22); s.cardBorder = Color(hex: 0x36e8ff, alpha: 0.55); s.cardBorderWidth = 2; s.cardRadius = 0
        s.cardDayRing = true; s.shadowOpacity = 0.4
        s.inset = Color(hex: 0x1a1033); s.wellRadius = 0
        s.menu = Color(hex: 0x05030b); s.menuBorder = Color(hex: 0x36e8ff, alpha: 0.55); s.menuRadius = 0
        s.iconRadius = 2; s.iconBorder = Color(hex: 0x36e8ff, alpha: 0.55)
        s.navTop = Color(hex: 0x07040f); s.navBottom = Color(hex: 0x07040f); s.navBorder = Color(hex: 0x36e8ff, alpha: 0.55); s.navBorderWidth = 2; s.navRadius = 0
        s.tabInk = Color(hex: 0xa597d6); s.tabFont = FontSpec(name: "VT323-Regular", scale: 1.35)
        s.dayTitle = FontSpec(name: "PressStart2P-Regular", scale: 0.55); s.lean = false
        s.exTitle = FontSpec(name: "PressStart2P-Regular", scale: 0.6); s.button = FontSpec(name: "PressStart2P-Regular", scale: 0.6)
        s.label = FontSpec(name: "PressStart2P-Regular", scale: 0.62); s.number = FontSpec(name: "VT323-Regular", scale: 1.35)
        s.setBody(body("VT323-Regular", scale: 1.3))
        return s
    }

    static var comic: Skin {
        var s = Skin(id: "comic", name: "Comic", emoji: "💥", blurb: "POW! Bold ink and halftone dots")
        s.isLight = true
        s.bg = Color(hex: 0xfff4cf); s.ink = Color(hex: 0x111111); s.muted = Color(hex: 0x47423a); s.who = Color(hex: 0x1f6fd1)
        s.line = Color(hex: 0x111111); s.texture = .halftone
        s.title = FontSpec(name: "Bangers-Regular", scale: 1.1); s.titleColor = Color(hex: 0xffd400); s.titleGlow = nil; s.titleHard = Color(hex: 0x111111); s.titleSlash = false; s.titleUpper = false; s.glow = 0
        s.accent = Color(hex: 0xe8262b); s.accentDeep = Color(hex: 0xe8262b); s.accentRadius = 4; s.buttonShine = false
        s.buttonBorder = Color(hex: 0x111111); s.buttonBorderWidth = 3
        s.pill = Color(hex: 0xe8262b); s.pillDeep = Color(hex: 0xe8262b); s.pillRadius = 4; s.pillBorder = Color(hex: 0x111111)
        s.labelColor = Color(hex: 0xe8262b); s.dayInk = Color(hex: 0x111111)
        s.heroTop = .white; s.heroBottom = .white; s.heroBorder = Color(hex: 0x111111); s.heroBorderWidth = 3; s.heroRadius = 0
        s.heroWord = FontSpec(name: "Bangers-Regular"); s.heroDiagonal = false
        s.card = .white; s.card2 = .white; s.cardBorder = Color(hex: 0x111111); s.cardBorderWidth = 3; s.cardRadius = 3
        s.cardDayRing = false; s.hardShadow = Color(hex: 0x111111); s.shadowOpacity = 0
        s.inset = Color(hex: 0xfff6d6); s.wellRadius = 2; s.strip = .white; s.stripRadius = 16; s.stripBorder = Color(hex: 0x111111)
        s.menu = .white; s.menuBorder = Color(hex: 0x111111); s.menuRadius = 4
        s.iconBg = .white; s.iconBorder = Color(hex: 0x111111)
        s.navTop = .white; s.navBottom = .white; s.navBorder = Color(hex: 0x111111); s.navBorderWidth = 3
        s.tabInk = Color(hex: 0x47423a); s.tabFont = FontSpec(name: "Bangers-Regular", scale: 1.15)
        s.dayTitle = FontSpec(name: "Bangers-Regular", scale: 1.05); s.dayTitleUpper = false; s.lean = false
        s.exTitle = FontSpec(name: "Bangers-Regular", scale: 1.05); s.button = FontSpec(name: "Bangers-Regular", scale: 1.15)
        s.label = FontSpec(name: "Bangers-Regular", scale: 1.05); s.number = FontSpec(name: "Bangers-Regular", scale: 1.1)
        s.setBody(body("ComicNeue-Regular", "ComicNeue-Bold", "ComicNeue-Bold", "ComicNeue-Bold", scale: 1.02))
        return s
    }

    static var chalk: Skin {
        var s = Skin(id: "chalk", name: "Chalk", emoji: "🖍️", blurb: "Slate, chalk and tally marks")
        s.bg = Color(hex: 0x26332d); s.ink = Color(hex: 0xf4f1e6); s.muted = Color(hex: 0xb8c3ba); s.who = Color(hex: 0xf6e27a)
        s.line = Color(hex: 0xf4f1e6, alpha: 0.62); s.texture = .chalk
        s.title = FontSpec(name: "Caveat-Bold", scale: 1.25); s.titleColor = s.ink; s.titleGlow = nil; s.titleUpper = false; s.titleSlash = false; s.glow = 0
        s.accent = Color(hex: 0xf6e27a); s.accentDeep = Color(hex: 0xf6e27a); s.onAccent = Color(hex: 0x1f2a25); s.buttonShine = false
        s.buttonBorder = Color(hex: 0xf6e27a); s.buttonBorderWidth = 2
        s.pill = Color(hex: 0xf6e27a); s.pillDeep = Color(hex: 0xf6e27a); s.onPill = Color(hex: 0x1f2a25); s.pillRadius = 14
        s.labelColor = Color(hex: 0xf6e27a); s.dayInk = Color(hex: 0xf6e27a)
        s.heroTop = Color.white.opacity(0.03); s.heroBottom = Color.white.opacity(0.03); s.heroBorder = Color(hex: 0xf4f1e6, alpha: 0.62); s.heroBorderWidth = 1.5; s.heroRadius = 6
        s.heroWord = FontSpec(name: "CabinSketch-Bold"); s.heroDiagonal = false; s.heroWordOutline = false
        s.card = Color.white.opacity(0.035); s.card2 = Color.white.opacity(0.035); s.cardBorder = Color(hex: 0xf4f1e6, alpha: 0.72); s.cardBorderWidth = 2; s.cardRadius = 14
        s.dashed = true; s.cardDayRing = false; s.shadowOpacity = 0.2
        s.inset = Color.black.opacity(0.12); s.strip = Color.black.opacity(0.1)
        s.menu = .clear; s.menuBorder = Color(hex: 0xf4f1e6, alpha: 0.6); s.iconBorder = Color(hex: 0xf4f1e6, alpha: 0.62); s.iconRadius = 6
        s.navTop = Color(hex: 0x7a5232); s.navBottom = Color(hex: 0x4a2f1a); s.navBorder = Color(hex: 0x8f6440); s.navBorderWidth = 3; s.navRadius = 0
        s.tabInk = Color(hex: 0xf1dfc6); s.tabFont = FontSpec(name: "CabinSketch-Bold", scale: 1.05)
        s.dayTitle = FontSpec(name: "CabinSketch-Bold", scale: 1.05); s.dayTitleUpper = false; s.lean = false
        s.exTitle = FontSpec(name: "CabinSketch-Bold"); s.exTitleUpper = false; s.button = FontSpec(name: "CabinSketch-Bold", scale: 0.95)
        s.label = FontSpec(name: "CabinSketch-Bold", scale: 0.95); s.number = FontSpec(name: "CabinSketch-Bold")
        s.setBody(body("Caveat-Bold", scale: 1.3))
        return s
    }

    static var gazette: Skin {
        var s = Skin(id: "news", name: "Gazette", emoji: "📰", blurb: "Your training on the sports pages")
        s.isLight = true
        s.bg = Color(hex: 0xf2eee3); s.ink = Color(hex: 0x151515); s.muted = Color(hex: 0x55524b); s.who = Color(hex: 0xb3261e)
        s.line = Color(hex: 0x151515); s.texture = .newsprint
        s.title = FontSpec(name: "PlayfairDisplay-Bold", scale: 0.98); s.titleColor = s.ink; s.titleGlow = nil; s.titleUpper = false; s.titleSlash = false; s.glow = 0
        s.accent = Color(hex: 0x151515); s.accentDeep = Color(hex: 0x151515); s.onAccent = Color(hex: 0xf7f4ec); s.accentRadius = 0; s.buttonShine = false
        s.pill = Color(hex: 0x151515); s.pillDeep = Color(hex: 0x151515); s.onPill = Color(hex: 0xf7f4ec); s.pillRadius = 0
        s.labelColor = Color(hex: 0xb3261e); s.dayInk = Color(hex: 0xb3261e)
        s.hot = Color(hex: 0x151515); s.hotDeep = Color(hex: 0x151515); s.onHot = Color(hex: 0xf7f4ec)
        s.heroTop = .clear; s.heroBottom = .clear; s.heroBorder = .clear; s.heroRadius = 0
        s.heroWord = FontSpec(name: "OldStandardTT-Bold"); s.heroDiagonal = false; s.heroWordOutline = false
        s.card = Color(hex: 0xf7f4ec); s.card2 = Color(hex: 0xf7f4ec); s.cardBorder = Color(hex: 0x151515); s.cardRadius = 0; s.cardDayRing = false; s.shadowOpacity = 0
        s.inset = Color(hex: 0xebe6d8); s.wellRadius = 0; s.strip = .clear; s.stripRadius = 0; s.stripBorder = Color(hex: 0x151515)
        s.menu = .clear; s.menuBorder = Color(hex: 0x151515); s.menuRadius = 0
        s.iconBg = .clear; s.iconBorder = .clear
        s.navTop = Color(hex: 0xf2eee3); s.navBottom = Color(hex: 0xf2eee3); s.navBorder = Color(hex: 0x151515); s.navBorderWidth = 3
        s.tabInk = Color(hex: 0x55524b)
        s.dayTitle = FontSpec(name: "PlayfairDisplay-Bold", scale: 1.15); s.dayTitleUpper = false; s.lean = false
        s.exTitle = FontSpec(name: "PlayfairDisplay-Bold"); s.exTitleUpper = false; s.button = FontSpec(name: "OldStandardTT-Bold", scale: 0.95)
        s.label = FontSpec(name: "OldStandardTT-Bold", scale: 0.92); s.number = FontSpec(name: "PlayfairDisplay-Bold", scale: 0.95)
        s.setBody(body("OldStandardTT-Regular", nil, "OldStandardTT-Bold", "OldStandardTT-Bold"))
        s.masthead = FontSpec(name: "UnifrakturMaguntia", scale: 1.0)
        return s
    }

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
                RadialGradient(colors: [skin.glowColor.opacity(skin.glowStrength), .clear], center: UnitPoint(x: 0.5, y: -0.1), startRadius: 0, endRadius: 520)
                dots(step: 4, size: 1, color: .white.opacity(0.035))
            case .glow:
                RadialGradient(colors: [skin.glowColor.opacity(skin.glowStrength), .clear], center: UnitPoint(x: 0.5, y: -0.12), startRadius: 0, endRadius: 560)
                if skin.glow > 0.5 {
                    RadialGradient(colors: [skin.hot.opacity(0.14), .clear], center: UnitPoint(x: 0.5, y: 1.1), startRadius: 0, endRadius: 420)
                    dots(step: 4, size: 1, color: .white.opacity(0.04))
                }
            case .flat:
                EmptyView()
            case .stripes:
                RadialGradient(colors: [skin.glowColor.opacity(skin.glowStrength), .clear], center: UnitPoint(x: 0.05, y: -0.1), startRadius: 0, endRadius: 480)
                Canvas { ctx, size in
                    var p = Path()
                    var x: CGFloat = -size.height
                    while x < size.width { p.move(to: CGPoint(x: x, y: size.height)); p.addLine(to: CGPoint(x: x + size.height, y: 0)); x += 14 }
                    ctx.stroke(p, with: .color(.white.opacity(0.022)), lineWidth: 2)
                }
            case .scanlines:
                RadialGradient(colors: [skin.glowColor.opacity(skin.glowStrength), .clear], center: UnitPoint(x: 0.5, y: -0.08), startRadius: 0, endRadius: 500)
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
                        .foregroundStyle(skin.titleColor)
                        .shadow(color: skin.titleHard ?? .clear, radius: 0, x: 2, y: 2)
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
