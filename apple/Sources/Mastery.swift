import Foundation

/// Bir kanjinin ustalık aşaması. Tek ders yetmez: farklı günlerde hatırlamak gerekir.
enum KanjiStatus: Int, CaseIterable {
    case fresh, learning, firm, known, master

    var label: String {
        switch self {
        case .fresh: return "Yeni"
        case .learning: return "Öğreniliyor"
        case .firm: return "Pekişiyor"
        case .known: return "Biliniyor"
        case .master: return "Usta"
        }
    }
    var isKnown: Bool { rawValue >= KanjiStatus.known.rawValue }
}

/// Ustalık kuralları (Android'deki mastery.dart ile aynı).
///
/// Başarı günü (`okDays`): o gün tekrarda "Bildim" ya da testte doğru cevap.
/// Aynı gün kaç kez bilinirse bilinsin bir gün sayılır.
enum Mastery {
    static let firmDays = 2, knownDays = 3, masterDays = 5
    static let knownStability = 7.0, masterStability = 45.0

    static func of(_ card: SrsCard?, _ writing: SrsCard?) -> KanjiStatus {
        guard let card else { return .fresh }
        let solid = card.state == .review
        let days = okDays(card)
        if solid && days >= masterDays && card.stability >= masterStability && writing?.state == .review { return .master }
        if card.marked != nil { return .known }
        if solid && days >= knownDays && card.stability >= knownStability { return .known }
        if solid && days >= firmDays { return .firm }
        return .learning
    }

    /// Eski kayıtlarda gün sayısı yok: aralığın büyüklüğünden tahmin edilir.
    static func okDays(_ c: SrsCard) -> Int {
        if let n = c.okDays { return n }
        if c.state != .review { return 0 }
        return c.stability >= 21 ? 3 : (c.stability >= 7 ? 2 : 1)
    }

    static func success(_ c: inout SrsCard, _ today: String) {
        let n = okDays(c)
        c.okDays = c.okDay == today ? n : n + 1
        c.okDay = today
    }

    /// Unutulunca bir basamak geri düşer; "biliyorum" işareti de kalkar.
    static func miss(_ c: inout SrsCard) {
        c.okDays = max(0, min(okDays(c), knownDays) - 1)
        if c.marked != nil {
            c.marked = nil
            c.okDays = 0
            c.stability = min(c.stability, 3)
        }
    }

    /// Elle "biliyorum": derslerde sorulmaz, 2–5 hafta sonra bir kez yoklanır.
    /// Yoklama günleri kanjiye göre dağıtılır ki toplu işaretleme aynı güne yığılmasın.
    static func mark(_ old: SrsCard?, _ char: String, _ now: Date) -> SrsCard {
        var c = old ?? SrsCard(due: now, stability: 30, difficulty: 5, reps: 1, state: .review, lastReview: now, okDays: 0)
        c.marked = old == nil ? 2 : 1
        let spread = Int(char.unicodeScalars.first?.value ?? 0) % 21
        c.due = max(c.due, now.addingTimeInterval(Double(14 + spread) * 86400))
        return c
    }

    /// Sıradaki aşama için ne gerektiği.
    static func hint(_ card: SrsCard?, _ writing: SrsCard?) -> String {
        guard let card else { return "Henüz çalışılmadı." }
        let st = of(card, writing)
        let days = okDays(card)
        if st == .master { return "Uzun aralıklarla hatırlıyor ve ezbere yazıyorsun." }
        if card.marked != nil { return "Bildiğini sen işaretledin. Birkaç hafta sonra bir kez sorulacak." }
        if st == .known {
            var need: [String] = []
            if days < masterDays { need.append("\(masterDays - days) farklı günde daha hatırla") }
            if card.stability < masterStability { need.append("uzun aralıklı tekrarları geç") }
            if writing?.state != .review { need.append("kılavuzsuz, hatasız yaz") }
            return "Usta için: " + need.joined(separator: ", ") + "."
        }
        if days < knownDays { return "Biliniyor için: \(knownDays - days) farklı günde daha hatırla." }
        return "Biliniyor için: sıradaki tekrarı da geç."
    }
}
