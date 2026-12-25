import Foundation
import SwiftUI

enum SessionStep: Int, Codable, Comparable {
    case learn, write, review, quiz, done
    static func < (a: SessionStep, b: SessionStep) -> Bool { a.rawValue < b.rawValue }
}

func dayKey(_ d: Date) -> String {
    let c = Calendar.current.dateComponents([.year, .month, .day], from: d)
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
}

/// Günlük ders oturumu: hangi gün, hangi yeni kanjiler, hangi adımda.
struct SessionData: Codable, Hashable {
    var date: String
    var kanji: [String]
    var step: SessionStep
    var note: String? = nil
}

struct AvatarChoice: Codable, Hashable {
    var kind = "fuji"
    var kanji = "道"
    var tint = "shu"
}

struct Saved: Codable {
    var name = ""
    var themeId = "ivory"
    var accent = 0
    var dailyNew = 5
    var furigana = true
    var level = 5
    var autoSpeak = true
    var speechRate = 1 // 0 çok yavaş, 1 yavaş, 2 normal
    var penSize = 1 // 0 ince, 1 orta, 2 kalın
    var avatar = AvatarChoice()
    var background = "mountain"
    var hideLearned = false
    var gridTile: Double = 68
    /// Seviye karelerindeki okunuş: 0 kapalı, 1 hiragana, 2 romaji.
    var gridReading: Int = 1
    var cards: [String: SrsCard] = [:]
    var writing: [String: SrsCard] = [:]
    var recent: [Int] = []
    var days: [String: Int] = [:]
    var session: SessionData? = nil

    enum CodingKeys: String, CodingKey {
        case name, themeId, accent, dailyNew, furigana, level, autoSpeak, speechRate, penSize, avatar, background, hideLearned, gridTile, gridReading, cards, writing, recent, days, session
    }

    init() {}

    /// Eksik alanlar varsayılanla doldurulur: yeni sürüm eski kaydı silmez.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? name
        themeId = try c.decodeIfPresent(String.self, forKey: .themeId) ?? themeId
        accent = try c.decodeIfPresent(Int.self, forKey: .accent) ?? accent
        dailyNew = try c.decodeIfPresent(Int.self, forKey: .dailyNew) ?? dailyNew
        furigana = try c.decodeIfPresent(Bool.self, forKey: .furigana) ?? furigana
        level = try c.decodeIfPresent(Int.self, forKey: .level) ?? level
        autoSpeak = try c.decodeIfPresent(Bool.self, forKey: .autoSpeak) ?? autoSpeak
        speechRate = try c.decodeIfPresent(Int.self, forKey: .speechRate) ?? speechRate
        penSize = try c.decodeIfPresent(Int.self, forKey: .penSize) ?? penSize
        avatar = (try? c.decodeIfPresent(AvatarChoice.self, forKey: .avatar)) ?? avatar
        background = try c.decodeIfPresent(String.self, forKey: .background) ?? background
        hideLearned = try c.decodeIfPresent(Bool.self, forKey: .hideLearned) ?? hideLearned
        gridTile = try c.decodeIfPresent(Double.self, forKey: .gridTile) ?? gridTile
        gridReading = try c.decodeIfPresent(Int.self, forKey: .gridReading) ?? gridReading
        cards = (try? c.decodeIfPresent([String: SrsCard].self, forKey: .cards)) ?? cards
        writing = (try? c.decodeIfPresent([String: SrsCard].self, forKey: .writing)) ?? writing
        recent = (try? c.decodeIfPresent([Int].self, forKey: .recent)) ?? recent
        days = (try? c.decodeIfPresent([String: Int].self, forKey: .days)) ?? days
        session = try? c.decodeIfPresent(SessionData.self, forKey: .session)
    }
}

struct WriteItem: Identifiable, Hashable {
    let c: String
    let reason: WriteReason?
    var id: String { c }
}

/// Uygulamanın tüm kalıcı durumu.
final class Store: ObservableObject {
    private static let key = "kanjido.v2"

    @Published var s: Saved {
        didSet {
            save()
            Speech.rateIndex = s.speechRate
        }
    }

    private let ephemeral: Bool

    init() {
        ephemeral = Demo.on
        if Demo.on {
            s = Demo.seed()
        } else if let data = UserDefaults.standard.data(forKey: Store.key), let v = try? JSONDecoder().decode(Saved.self, from: data) {
            s = v
        } else {
            s = Saved()
        }
        Speech.rateIndex = s.speechRate
    }

    private func save() {
        if ephemeral { return }
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: Store.key) }
    }

    var onboarded: Bool { !s.name.isEmpty }
    var known: Set<String> { Set(s.cards.keys) }
    var theme: Theme { Theme(p: paletteById(s.themeId), accentIndex: s.accent) }

    // ---------- İlerleme ----------
    func status(_ c: String) -> KanjiStatus {
        Mastery.of(s.cards[c], s.writing[c])
    }

    /// "Bunu biliyorum" işaretini koyar ya da kaldırır (Seviyeler, kanji detayı, ders).
    func setKnown(_ chars: [String], _ known: Bool) {
        var x = s
        let now = Date()
        for c in chars {
            let card = x.cards[c]
            if known {
                if !Mastery.of(card, x.writing[c]).isKnown { x.cards[c] = Mastery.mark(card, c, now) }
            } else if card?.marked == 2 {
                x.cards[c] = nil // işaretten önceki hâli: hiç çalışılmamış
            } else if var card, card.marked != nil {
                card.marked = nil
                card.due = now
                x.cards[c] = card
            }
        }
        s = x
    }

    /// Derste "Zaten biliyorum": kanjiyi işaretler, yerine sıradaki yeni kanjiyi koyar.
    @discardableResult
    func skipInSession(_ c: String) -> SessionData? {
        guard var ses = s.session, let i = ses.kanji.firstIndex(of: c) else { return s.session }
        if let next = Planner.nextNew(known.union(ses.kanji), s.level, 1).first {
            ses.kanji[i] = next
        } else {
            ses.kanji.remove(at: i)
        }
        s.session = ses
        setKnown([c], true)
        return ses
    }

    func dueChars(_ now: Date = Date()) -> [String] {
        s.cards.filter { $0.value.due <= now }.sorted { $0.value.due < $1.value.due }.map(\.key)
    }

    /// Bilinen (elle işaretlenenler dahil) kanji sayısı.
    func knownIn(_ lv: Int) -> Int { Db.ofLevel(lv).filter { status($0.c).isKnown }.count }

    /// Çalışılmaya başlanmış ama henüz bilinmeyenler.
    func learningIn(_ lv: Int) -> Int { Db.ofLevel(lv).filter { s.cards[$0.c] != nil && !status($0.c).isKnown }.count }

    func introduce(_ chars: [String]) {
        var x = s
        for c in chars where x.cards[c] == nil { x.cards[c] = SrsCard(due: Date()) }
        s = x
    }

    func review(_ c: String, _ mark: Mark) {
        var x = s
        let now = Date()
        var old = x.cards[c] ?? SrsCard(due: now)
        old.okDays = Mastery.okDays(old) // eski kayıt: tahmin, kart değişmeden önce sabitlenir
        if mark == .again { Mastery.miss(&old) }
        var card = Fsrs.next(old, mark, now)
        if mark == .good { Mastery.success(&card, dayKey(now)) }
        x.cards[c] = card
        x.recent.append(mark.rawValue)
        if x.recent.count > 40 { x.recent.removeFirst() }
        bump(&x)
        s = x
    }

    /// Testte doğru: bugün hatırlandı sayılır (aralık değişmez).
    func strong(_ chars: [String]) {
        var x = s
        for c in chars {
            if var card = x.cards[c] {
                Mastery.success(&card, dayKey(Date()))
                x.cards[c] = card
            }
        }
        s = x
    }

    /// Testte yanlış: kart hemen tekrar destesine döner, ustalık bir basamak iner.
    func weak(_ chars: [String]) {
        var x = s
        let now = Date()
        for c in chars {
            if var card = x.cards[c] {
                Mastery.miss(&card)
                card.due = min(card.due, now)
                x.cards[c] = card
            }
        }
        s = x
    }

    /// Yazma sonucu: kılavuzla yazmak "emin değilim" (kısa aralık),
    /// serbest ve hatasız yazmak "bildim". Fazla hata ya da ipucu "bilemedim".
    func recordWriting(_ c: String, mistakes: Int, guided: Bool) {
        var x = s
        let now = Date()
        let mark: Mark = mistakes > 2 ? .again : ((guided || mistakes > 0) ? .hard : .good)
        x.writing[c] = Fsrs.next(x.writing[c] ?? SrsCard(due: now), mark, now)
        bump(&x)
        s = x
    }

    /// Yazılış sekmesinin sırası ve her kanjinin neden orada olduğu.
    func writingQueue(max: Int = 8) -> [WriteItem] {
        let now = Date()
        let today = dayKey(now)
        var out: [WriteItem] = []
        var seen = Set<String>()
        func add(_ c: String, _ r: WriteReason) {
            if out.count >= max || seen.contains(c) || !Db.hasStrokes(c) { return }
            seen.insert(c)
            out.append(WriteItem(c: c, reason: r))
        }
        func writtenToday(_ c: String) -> Bool {
            guard let w = s.writing[c]?.lastReview else { return false }
            return dayKey(w) == today
        }
        if let ses = s.session, ses.date == today {
            for c in ses.kanji where !writtenToday(c) { add(c, .today) }
        }
        for e in s.writing.filter({ $0.value.due <= now }).sorted(by: { $0.value.due < $1.value.due }) { add(e.key, .due) }
        if out.count < 4 {
            for c in s.cards.keys.sorted() where s.writing[c] == nil && s.cards[c]?.marked == nil { add(c, .unwritten) }
        }
        if out.isEmpty {
            for c in Planner.nextNew(known, s.level, 3) { add(c, .next) }
        }
        return out
    }

    func touchDay() {
        var x = s
        bump(&x)
        s = x
    }

    private func bump(_ x: inout Saved) {
        let k = dayKey(Date())
        x.days[k] = (x.days[k] ?? 0) + 1
    }

    var streak: Int {
        var n = 0
        var d = Date()
        let cal = Calendar.current
        if s.days[dayKey(d)] == nil { d = cal.date(byAdding: .day, value: -1, to: d) ?? d }
        while s.days[dayKey(d)] != nil && n < 5000 {
            n += 1
            d = cal.date(byAdding: .day, value: -1, to: d) ?? d
        }
        return n
    }

    // ---------- Günlük ders ----------
    var todaysSession: SessionData? {
        if let cur = s.session, cur.date == dayKey(Date()) { return cur }
        return nil
    }

    /// Bugünün oturumunu döndürür; yoksa yeni kanjileri seçip başlatır.
    @discardableResult
    func startSession() -> SessionData {
        if let cur = todaysSession { return cur }
        let (n, note) = Planner.newCountToday(dailyNew: s.dailyNew, due: dueChars().count, recent: s.recent)
        let fresh = Planner.nextNew(known, s.level, n)
        var x = s
        // Seviye bittiyse bir sonrakine geç.
        let lvs = fresh.compactMap { Db.get($0)?.lv }
        if let first = lvs.first, lvs.allSatisfy({ $0 < x.level }) { x.level = first }
        let ses = SessionData(date: dayKey(Date()), kanji: fresh, step: fresh.isEmpty ? .review : .learn, note: note)
        x.session = ses
        s = x
        return ses
    }

    func setStep(_ step: SessionStep) {
        guard var ses = s.session else { return }
        ses.step = step
        s.session = ses
    }

    /// Bugünkü dersi bitirdikten sonra birkaç kanji daha.
    func extraSession(_ n: Int) -> SessionData {
        let more = Planner.nextNew(known, s.level, n)
        let ses = SessionData(date: dayKey(Date()), kanji: more, step: more.isEmpty ? .done : .learn)
        s.session = ses
        return ses
    }
}

struct CharID: Identifiable, Hashable {
    let id: String
}

enum Tab: Int, CaseIterable {
    case today, levels, review, write
    var title: String {
        switch self {
        case .today: return "Bugün"
        case .levels: return "Seviyeler"
        case .review: return "Tekrar"
        case .write: return "Yazılış"
        }
    }
    var jp: String {
        switch self {
        case .today: return "今日"
        case .levels: return "級"
        case .review: return "復"
        case .write: return "書"
        }
    }
    var icon: String {
        switch self {
        case .today: return "house"
        case .levels: return "square.stack.3d.up"
        case .review: return "repeat"
        case .write: return "pencil.tip"
        }
    }
}

/// Gezinme durumu.
final class Nav: ObservableObject {
    @Published var tab: Tab = .today {
        willSet { forward = Nav.order(newValue) >= Nav.order(tab) }
    }
    /// Sekme geçişinin yönü (çubuktaki sıraya göre).
    private(set) var forward = true
    private static func order(_ t: Tab) -> Int { Tab.allCases.firstIndex(of: t) ?? 0 }
    @Published var detail: CharID? = nil
    @Published var showSession = false
    @Published var showProfile = false
    @Published var showLookup = false
    @Published var writeChars: [String]? = nil

    init() {
        guard Demo.on else { return }
        switch Demo.value("-tab") {
        case "levels": tab = .levels
        case "review": tab = .review
        case "write": tab = .write
        default: tab = .today
        }
        if let c = Demo.value("-detail") { detail = CharID(id: c) }
        showSession = Demo.has("-session")
        showProfile = Demo.has("-profile")
        showLookup = Demo.has("-lookup")
    }
}
