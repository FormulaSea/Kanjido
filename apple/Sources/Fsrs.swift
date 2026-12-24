import Foundation

enum CardState: Int, Codable { case learning, review, relearning }

enum Mark: Int, Codable { case good, hard, again }

/// FSRS-4.5 temel formülleriyle sadeleştirilmiş aralıklı tekrar kartı.
struct SrsCard: Codable, Hashable {
    var due: Date
    var stability: Double = 0
    var difficulty: Double = 0
    var reps: Int = 0
    var lapses: Int = 0
    var state: CardState = .learning
    var lastReview: Date? = nil
    // Aşağıdakiler isteğe bağlı: eski kayıtlarda yoklar ve kayıt yine açılmalı (bkz. Mastery).
    /// Kaç farklı günde hatırlandığı ve sonuncusu.
    var okDays: Int? = nil
    var okDay: String? = nil
    /// Elle "biliyorum": 1 zaten destedeydi, 2 kartı bu işaret oluşturdu.
    var marked: Int? = nil
}

enum Fsrs {
    static let w: [Double] = [0.4872, 1.4003, 3.7145, 13.8206, 5.1618, 1.2298, 0.8975, 0.031, 1.6474, 0.1367, 1.0461, 2.1072, 0.0793, 0.3246, 1.587, 0.2272, 2.8755]
    static let decay = -0.5
    static let factor = 19.0 / 81.0
    static let retention = 0.9
    static let maxDays = 3650

    private static func grade(_ m: Mark) -> Int {
        switch m {
        case .again: return 1
        case .hard: return 2
        case .good: return 3
        }
    }

    private static func d0(_ g: Int) -> Double { min(10, max(1, w[4] - Double(g - 3) * w[5])) }

    private static func retrievability(_ elapsedDays: Double, _ s: Double) -> Double { pow(1 + factor * elapsedDays / s, decay) }

    private static func interval(_ s: Double) -> Int {
        let i = s / factor * (pow(retention, 1 / decay) - 1)
        return min(maxDays, max(1, Int(i.rounded())))
    }

    /// Kartı işaretler ve yeni durumunu döndürür.
    static func next(_ card: SrsCard, _ mark: Mark, _ now: Date) -> SrsCard {
        var c = card
        let g = grade(mark)
        let elapsed = c.lastReview.map { now.timeIntervalSince($0) / 86400 } ?? 0

        let first = c.reps == 0
        if first {
            c.stability = w[g - 1]
            c.difficulty = d0(g)
        } else {
            let r = retrievability(max(elapsed, 0), max(c.stability, 0.01))
            let dNew = c.difficulty - w[6] * Double(g - 3)
            c.difficulty = min(10, max(1, w[7] * d0(4) + (1 - w[7]) * dNew))
            if g == 1 {
                c.stability = w[11] * pow(c.difficulty, -w[12]) * (pow(c.stability + 1, w[13]) - 1) * exp(w[14] * (1 - r))
            } else {
                let hard = g == 2 ? w[15] : 1.0
                c.stability = c.stability * (exp(w[8]) * (11 - c.difficulty) * pow(c.stability, -w[9]) * (exp(w[10] * (1 - r)) - 1) * hard + 1)
            }
        }
        c.reps += 1
        c.lastReview = now

        if g == 1 {
            if c.state == .review { c.lapses += 1 }
            c.state = c.state == .review ? .relearning : .learning
            c.due = now.addingTimeInterval(c.state == .relearning ? 600 : 60)
        } else if g == 2 && c.state != .review {
            c.due = now.addingTimeInterval(360)
        } else {
            c.state = .review
            c.due = now.addingTimeInterval(Double(first ? 1 : interval(c.stability)) * 86400) // ilk dersten sonra ertesi gün yeniden sorulur
        }
        return c
    }

    static func formatWait(_ card: SrsCard?, _ mark: Mark, _ now: Date) -> String {
        let n = next(card ?? SrsCard(due: now), mark, now)
        let mins = max(1, Int(n.due.timeIntervalSince(now) / 60))
        if mins < 60 { return "\(mins) dk" }
        let hours = Int((Double(mins) / 60).rounded())
        if hours < 24 { return "\(hours) sa" }
        let days = Int((Double(hours) / 24).rounded())
        if days < 31 { return "\(days) gün" }
        return "\(Int((Double(days) / 30).rounded())) ay"
    }
}
