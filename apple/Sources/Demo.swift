import Foundation

/// Ekran görüntüsü testleri için başlatma argümanları (yalnızca CI simülatöründe kullanılır).
enum Demo {
    static let args = ProcessInfo.processInfo.arguments
    static var on: Bool { args.contains("-demo") }
    static func has(_ flag: String) -> Bool { args.contains(flag) }
    static func value(_ flag: String) -> String? {
        guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    /// Birkaç kanjisi öğrenilmiş örnek durum.
    static func seed() -> Saved {
        var s = Saved()
        s.name = "Kerem"
        s.themeId = value("-theme") ?? "ivory"
        s.avatar = AvatarChoice(kind: "fuji", kanji: "道", tint: "shu")
        s.background = value("-bg") ?? "mountain"
        s.hideLearned = has("-hide")
        if let r = value("-reading"), let v = Int(r) { s.gridReading = v }
        if let t = value("-tile"), let v = Double(t) { s.gridTile = v }
        let now = Date()
        let first = Planner.nextNew([], 5, 9)
        for (i, c) in first.enumerated() {
            var card = SrsCard(due: now)
            if i < 5 { card = Fsrs.next(card, .good, now.addingTimeInterval(-86400 * 3)) ; card.due = now.addingTimeInterval(-60) }
            if i < 2 { card.okDays = 3; card.stability = 12 } else if i < 4 { card.okDays = 2 }
            s.cards[c] = card
        }
        for c in Planner.nextNew(Set(s.cards.keys), 5, 6) { s.cards[c] = Mastery.mark(nil, c, now) }
        for d in 0..<7 { s.days[dayKey(now.addingTimeInterval(-86400 * Double(d)))] = 12 }
        return s
    }
}
