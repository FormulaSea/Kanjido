import Foundation

enum QType { case meaning, reading, kanji }

struct QNote: Hashable {
    let c: String
    let reading: String
    let meaning: String
}

struct Question: Identifiable {
    let id = UUID()
    let type: QType
    var sentence: Sentence? = nil
    var target: Int = 0
    let kanji: String
    let options: [String]
    let answer: String
    var reading: String = ""
    var notes: [QNote] = []
}

/// Soru üretici. Başlangıç dostu: sorular yalnızca bilinen kanjilerden,
/// cümleler en az bilinmeyen kanji içerenlerden seçilir.
final class QuizBuilder {
    private var used = Set<String>()

    func build(level: Int, count: Int = 10, focus: [String] = [], known: Set<String> = []) -> [Question] {
        let levelSet = Set(Db.ofLevel(level).map(\.c))
        let known0 = known.union(focus)
        let targets = known0.count >= 4 ? known0 : known0.union(levelSet)
        var out: [Question] = []
        // 1) Bugünün kanjileri için anlam soruları (en kolay).
        for c in focus {
            if out.count >= (count + 1) / 2 { break }
            if let q = meaning(c, targets, levelSet) { out.append(q) }
        }
        // 2) Cümle içinde okunuş ve kanji seçme.
        var n = 0
        while n < count * 4 && out.count < count {
            let q = n % 2 == 0 ? reading(level, focus, known0, targets) : kanjiChoice(level, focus, known0, targets)
            if let q { out.append(q) }
            n += 1
        }
        // 3) Cümle bulunamadıysa diğer bilinen kanjilerden anlam sorusu.
        for c in targets.shuffled() {
            if out.count >= count { break }
            if let q = meaning(c, targets, levelSet) { out.append(q) }
        }
        return out
    }

    private func note(_ k: Kanji) -> QNote {
        QNote(c: k.c, reading: Db.readingKeys(k).prefix(2).joined(separator: "・"), meaning: k.meaning)
    }

    private func meaning(_ c: String, _ targets: Set<String>, _ levelSet: Set<String>) -> Question? {
        guard let k = Db.get(c), !used.contains("m:" + c) else { return nil }
        let pool = targets.count >= 4 ? targets : targets.union(levelSet)
        var picks: [Kanji] = []
        for x in pool.shuffled() {
            guard let o = Db.get(x) else { continue }
            if o.c == c || o.shortMeaning == k.shortMeaning || picks.contains(where: { $0.shortMeaning == o.shortMeaning }) { continue }
            picks.append(o)
            if picks.count == 3 { break }
        }
        guard picks.count == 3 else { return nil }
        used.insert("m:" + c)
        let options = ([k.shortMeaning] + picks.map(\.shortMeaning)).shuffled()
        return Question(type: .meaning, kanji: c, options: options, answer: k.shortMeaning, notes: ([k] + picks).map(note))
    }

    /// Hedef segment dışındaki bilinmeyen kanji sayısı.
    private func unknown(_ s: Sentence, _ target: Int, _ known: Set<String>) -> Int {
        var n = 0
        for (i, seg) in s.s.enumerated() where i != target {
            n += kanjiChars(seg.t).filter { !known.contains($0) }.count
        }
        return n
    }

    /// Uygun (cümle, segment) adayları; en kolay olanlar önce.
    private func candidates(_ level: Int, _ focus: [String], _ known: Set<String>, _ targets: Set<String>, _ shape: (Segment) -> Bool) -> [(Sentence, Int)] {
        var list: [(Sentence, Int, Double)] = []
        for s in Db.sentences where s.lv >= level {
            for (i, seg) in s.s.enumerated() {
                if seg.r == nil || !shape(seg) { continue }
                let ks = kanjiChars(seg.t)
                if ks.isEmpty || !ks.allSatisfy({ targets.contains($0) }) { continue }
                let u = unknown(s, i, known)
                if u > 3 { continue }
                let hits = ks.contains(where: { focus.contains($0) })
                let score = Double(u) * 10 + Double(s.plain.count) / 4 - (hits ? 40 : 0) + Double.random(in: 0..<6)
                list.append((s, i, score))
            }
        }
        list.sort { $0.2 < $1.2 }
        return list.map { ($0.0, $0.1) }
    }

    private func reading(_ level: Int, _ focus: [String], _ known: Set<String>, _ targets: Set<String>) -> Question? {
        let cands = candidates(level, focus, known, targets) { !kanjiChars($0.t).isEmpty }
        for (s, i) in cands {
            let seg = s.s[i]
            guard let answer = seg.r else { continue }
            if used.contains("r:" + seg.t) || used.contains("s:\(s.id)") { continue }
            // Kanjinin kendi okunuşlarının birleşimleri en güçlü çeldiriciler.
            var acc: [String] = [""]
            for ch in seg.t {
                if !isKanji(ch) {
                    acc = acc.map { $0 + String(ch) }
                    continue
                }
                guard let k = Db.get(String(ch)) else { acc = []; break }
                var rs: [String] = []
                for r in Db.readingKeys(k) where !r.isEmpty && r.count <= 4 && !rs.contains(r) {
                    rs.append(r)
                    if rs.count == 4 { break }
                }
                var nextAcc: [String] = []
                for a in acc {
                    for r in rs where nextAcc.count < 40 { nextAcc.append(a + r) }
                }
                acc = nextAcc
            }
            let fromCombos = acc.filter { $0 != answer && abs($0.count - answer.count) <= 2 }.shuffled()
            let fromWords = Db.words.filter { $0.r != answer && abs($0.r.count - answer.count) <= 1 && !kanjiChars($0.w).isEmpty }.map(\.r).shuffled()
            var distractors: [String] = []
            for d in Array(fromCombos.prefix(3)) + fromWords where d != answer && !distractors.contains(d) {
                distractors.append(d)
                if distractors.count == 3 { break }
            }
            guard distractors.count == 3 else { continue }
            used.insert("r:" + seg.t)
            used.insert("s:\(s.id)")
            return Question(type: .reading, sentence: s, target: i, kanji: kanjiChars(seg.t).joined(), options: ([answer] + distractors).shuffled(), answer: answer)
        }
        return nil
    }

    private func kanjiChoice(_ level: Int, _ focus: [String], _ known: Set<String>, _ targets: Set<String>) -> Question? {
        let levelKanji = Db.kanji.filter { $0.lv >= level }
        let knownKanji = levelKanji.filter { known.contains($0.c) }
        let cands = candidates(level, focus, known, targets) { $0.t.count == 1 && $0.t.allSatisfy(isKanji) }
        for (s, i) in cands {
            let seg = s.s[i]
            guard let target = Db.get(seg.t), let reading = seg.r else { continue }
            if used.contains("k:" + seg.t) || used.contains("s:\(s.id)") { continue }
            let els = Db.elements(target.c)
            func homophone(_ k: Kanji) -> Bool {
                k.c != target.c && Db.readingKeys(k).contains { $0 == reading || $0.hasPrefix(reading) }
            }
            func lookalike(_ k: Kanji) -> Bool {
                if k.c == target.c { return false }
                let e2 = Db.elements(k.c)
                return e2.contains(where: { els.contains($0) }) || e2.contains(target.c) || els.contains(k.c)
            }
            var picks: [Kanji] = []
            func add(_ list: [Kanji], _ limit: Int) {
                var n = limit
                for k in list.shuffled() {
                    if picks.count >= 3 || n <= 0 { break }
                    if !picks.contains(k) && k.c != target.c {
                        picks.append(k)
                        n -= 1
                    }
                }
            }
            // Önce bilinen kanjilerden çeldirici.
            add(knownKanji.filter(homophone), 1)
            add(knownKanji.filter(lookalike), 1)
            add(knownKanji, 3)
            add(levelKanji.filter(homophone), 2)
            add(levelKanji.filter(lookalike), 2)
            add(levelKanji, 3)
            guard picks.count == 3 else { continue }
            used.insert("k:" + seg.t)
            used.insert("s:\(s.id)")
            let options = ([target] + picks).shuffled()
            return Question(type: .kanji, sentence: s, target: i, kanji: target.c, options: options.map(\.c), answer: target.c, reading: reading, notes: options.map(note))
        }
        return nil
    }
}
