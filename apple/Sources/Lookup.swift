import SwiftUI

/// Kelime dizini: Türkçe, kana, kanji ve Latin harfli okunuşla arama
/// (Android'deki lookup.dart ile aynı kurallar).
enum Lookup {
    static let rows = ["あ", "か", "さ", "た", "な", "は", "ま", "や", "ら", "わ"]
    private static let rowChars = ["ぁあぃいぅうぇえぉお", "かがきぎくぐけげこご", "さざしじすずせぜそぞ", "ただちぢっつづてでとど", "なにぬねの",
                                   "はばぱひびぴふぶぷへべぺほぼぽ", "まみむめも", "ゃやゅゆょよ", "らりるれろ", "わをん"]

    static func rowIndex(_ reading: String) -> Int {
        guard let c = reading.first else { return rows.count - 1 }
        return rowChars.firstIndex { $0.contains(c) } ?? rows.count - 1
    }

    private static func table(_ s: String) -> [String: String] {
        let p = s.split(separator: " ").map(String.init)
        var out: [String: String] = [:]
        for i in stride(from: 0, to: p.count - 1, by: 2) { out[p[i]] = p[i + 1] }
        return out
    }

    private static let pairs = table("きゃ kya きゅ kyu きょ kyo ぎゃ gya ぎゅ gyu ぎょ gyo しゃ sha しゅ shu しょ sho じゃ ja じゅ ju じょ jo ちゃ cha ちゅ chu ちょ cho にゃ nya にゅ nyu にょ nyo ひゃ hya ひゅ hyu ひょ hyo びゃ bya びゅ byu びょ byo ぴゃ pya ぴゅ pyu ぴょ pyo みゃ mya みゅ myu みょ myo りゃ rya りゅ ryu りょ ryo")
    private static let single = table("あ a い i う u え e お o か ka き ki く ku け ke こ ko が ga ぎ gi ぐ gu げ ge ご go さ sa し shi す su せ se そ so ざ za じ ji ず zu ぜ ze ぞ zo た ta ち chi つ tsu て te と to だ da ぢ ji づ zu で de ど do な na に ni ぬ nu ね ne の no は ha ひ hi ふ fu へ he ほ ho ば ba び bi ぶ bu べ be ぼ bo ぱ pa ぴ pi ぷ pu ぺ pe ぽ po ま ma み mi む mu め me も mo や ya ゆ yu よ yo ら ra り ri る ru れ re ろ ro わ wa を o ん n ゃ ya ゅ yu ょ yo")

    /// Kana → Latin harfli okunuş (Hepburn; uzun ünlüler kanadaki gibi: とう → tou).
    static func romaji(_ kana: String) -> String {
        let s = Array(toHiragana(kana))
        var out = ""
        var twice = false
        var i = 0
        while i < s.count {
            if s[i] == "っ" { twice = true; i += 1; continue }
            var r = ""
            if i + 1 < s.count, let p = pairs[String(s[i]) + String(s[i + 1])] {
                r = p
                i += 2
            } else {
                r = single[String(s[i])] ?? ""
                i += 1
            }
            if twice, let f = r.first { out += r.hasPrefix("ch") ? "t" : String(f) }
            twice = false
            out += r
        }
        return out
    }

    private static let foldMap: [Unicode.Scalar: Unicode.Scalar] = ["ı": "i", "ş": "s", "ç": "c", "ğ": "g", "ü": "u", "ö": "o", "â": "a", "î": "i", "û": "u", "ō": "o", "ū": "u", "’": "'"]

    /// Büyük/küçük harf, Türkçe işaret ve katakana farkını yok sayar.
    static func fold(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "İ", with: "i").replacingOccurrences(of: "I", with: "i").lowercased()
        var out = String.UnicodeScalarView()
        for u in toHiragana(t).precomposedStringWithCanonicalMapping.unicodeScalars { out.append(u.value < 128 ? u : (foldMap[u] ?? u)) }
        return String(out)
    }

    private static let looseRules: [([UInt8], [UInt8])] = [("si", "shi"), ("tch", "cch"), ("tti", "cchi"), ("ti", "chi"), ("tu", "tsu"), ("ou", "o"), ("oo", "o"), ("uu", "u")]
        .map { (Array($0.0.utf8), Array($0.1.utf8)) }

    /// Yazım farklarını eşitler: toukyou = tōkyō = tokyo, si = shi, matti = matchi.
    /// Binlerce okunuş için çağrılır; bu yüzden bayt dizisi üzerinde çalışır.
    static func loose(_ r: String) -> String {
        var b = r.utf8.filter { $0 != 32 && $0 != 39 && $0 != 45 }
        for (from, to) in looseRules {
            var out: [UInt8] = []
            out.reserveCapacity(b.count + 4)
            var i = 0
            while i < b.count {
                if i + from.count <= b.count && b[i] == from[0] && b[i + 1] == from[1] && (from.count == 2 || b[i + 2] == from[2]) {
                    out.append(contentsOf: to)
                    i += from.count
                } else {
                    out.append(b[i])
                    i += 1
                }
            }
            b = out
        }
        return String(decoding: b, as: UTF8.self)
    }

    /// Arama dizinini önceden kurar ki ilk harfte beklenmesin (arka planda çağrılır).
    static func warm() {
        _ = wordEntries.count
        _ = kanjiEntries.count
    }

    private static var readingCache: [String: (kana: String, latin: String)] = [:]

    /// Karelerde gösterilen ana okunuş.
    static func reading(_ k: Kanji) -> (kana: String, latin: String) {
        if let r = readingCache[k.c] { return r }
        let kana = Db.primaryReading(k)
        let r = (kana: kana, latin: romaji(kana))
        readingCache[k.c] = r
        return r
    }

    /// Bütün kelimeler, satır satır ve okunuş sırasıyla.
    struct Row {
        let row: String
        let words: [Word]
    }

    static let sections: [Row] = {
        let g = Dictionary(grouping: Db.words) { rowIndex($0.r) }
        return rows.indices.compactMap { i -> Row? in
            guard let list = g[i] else { return nil }
            return Row(row: rows[i], words: list.sorted { $0.r != $1.r ? $0.r < $1.r : $0.id < $1.id })
        }
    }()

    struct Entry {
        let index: Int
        let written: String
        let readings: [String]
        let latin: [String]
        let parts: [String]
        let lv: Int

        init(_ index: Int, _ written: String, _ readings: [String], _ meaning: String, _ lv: Int) {
            self.index = index
            self.written = written
            self.readings = readings
            self.lv = lv
            latin = readings.map { Lookup.loose(Lookup.romaji($0)) }
            parts = Lookup.fold(meaning).split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        }

        /// Küçük olan daha iyi; nil eşleşme yok.
        func score(_ q: String, _ lq: String) -> Int? {
            if written == q || readings.contains(q) || parts.contains(q) { return 0 }
            if latin.contains(lq) { return 1 }
            if written.hasPrefix(q) || readings.contains(where: { $0.hasPrefix(q) }) { return 1 }
            if parts.contains(where: { $0.hasPrefix(q) }) { return 2 }
            if written.contains(q) || q.contains(written) { return 3 }
            if lq.count >= 2 && latin.contains(where: { $0.hasPrefix(lq) }) { return 3 }
            if parts.contains(where: { $0.contains(" " + q) || $0.contains("(" + q) }) { return 4 }
            if q.count >= 3 && parts.contains(where: { $0.contains(q) }) { return 5 }
            return nil
        }
    }

    private static let wordEntries: [Entry] = Db.words.enumerated().map { Entry($0.offset, $0.element.w, [$0.element.r], $0.element.tr, $0.element.lv) }
    private static let kanjiEntries: [Entry] = Db.kanji.enumerated().map { i, k -> Entry in
        let readings = (k.on + k.kun).map { toHiragana(Db.cleanReading($0)) }
        let meaning = ([k.meaning] + (k.tr == nil ? [] : k.en)).joined(separator: ", ")
        return Entry(i, k.c, readings, meaning, k.lv)
    }

    static func search(_ query: String) -> (words: [Word], kanji: [Kanji]) {
        let q = fold(query)
        if q.isEmpty { return ([], []) }
        return (run(wordEntries, q).map { Db.words[$0] }, run(kanjiEntries, q).map { Db.kanji[$0] })
    }

    private static func run(_ entries: [Entry], _ q: String) -> [Int] {
        let lq = loose(q)
        var hits: [(score: Int, e: Entry)] = []
        for e in entries {
            if let s = e.score(q, lq) { hits.append((s, e)) }
        }
        hits.sort { a, b in
            if a.score != b.score { return a.score < b.score }
            if a.e.lv != b.e.lv { return a.e.lv > b.e.lv } // kolay seviye önce
            if a.e.written.count != b.e.written.count { return a.e.written.count < b.e.written.count }
            return a.e.index < b.e.index
        }
        return hits.prefix(60).map { $0.e.index }
    }

    private static func isHan(_ c: Character) -> Bool {
        guard let v = c.unicodeScalars.first?.value else { return false }
        return v >= 0x4e00 && v <= 0x9fff
    }

    /// Kelimenin geçtiği bir örnek cümle.
    static func example(_ w: Word) -> Sentence? {
        var stem = w.w
        var tail = ""
        while let c = stem.last, !isHan(c) { tail = String(c) + tail; stem.removeLast() }
        let r = w.r.hasSuffix(tail) ? String(w.r.dropLast(tail.count)) : w.r
        if let s = Db.sentences.first(where: { s in s.s.contains { $0.t == stem && $0.r == r } }) { return s }
        if stem.allSatisfy(isHan) { return nil }
        return Db.sentences.first { $0.plain.contains(stem) }
    }
}

/// Dizin: kelime ve kanji arama; boşken bütün kelimeler あかさたな sırasıyla.
struct LookupView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.dismiss) private var dismiss
    @State private var text = Demo.value("-q") ?? ""
    @State private var row: String? = nil
    @State private var open: Int? = nil
    @State private var detail: CharID? = nil
    @State private var found: (words: [Word], kanji: [Kanji])? = nil

    var body: some View {
        let th = store.theme
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        Color.clear.frame(height: 1).id("top")
                        if query.isEmpty {
                            ForEach(Lookup.sections.filter { row == nil || $0.row == row }, id: \.row) { s in
                                header(s.row, th)
                                ForEach(s.words, id: \.id) { wordRow($0, th) }
                            }
                        } else {
                            results(query, th)
                        }
                    }
                    .padding(.horizontal, 20).padding(.bottom, 28)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.immediately)
                .onChange(of: row) { proxy.scrollTo("top", anchor: .top) }
                .onChange(of: text) { open = nil; proxy.scrollTo("top", anchor: .top) }
            }
            .safeAreaInset(edge: .top, spacing: 0) { if query.isEmpty { indexBar(th) } }
            .background(th.p.bg)
            .navigationTitle("Dizin")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "su, みず, mizu, 水")
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Kapat") { dismiss() } } }
        }
        .foregroundStyle(th.ink)
        .task(id: text) {
            let q = text
            if q.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                found = nil
                await Task.detached(priority: .userInitiated) { Lookup.warm() }.value
                return
            }
            let r = await Task.detached(priority: .userInitiated) { Lookup.search(q) }.value
            if !Task.isCancelled { found = r }
        }
        .sheet(item: $detail) { item in
            KanjiDetailView(char: item.id, onWrite: { dismiss() }).environmentObject(store).environmentObject(nav)
        }
    }

    private func header(_ s: String, _ th: Theme) -> some View {
        Text(s).font(.title(17)).foregroundStyle(th.accent).padding(.top, 16).padding(.bottom, 4).accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private func results(_ query: String, _ th: Theme) -> some View {
        let r = found ?? ([], [])
        if found != nil && r.words.isEmpty && r.kanji.isEmpty {
            Text("\"\(query)\" için sonuç yok.").font(.system(size: 15)).foregroundStyle(th.muted).frame(maxWidth: .infinity).padding(32)
        }
        if !r.words.isEmpty {
            header("Kelimeler", th)
            ForEach(r.words, id: \.id) { wordRow($0, th) }
        }
        if !r.kanji.isEmpty {
            header("Kanjiler", th)
            ForEach(r.kanji, id: \.c) { kanjiRow($0, th) }
        }
    }

    private func indexBar(_ th: Theme) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach([""] + Lookup.rows, id: \.self) { r in
                    let sel = (row ?? "") == r
                    Button { row = r.isEmpty ? nil : r; open = nil } label: {
                        Text(r.isEmpty ? "Tümü" : r).font(.system(size: 15, weight: .medium))
                            .foregroundStyle(sel ? Color.white : th.ink)
                            .padding(.horizontal, 14).frame(height: 40)
                            .background(sel ? th.accent : th.ink.opacity(0.07), in: Capsule())
                    }
                    .buttonStyle(.hit)
                    .accessibilityAddTraits(sel ? .isSelected : [])
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 6)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
        .background(th.p.bg)
    }

    private func wordRow(_ w: Word, _ th: Theme) -> some View {
        let isOpen = open == w.id
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Button { withAnimation(Motion.normal) { open = isOpen ? nil : w.id } } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(w.w).font(.kanji(21))
                            Text("\(w.r) · \(Lookup.romaji(w.r))").font(.kana(12)).foregroundStyle(th.muted)
                        }
                        Spacer(minLength: 0)
                        Text(w.tr).font(.system(size: 15)).multilineTextAlignment(.trailing)
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.hit)
                .accessibilityLabel("\(w.w), \(w.r), \(w.tr)")
                Button { Speech.say(w.r) } label: {
                    Image(systemName: "speaker.wave.2").font(.system(size: 15)).foregroundStyle(th.muted).frame(width: 44, height: 44)
                }
                .buttonStyle(.hit)
                .accessibilityLabel("\(w.r), dinle")
            }
            if isOpen {
                VStack(alignment: .leading, spacing: 10) {
                    if let s = Lookup.example(w) {
                        Ruby(segs: s.s, size: 19)
                        Text(s.tr).font(.system(size: 14, design: .serif)).italic().foregroundStyle(th.muted)
                    }
                    FlowLayout(spacing: 8, lineSpacing: 8) {
                        ForEach(w.k.filter { Db.get($0) != nil }, id: \.self) { c in
                            Button("\(c)  \(Db.get(c)?.shortMeaning ?? "")") { detail = CharID(id: c) }
                                .buttonStyle(GlassButtonStyle(ink: th.ink))
                        }
                    }
                }
                .padding(.bottom, 14)
            }
            Divider()
        }
    }

    private func kanjiRow(_ k: Kanji, _ th: Theme) -> some View {
        let r = Lookup.reading(k)
        return VStack(spacing: 0) {
            Button { detail = CharID(id: k.c) } label: {
                HStack(spacing: 10) {
                    Text(k.c).font(.kanji(28)).frame(width: 40, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(k.meaning).font(.system(size: 15)).lineLimit(2).multilineTextAlignment(.leading)
                        Text("\(r.kana) · \(r.latin)").font(.kana(12)).foregroundStyle(th.muted)
                    }
                    Spacer(minLength: 0)
                    Text("N\(k.lv)").font(.system(size: 12, weight: .medium, design: .monospaced)).foregroundStyle(th.muted)
                    MasteryMark(status: store.status(k.c))
                }
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.hit)
            .accessibilityLabel("\(k.c), \(k.meaning)")
            Divider()
        }
    }
}
