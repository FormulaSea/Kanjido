import Foundation
import CoreGraphics

struct Kanji: Codable, Hashable {
    let c: String
    let lv: Int
    let st: Int
    let fr: Int
    let on: [String]
    let kun: [String]
    let en: [String]
    let tr: String?
    /// Elle seçilmiş ana okunuş (content/primary-readings.json).
    let rd: String?

    var meaning: String { tr ?? en.joined(separator: ", ").lowercased() }
    var shortMeaning: String { meaning.components(separatedBy: ",").first ?? meaning }
}

struct Word: Codable, Hashable {
    let id: Int
    let w: String
    let r: String
    let tr: String
    let lv: Int
    let k: [String]
}

struct Segment: Codable, Hashable {
    let t: String
    let r: String?
}

struct Sentence: Codable, Hashable {
    let id: Int
    let s: [Segment]
    let tr: String
    let lv: Int
    let k: [String]
    var plain: String { s.map(\.t).joined() }
}

private struct StrokeRaw: Codable {
    let p: [String]
    let n: [[Double]]
}

struct LevelInfo: Hashable {
    let lv: Int
    let name: String
}

let levels = [LevelInfo(lv: 5, name: "Başlangıç"), LevelInfo(lv: 4, name: "Temel"), LevelInfo(lv: 3, name: "Orta"), LevelInfo(lv: 2, name: "Orta-üst"), LevelInfo(lv: 1, name: "İleri")]

func levelName(_ lv: Int) -> String { levels.first { $0.lv == lv }?.name ?? "" }

func isKanji(_ ch: Character) -> Bool {
    guard let v = ch.unicodeScalars.first?.value else { return false }
    return (v >= 0x4e00 && v <= 0x9fff) || (v >= 0x3400 && v <= 0x4dbf)
}

func kanjiChars(_ s: String) -> [String] { s.filter(isKanji).map { String($0) } }

func toHiragana(_ s: String) -> String {
    var out = String.UnicodeScalarView()
    for u in s.unicodeScalars {
        if u.value >= 0x30a1 && u.value <= 0x30f6, let h = Unicode.Scalar(u.value - 0x60) {
            out.append(h)
        } else {
            out.append(u)
        }
    }
    return String(out)
}

/// Uygulamaya gömülü tüm içerik.
enum Db {
    static var kanji: [Kanji] = []
    static var words: [Word] = []
    static var sentences: [Sentence] = []
    private static var wordIndex: [String: [Word]] = [:]
    private static var sentenceIndex: [String: [Sentence]] = [:]
    private static var byChar: [String: Kanji] = [:]
    private static var byLevel: [Int: [Kanji]] = [:]
    private static var strokesRaw: [String: StrokeRaw] = [:]
    private static var elementsMap: [String: [String]] = [:]
    private static var shapeCache: [String: [StrokeShape]] = [:]

    private static func read<T: Decodable>(_ name: String, _ type: T.Type) -> T? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    static func load() {
        kanji = read("kanji", [Kanji].self) ?? []
        byChar = Dictionary(kanji.map { ($0.c, $0) }, uniquingKeysWith: { a, _ in a })
        byLevel = Dictionary(grouping: kanji, by: \.lv)
        strokesRaw = read("strokes", [String: StrokeRaw].self) ?? [:]
        elementsMap = read("elements", [String: [String]].self) ?? [:]
        words = read("words", [Word].self) ?? []
        sentences = read("sentences", [Sentence].self) ?? []
        buildIndexes()
    }

    static func get(_ c: String) -> Kanji? { byChar[c] }
    static func ofLevel(_ lv: Int) -> [Kanji] { byLevel[lv] ?? [] }
    static func hasStrokes(_ c: String) -> Bool { strokesRaw[c] != nil }
    static func elements(_ c: String) -> [String] { elementsMap[c] ?? [] }
    static func sentencesFor(_ c: String) -> [Sentence] { sentenceIndex[c] ?? [] }

    static func numbers(_ c: String) -> [CGPoint] {
        (strokesRaw[c]?.n ?? []).map { CGPoint(x: $0.first ?? 0, y: $0.count > 1 ? $0[1] : 0) }
    }

    /// KanjiVG çizgileri (109×109 koordinat).
    static func shapes(_ c: String) -> [StrokeShape] {
        if let s = shapeCache[c] { return s }
        let s = (strokesRaw[c]?.p ?? []).map(parseSvgPath)
        shapeCache[c] = s
        return s
    }

    /// Kanjinin kelimeleri: önce kendisi, sonra onunla başlayanlar, kısadan uzuna.
    static func wordsFor(_ c: String) -> [Word] { wordIndex[c] ?? [] }

    /// Dizinler bir kez kurulur. Kanjinin seviyesinden zor kelime ve cümleler gösterilmez.
    private static func buildIndexes() {
        var wi: [String: [Word]] = [:]
        for w in words {
            for c in Set(w.k) where w.lv >= (byChar[c]?.lv ?? 5) { wi[c, default: []].append(w) }
        }
        for (c, list) in wi {
            func rank(_ w: Word) -> Int { w.w == c ? 0 : (w.w.hasPrefix(c) ? 1 : 2) }
            wi[c] = list.sorted { a, b in
                let ra = rank(a), rb = rank(b)
                if ra != rb { return ra < rb }
                return a.w.count != b.w.count ? a.w.count < b.w.count : a.id < b.id
            }
        }
        wordIndex = wi
        var si: [String: [Sentence]] = [:]
        for s in sentences {
            for c in Set(s.k) where s.lv >= (byChar[c]?.lv ?? 5) { si[c, default: []].append(s) }
        }
        sentenceIndex = si
    }

    /// Okunuşun yalın hiragana biçimleri.
    static func readingKeys(_ k: Kanji) -> [String] {
        k.on.map(toHiragana) + k.kun.map { $0.replacingOccurrences(of: "-", with: "") }
    }

    static func cleanReading(_ r: String) -> String {
        r.replacingOccurrences(of: "-", with: "").replacingOccurrences(of: ".", with: "")
    }

    /// Kanjinin en temel okunuşu: tek başına kelimesi, yoksa kun, yoksa on.
    static func primaryReading(_ k: Kanji) -> String {
        if let rd = k.rd { return rd }
        if let solo = words.first(where: { $0.w == k.c }) { return solo.r }
        if let kun = k.kun.first(where: { !$0.hasPrefix("-") && !$0.hasSuffix("-") }) { return cleanReading(kun) }
        if let on = k.on.first { return toHiragana(on) }
        return k.c
    }
}
