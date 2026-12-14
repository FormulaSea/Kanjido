import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xff) / 255, green: Double((hex >> 8) & 0xff) / 255, blue: Double(hex & 0xff) / 255, opacity: alpha)
    }
}

struct NamedColor: Hashable {
    let name: String
    let color: Color
}

struct Palette: Identifiable, Hashable {
    let id: String
    let name: String
    let jp: String
    let dark: Bool
    let bg: Color
    let paper: Color
    let ink: Color
    let muted: Color
    let line: Color
    let sky1: Color
    let sky2: Color
    let sun: Color
    let m1: Color
    let m2: Color
    let m3: Color
    let snow: Color
    var fixedAccent: Color? = nil
    var accents: [NamedColor] = []
}

private func nc(_ n: String, _ h: UInt32) -> NamedColor { NamedColor(name: n, color: Color(hex: h)) }

private let lightAccents = [nc("Mavi", 0x245BB8), nc("Kil", 0xB4471B), nc("Kızıl", 0xA3263A), nc("Mor", 0x663DB0), nc("Camgöbeği", 0x0B6B75), nc("Kehribar", 0x7E5300)]
private let ivoryAccents = [nc("Kil", 0xB4471B), nc("Kızıl", 0xA3263A), nc("Mavi", 0x245BB8), nc("Mor", 0x663DB0), nc("Camgöbeği", 0x0B6B75), nc("Kehribar", 0x7E5300)]
private let nightAccents = [nc("Kor", 0xF0894A), nc("Gül", 0xFF8FA3), nc("Gök", 0x7FA8FF), nc("Leylak", 0xB9A0FF), nc("Nane", 0x4CC9C0), nc("Altın", 0xE8C25A)]

private func pal(_ id: String, _ name: String, _ jp: String, _ dark: Bool, _ c: [UInt32], fixed: UInt32? = nil, accents: [NamedColor] = []) -> Palette {
    Palette(id: id, name: name, jp: jp, dark: dark, bg: Color(hex: c[0]), paper: Color(hex: c[1]), ink: Color(hex: c[2]), muted: Color(hex: c[3]), line: Color(hex: c[4]),
            sky1: Color(hex: c[5]), sky2: Color(hex: c[6]), sun: Color(hex: c[7]), m1: Color(hex: c[8]), m2: Color(hex: c[9]), m3: Color(hex: c[10]), snow: Color(hex: c[11]),
            fixedAccent: fixed.map { Color(hex: $0) }, accents: accents)
}

// bg, paper, ink, muted, line, sky1, sky2, sun, m1, m2, m3, snow
let themes: [Palette] = [
    pal("light", "Açık", "白", false, [0xFAF9F7, 0xFFFFFF, 0x141414, 0x5F5B54, 0xD4D0C7, 0xDCE6F2, 0xF7F8FA, 0xF2C46B, 0xC9D2DC, 0x98A6B6, 0x5B6878, 0xFFFFFF], accents: lightAccents),
    pal("ivory", "Fildişi", "紙", false, [0xF3EDE1, 0xFCF9F2, 0x1E1A15, 0x5E5547, 0xCDC2AD, 0xF2D9BE, 0xF6EFE3, 0xE9935C, 0xD5C6AE, 0xA8967C, 0x6E604E, 0xFCF9F2], accents: ivoryAccents),
    pal("night", "Gece", "夜", true, [0x111110, 0x191917, 0xF1EEE8, 0xB3AEA4, 0x3B3934, 0x0D1220, 0x262A36, 0xE9E3D3, 0x2C3040, 0x1E2130, 0x121420, 0xD9DCE6], accents: nightAccents),
    pal("sakura", "Sakura", "桜", false, [0xF7ECEC, 0xFDF7F6, 0x2A1A1E, 0x664D53, 0xD6B9BB, 0xF3CFD6, 0xFBF1F1, 0xE58EA4, 0xDDBCC4, 0xB48E98, 0x76545E, 0xFFF7F8], fixed: 0xB03A5B),
    pal("matcha", "Matcha", "茶", false, [0xEEF0E2, 0xF8F9F0, 0x1D2415, 0x535B44, 0xC2C9A6, 0xDCE4C4, 0xF3F5EA, 0xC9B85E, 0xBCC79E, 0x8E9B6C, 0x56613E, 0xF8F9F0], fixed: 0x4F6B1E),
    pal("aizome", "Aizome", "藍", true, [0x14213A, 0x1A2842, 0xEEF0F6, 0xB2BBCE, 0x3A4C70, 0x0E1830, 0x2A3E66, 0xE8A15B, 0x2E4372, 0x22355C, 0x16243F, 0xD7DFEE], fixed: 0xE8A15B),
    pal("sumi", "Sumi", "墨", true, [0x161514, 0x1C1B19, 0xEDE8DF, 0xADA69A, 0x45423D, 0x1F1D1B, 0x3A3632, 0xE8604F, 0x4A4640, 0x33302C, 0x1E1C1A, 0xE6E1D8], fixed: 0xE8604F),
    pal("momiji", "Momiji", "紅", false, [0xF6E7DC, 0xFDF6F0, 0x2A1710, 0x664839, 0xD4B7A2, 0xF1CDB3, 0xFAF0E7, 0xD9572E, 0xDDB79C, 0xB4836A, 0x6E3E2E, 0xFDF6F0], fixed: 0xA3261E),
]

func paletteById(_ id: String) -> Palette { themes.first { $0.id == id } ?? themes[1] }

struct Theme {
    let p: Palette
    let accentIndex: Int

    var accent: Color {
        if let f = p.fixedAccent { return f }
        if p.accents.isEmpty { return .accentColor }
        return p.accents[min(max(accentIndex, 0), p.accents.count - 1)].color
    }
    var ink: Color { p.ink }
    var muted: Color { p.muted }
    var paper: Color { p.paper }
    var line: Color { p.line }
    /// Cam üzerinde seçili öğe dolgusu.
    var sel: Color { p.dark ? Color.white.opacity(0.13) : Color.white.opacity(0.6) }
    var ok: Color { p.dark ? Color(hex: 0x5FBF8A) : Color(hex: 0x2E7D4F) }
    var bad: Color { p.dark ? Color(hex: 0xFF8A7A) : Color(hex: 0xB3261E) }
    var warn: Color { p.dark ? Color(hex: 0xE8C25A) : Color(hex: 0x8A5A00) }
}

extension Font {
    /// Büyük kanji ve Japonca cümleler (Klee One).
    static func kanji(_ size: CGFloat, bold: Bool = true) -> Font { .custom(bold ? "KleeOne-SemiBold" : "KleeOne-Regular", fixedSize: size) }
    /// Okunuşlar, furigana (BIZ UDPGothic).
    static func kana(_ size: CGFloat, bold: Bool = false) -> Font { .custom(bold ? "BIZUDPGothic-Bold" : "BIZUDPGothic-Regular", fixedSize: size) }
    /// Süs amaçlı Japonca etiketler (Noto Serif JP).
    static func mincho(_ size: CGFloat) -> Font { .custom("NotoSerifJP-SemiBold", fixedSize: size) }
    static func kicker() -> Font { .system(size: 12, weight: .semibold, design: .monospaced) }
    static func title(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold, design: .default) }
}
