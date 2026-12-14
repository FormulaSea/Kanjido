import CoreGraphics
import Foundation

/// Bir çizgi: çizim için yol, karşılaştırma için düzleştirilmiş noktalar.
struct StrokeShape {
    let path: CGPath
    let points: [CGPoint]
}

private enum Tok {
    case cmd(Character)
    case num(CGFloat)
}

private func tokenize(_ d: String) -> [Tok] {
    var out: [Tok] = []
    var buf = ""
    func flush() {
        if !buf.isEmpty, let v = Double(buf) { out.append(.num(CGFloat(v))) }
        buf = ""
    }
    var prev: Character = " "
    for ch in d {
        if ch.isNumber {
            buf.append(ch)
        } else if ch == "." {
            if buf.contains(".") && !buf.lowercased().contains("e") { flush() }
            buf.append(ch)
        } else if ch == "-" || ch == "+" {
            if prev == "e" || prev == "E" { buf.append(ch) } else { flush(); if ch == "-" { buf.append(ch) } }
        } else if (ch == "e" || ch == "E") && !buf.isEmpty {
            buf.append(ch)
        } else if ch.isLetter {
            flush()
            out.append(.cmd(ch))
        } else {
            flush()
        }
        prev = ch
    }
    flush()
    return out
}

/// SVG `d` yolunu çevirir (M L H V C S Q T Z; büyük/küçük harf).
func parseSvgPath(_ d: String) -> StrokeShape {
    let toks = tokenize(d)
    let path = CGMutablePath()
    var pts: [CGPoint] = []
    var i = 0
    var cmd: Character = "M"
    var cur = CGPoint.zero, start = CGPoint.zero
    var lastCtrl = CGPoint.zero
    var lastCubic = false, lastQuad = false

    func num() -> CGFloat {
        while i < toks.count {
            if case let .num(v) = toks[i] { i += 1; return v }
            break
        }
        return 0
    }
    func hasNum() -> Bool {
        if i < toks.count, case .num = toks[i] { return true }
        return false
    }
    func cubic(_ p0: CGPoint, _ c1: CGPoint, _ c2: CGPoint, _ p1: CGPoint) {
        path.addCurve(to: p1, control1: c1, control2: c2)
        for s in 1...16 {
            let t = CGFloat(s) / 16, u = 1 - t
            let x = u * u * u * p0.x + 3 * u * u * t * c1.x + 3 * u * t * t * c2.x + t * t * t * p1.x
            let y = u * u * u * p0.y + 3 * u * u * t * c1.y + 3 * u * t * t * c2.y + t * t * t * p1.y
            pts.append(CGPoint(x: x, y: y))
        }
    }
    func quad(_ p0: CGPoint, _ c: CGPoint, _ p1: CGPoint) {
        path.addQuadCurve(to: p1, control: c)
        for s in 1...12 {
            let t = CGFloat(s) / 12, u = 1 - t
            pts.append(CGPoint(x: u * u * p0.x + 2 * u * t * c.x + t * t * p1.x, y: u * u * p0.y + 2 * u * t * c.y + t * t * p1.y))
        }
    }

    var guardCount = 0
    while i < toks.count && guardCount < 10000 {
        guardCount += 1
        if case let .cmd(c) = toks[i] { cmd = c; i += 1 }
        let rel = cmd.isLowercase
        let o = rel ? cur : .zero
        switch Character(cmd.lowercased()) {
        case "m":
            cur = CGPoint(x: o.x + num(), y: o.y + num())
            start = cur
            path.move(to: cur)
            pts.append(cur)
            cmd = rel ? "l" : "L"
            lastCubic = false; lastQuad = false
        case "l":
            if !hasNum() { i += 1; continue }
            cur = CGPoint(x: o.x + num(), y: o.y + num())
            path.addLine(to: cur); pts.append(cur)
            lastCubic = false; lastQuad = false
        case "h":
            if !hasNum() { i += 1; continue }
            cur = CGPoint(x: (rel ? cur.x : 0) + num(), y: cur.y)
            path.addLine(to: cur); pts.append(cur)
            lastCubic = false; lastQuad = false
        case "v":
            if !hasNum() { i += 1; continue }
            cur = CGPoint(x: cur.x, y: (rel ? cur.y : 0) + num())
            path.addLine(to: cur); pts.append(cur)
            lastCubic = false; lastQuad = false
        case "c":
            if !hasNum() { i += 1; continue }
            let c1 = CGPoint(x: o.x + num(), y: o.y + num())
            let c2 = CGPoint(x: o.x + num(), y: o.y + num())
            let p = CGPoint(x: o.x + num(), y: o.y + num())
            cubic(cur, c1, c2, p)
            lastCtrl = c2; cur = p
            lastCubic = true; lastQuad = false
        case "s":
            if !hasNum() { i += 1; continue }
            let c1 = lastCubic ? CGPoint(x: 2 * cur.x - lastCtrl.x, y: 2 * cur.y - lastCtrl.y) : cur
            let c2 = CGPoint(x: o.x + num(), y: o.y + num())
            let p = CGPoint(x: o.x + num(), y: o.y + num())
            cubic(cur, c1, c2, p)
            lastCtrl = c2; cur = p
            lastCubic = true; lastQuad = false
        case "q":
            if !hasNum() { i += 1; continue }
            let c = CGPoint(x: o.x + num(), y: o.y + num())
            let p = CGPoint(x: o.x + num(), y: o.y + num())
            quad(cur, c, p)
            lastCtrl = c; cur = p
            lastQuad = true; lastCubic = false
        case "t":
            if !hasNum() { i += 1; continue }
            let c = lastQuad ? CGPoint(x: 2 * cur.x - lastCtrl.x, y: 2 * cur.y - lastCtrl.y) : cur
            let p = CGPoint(x: o.x + num(), y: o.y + num())
            quad(cur, c, p)
            lastCtrl = c; cur = p
            lastQuad = true; lastCubic = false
        case "z":
            path.closeSubpath()
            cur = start; pts.append(cur)
            lastCubic = false; lastQuad = false
        default:
            i += 1
        }
    }
    return StrokeShape(path: path, points: pts)
}

private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

/// Noktaları yay uzunluğuna göre eşit aralıklı yeniden örnekler.
func resample(_ pts: [CGPoint], count: Int = 24) -> [CGPoint] {
    guard pts.count >= 2 else { return Array(repeating: pts.first ?? .zero, count: count) }
    var lens: [CGFloat] = [0]
    for k in 1..<pts.count { lens.append(lens[k - 1] + dist(pts[k - 1], pts[k])) }
    let total = lens[lens.count - 1]
    guard total > 0 else { return Array(repeating: pts[0], count: count) }
    var out: [CGPoint] = []
    var j = 1
    for k in 0..<count {
        let target = total * CGFloat(k) / CGFloat(count - 1)
        while j < pts.count - 1 && lens[j] < target { j += 1 }
        let seg = lens[j] - lens[j - 1]
        let t = seg > 0 ? (target - lens[j - 1]) / seg : 0
        out.append(CGPoint(x: pts[j - 1].x + (pts[j].x - pts[j - 1].x) * t, y: pts[j - 1].y + (pts[j].y - pts[j - 1].y) * t))
    }
    return out
}

enum StrokeIssue { case none, direction, position, shape }

/// Kullanıcının çizgisini beklenen KanjiVG çizgisiyle karşılaştırır (109×109 koordinatında).
func judgeStroke(_ user: [CGPoint], _ expected: StrokeShape) -> StrokeIssue {
    guard user.count >= 2 else { return .shape }
    let exp = resample(expected.points)
    let got = resample(user)
    let startOk = dist(got[0], exp[0]) < 26
    let endOk = dist(got[got.count - 1], exp[exp.count - 1]) < 26
    let reversed = dist(got[0], exp[exp.count - 1]) < 20 && dist(got[got.count - 1], exp[0]) < 20
    if reversed && !(startOk && endOk) { return .direction }
    if !startOk || !endOk { return .position }
    var mean: CGFloat = 0
    for k in 0..<exp.count { mean += dist(got[k], exp[k]) }
    mean /= CGFloat(exp.count)
    return mean > 17 ? .shape : .none
}
