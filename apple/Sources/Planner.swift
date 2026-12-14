import Foundation

enum WriteReason: String {
    case today = "Bugün", due = "Tekrar", unwritten = "Yazılmadı", next = "Sıradaki"
}

/// Öğrenme planı: hangi yeni kanji, ne kadar.
enum Planner {
    /// Kanjiyi oluşturan ve henüz bilinmeyen, aynı ya da daha kolay seviyedeki parçalar.
    static func missingParts(_ k: Kanji, _ known: Set<String>) -> Int {
        Db.elements(k.c).filter { e in
            if e == k.c || known.contains(e) { return false }
            guard let p = Db.get(e) else { return false }
            return p.lv >= k.lv
        }.count
    }

    /// Öğretim sırası puanı (düşük = önce): sıklık, çizgi sayısı, bilinenlerle kelime/cümle kurabilme.
    static func score(_ k: Kanji, _ known: Set<String>) -> Double {
        let word = Db.words.contains { w in w.k.contains(k.c) && w.k.allSatisfy { $0 == k.c || known.contains($0) } }
        let sentence = Db.sentences.contains { s in s.k.contains(k.c) && s.k.allSatisfy { $0 == k.c || known.contains($0) } }
        return Double(k.fr) + Double(k.st) * 8 - (word ? 120 : 0) - (sentence ? 80 : 0)
    }

    /// Sıradaki `n` yeni kanji. Seviye bittiyse bir üst seviyeye geçer.
    static func nextNew(_ known: Set<String>, _ level: Int, _ n: Int) -> [String] {
        var out: [String] = []
        var k = known
        var lv = level
        while out.count < n && lv >= 1 {
            let pool = Db.ofLevel(lv).filter { !k.contains($0.c) }
            if pool.isEmpty { lv -= 1; continue }
            var best: Kanji? = nil
            var bestParts = Int.max
            var bestScore = Double.infinity
            for x in pool {
                let parts = missingParts(x, k)
                if parts > bestParts { continue }
                let s = score(x, k)
                if parts < bestParts || s < bestScore {
                    bestParts = parts
                    bestScore = s
                    best = x
                }
            }
            guard let b = best else { break }
            out.append(b.c)
            k.insert(b.c)
        }
        return out
    }

    /// Bugün kaç yeni kanji: birikmiş tekrar ve son doğruluk oranına göre ayarlanır.
    static func newCountToday(dailyNew: Int, due: Int, recent: [Int]) -> (Int, String?) {
        var n = dailyNew
        var note: String? = nil
        let stop = max(40, dailyNew * 8), slow = max(20, dailyNew * 4)
        if due >= stop {
            n = 0
            note = "\(due) tekrar birikmiş: bugün yeni kanji yok, önce tekrar."
        } else if due >= slow {
            n = (dailyNew + 1) / 2
            note = "\(due) tekrar birikmiş: yeni kanji \(n) ile sınırlandı."
        }
        if recent.count >= 15 && n > 1 {
            let miss = Double(recent.filter { $0 == Mark.again.rawValue }.count) / Double(recent.count)
            if miss > 0.35 {
                n = max(1, n / 2)
                note = "Son tekrarlarda zorlandın (%\(Int((miss * 100).rounded())) bilemedim): yeni kanji \(n) ile sınırlandı."
            }
        }
        return (n, note)
    }
}
