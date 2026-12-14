import SwiftUI

/// Arka plan seçenekleri. Hepsi temanın renkleriyle çizilir.
struct BackdropInfo: Identifiable {
    let id: String
    let name: String
    let jp: String
}

let backdrops = [
    BackdropInfo(id: "mountain", name: "Fuji", jp: "富士"),
    BackdropInfo(id: "sea", name: "Deniz", jp: "海"),
    BackdropInfo(id: "bamboo", name: "Bambu", jp: "竹林"),
    BackdropInfo(id: "sakura", name: "Sakura", jp: "桜"),
    BackdropInfo(id: "torii", name: "Torii", jp: "鳥居"),
    BackdropInfo(id: "plain", name: "Sade", jp: "無地"),
]

/// Tekrarlanabilir sözde rastgele sayılar.
private struct Rng {
    var s: UInt64
    mutating func next() -> CGFloat {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((s >> 33) % 10000) / 10000
    }
    mutating func range(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * next() }
}

enum Backdrops {
    private static let sakuraPink = Color(hex: 0xF2B5C4)
    private static let sakuraDeep = Color(hex: 0xE38AA2)

    static func sky(_ ctx: inout GraphicsContext, _ size: CGSize, _ p: Palette, until: CGFloat = 0.75) {
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [p.sky1, p.sky2]), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height * until)))
    }

    static func sun(_ ctx: inout GraphicsContext, _ c: CGPoint, _ r: CGFloat, _ p: Palette) {
        let g = r * 3
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - g, y: c.y - g, width: g * 2, height: g * 2)), with: .radialGradient(Gradient(colors: [p.sun.opacity(0.5), p.sun.opacity(0)]), center: c, startRadius: 0, endRadius: g))
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(p.sun))
    }

    static func draw(_ style: String, _ ctx: inout GraphicsContext, _ size: CGSize, _ p: Palette, _ accent: Color) {
        switch style {
        case "sea": sea(&ctx, size, p)
        case "bamboo": bamboo(&ctx, size, p)
        case "sakura": sakura(&ctx, size, p)
        case "torii": torii(&ctx, size, p, accent)
        default: plain(&ctx, size, p, accent)
        }
    }

    /// Ufukta güneş, uzak adalar, seigaiha dalgaları.
    static func sea(_ ctx: inout GraphicsContext, _ size: CGSize, _ p: Palette) {
        let w = size.width, h = size.height
        let horizon = h * 0.56
        sky(&ctx, size, p, until: 0.56)
        sun(&ctx, CGPoint(x: w * 0.28, y: horizon - 40), 58, p)
        // uzak adalar
        var isl = Path()
        isl.move(to: CGPoint(x: w * 0.55, y: horizon))
        isl.addQuadCurve(to: CGPoint(x: w * 0.78, y: horizon), control: CGPoint(x: w * 0.64, y: horizon - 70))
        isl.addQuadCurve(to: CGPoint(x: w * 0.95, y: horizon), control: CGPoint(x: w * 0.86, y: horizon - 36))
        isl.closeSubpath()
        ctx.fill(isl, with: .color(p.m2.opacity(0.8)))
        ctx.fill(Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon)), with: .linearGradient(Gradient(colors: [p.m1, p.m3]), startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: h)))
        // güneşin sudaki yansıması
        var rng = Rng(s: 7)
        for i in 0..<9 {
            let y = horizon + 10 + CGFloat(i) * 14
            let half = 60 - CGFloat(i) * 5 + rng.range(-8, 8)
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.28 - half, y: y, width: half * 2, height: 4), cornerRadius: 2), with: .color(p.sun.opacity(0.45 - Double(i) * 0.04)))
        }
        // seigaiha: alt yarıda üst üste binen yay sıraları
        let r: CGFloat = max(34, w / 22)
        let startY = horizon + (h - horizon) * 0.42
        var row = 0
        var y = startY
        while y < h + r {
            let off: CGFloat = row % 2 == 0 ? 0 : r
            var x = -r + off
            let depth = min(1, (y - startY) / max(h - startY, 1))
            while x < w + r {
                for k in 0..<4 {
                    let rr = r * (1 - CGFloat(k) * 0.22)
                    let arc = Path { pth in pth.addArc(center: CGPoint(x: x, y: y), radius: rr, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false) }
                    if k == 0 {
                        var fillArc = arc
                        fillArc.closeSubpath()
                        ctx.fill(fillArc, with: .color(p.m3.opacity(0.55 + 0.45 * depth)))
                    }
                    ctx.stroke(arc, with: .color(p.snow.opacity(0.35 + 0.25 * depth)), lineWidth: 2)
                }
                x += r * 2
            }
            y += r * 0.55
            row += 1
        }
    }

    /// Arashiyama bambu ormanı: derinliğe göre açıktan koyuya saplar, boğumlar, yapraklar, sis.
    static func bamboo(_ ctx: inout GraphicsContext, _ size: CGSize, _ p: Palette) {
        let w = size.width, h = size.height
        sky(&ctx, size, p, until: 1)
        // ışık huzmeleri
        for i in 0..<3 {
            var beam = Path()
            let x = w * (0.35 + CGFloat(i) * 0.18)
            beam.move(to: CGPoint(x: x, y: 0))
            beam.addLine(to: CGPoint(x: x + 60, y: 0))
            beam.addLine(to: CGPoint(x: x - 120, y: h))
            beam.addLine(to: CGPoint(x: x - 260, y: h))
            beam.closeSubpath()
            ctx.fill(beam, with: .color(p.snow.opacity(0.10)))
        }
        var rng = Rng(s: 42)
        let layers: [(Color, CGFloat, Int)] = [(p.m1, 12, 12), (p.m2, 22, 9), (p.m3, 36, 6)]
        for (li, layer) in layers.enumerated() {
            let (color, width, count) = layer
            for _ in 0..<count {
                let x = rng.range(-20, w + 20)
                let sw = width * rng.range(0.8, 1.25)
                let lean = rng.range(-30, 30)
                var stalk = Path()
                stalk.move(to: CGPoint(x: x, y: h + 10))
                stalk.addLine(to: CGPoint(x: x + lean, y: -10))
                ctx.stroke(stalk, with: .color(color), style: StrokeStyle(lineWidth: sw, lineCap: .butt))
                // boğumlar
                var ny = h - rng.range(40, 120)
                while ny > 0 {
                    let t = 1 - (ny + 10) / (h + 20)
                    let nx = x + lean * t
                    ctx.fill(Path(roundedRect: CGRect(x: nx - sw * 0.62, y: ny - 2, width: sw * 1.24, height: 4), cornerRadius: 2), with: .color(p.m3.opacity(li == 2 ? 1 : 0.55)))
                    ctx.fill(Path(CGRect(x: nx - sw * 0.5, y: ny + 2, width: sw, height: 2)), with: .color(p.snow.opacity(0.18)))
                    ny -= rng.range(110, 170)
                }
                // yapraklar
                let leaves = li == 2 ? 7 : 4
                for _ in 0..<leaves {
                    let ly = rng.range(h * 0.02, h * 0.45)
                    let t = 1 - (ly + 10) / (h + 20)
                    var c = ctx
                    c.translateBy(x: x + lean * t, y: ly)
                    c.rotate(by: .degrees(Double(rng.range(-160, -20))))
                    let len = width * rng.range(1.6, 2.6)
                    c.fill(Path(ellipseIn: CGRect(x: 0, y: -len * 0.14, width: len, height: len * 0.28)), with: .color(color.opacity(0.9)))
                }
            }
            // katmanlar arası sis
            ctx.fill(Path(CGRect(x: 0, y: h * 0.55, width: w, height: h * 0.45)), with: .linearGradient(Gradient(colors: [p.sky2.opacity(0), p.sky2.opacity(li == 2 ? 0.15 : 0.45)]), startPoint: CGPoint(x: 0, y: h * 0.55), endPoint: CGPoint(x: 0, y: h)))
        }
    }

    /// Sakura dalı, uzakta tepeler, düşen yapraklar.
    static func sakura(_ ctx: inout GraphicsContext, _ size: CGSize, _ p: Palette) {
        let w = size.width, h = size.height
        sky(&ctx, size, p)
        sun(&ctx, CGPoint(x: w * 0.78, y: h * 0.3), 50, p)
        var hill = Path()
        hill.move(to: CGPoint(x: 0, y: h * 0.82))
        hill.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * 0.8), control: CGPoint(x: w * 0.25, y: h * 0.7))
        hill.addQuadCurve(to: CGPoint(x: w, y: h * 0.78), control: CGPoint(x: w * 0.78, y: h * 0.88))
        hill.addLine(to: CGPoint(x: w, y: h)); hill.addLine(to: CGPoint(x: 0, y: h)); hill.closeSubpath()
        ctx.fill(hill, with: .color(p.m1))
        var hill2 = Path()
        hill2.move(to: CGPoint(x: 0, y: h * 0.92))
        hill2.addQuadCurve(to: CGPoint(x: w, y: h * 0.9), control: CGPoint(x: w * 0.6, y: h * 0.82))
        hill2.addLine(to: CGPoint(x: w, y: h)); hill2.addLine(to: CGPoint(x: 0, y: h)); hill2.closeSubpath()
        ctx.fill(hill2, with: .color(p.m3))

        // dallar: sol üstten
        var rng = Rng(s: 11)
        var tips: [CGPoint] = []
        func branch(_ from: CGPoint, _ angle: Double, _ len: CGFloat, _ width: CGFloat, _ depth: Int) {
            let a = angle * .pi / 180
            let to = CGPoint(x: from.x + CGFloat(cos(a)) * len, y: from.y + CGFloat(sin(a)) * len)
            var b = Path()
            b.move(to: from)
            b.addQuadCurve(to: to, control: CGPoint(x: (from.x + to.x) / 2 + rng.range(-30, 30), y: (from.y + to.y) / 2 + rng.range(-30, 30)))
            ctx.stroke(b, with: .color(p.m3), style: StrokeStyle(lineWidth: width, lineCap: .round))
            tips.append(to)
            if depth > 0 {
                branch(to, angle + Double(rng.range(-40, -12)), len * 0.68, width * 0.62, depth - 1)
                branch(to, angle + Double(rng.range(12, 40)), len * 0.62, width * 0.6, depth - 1)
            }
        }
        let scale = min(w, h)
        branch(CGPoint(x: -20, y: h * 0.05), 22, scale * 0.42, 22, 3)
        branch(CGPoint(x: w + 20, y: h * 0.12), 160, scale * 0.3, 16, 2)
        // çiçekler
        func blossom(_ c: CGPoint, _ r: CGFloat) {
            for k in 0..<5 {
                let a = Double(k) * 72 * .pi / 180
                let pc = CGPoint(x: c.x + CGFloat(cos(a)) * r * 0.55, y: c.y + CGFloat(sin(a)) * r * 0.55)
                ctx.fill(Path(ellipseIn: CGRect(x: pc.x - r * 0.5, y: pc.y - r * 0.5, width: r, height: r)), with: .color(sakuraPink.opacity(0.95)))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.25, y: c.y - r * 0.25, width: r * 0.5, height: r * 0.5)), with: .color(sakuraDeep))
        }
        for t in tips {
            for _ in 0..<5 {
                blossom(CGPoint(x: t.x + rng.range(-34, 34), y: t.y + rng.range(-26, 26)), rng.range(9, 16))
            }
        }
        // düşen yapraklar
        for _ in 0..<38 {
            var c = ctx
            c.translateBy(x: rng.range(0, w), y: rng.range(h * 0.1, h * 0.9))
            c.rotate(by: .degrees(Double(rng.range(0, 360))))
            let s = rng.range(6, 11)
            c.fill(Path(ellipseIn: CGRect(x: 0, y: 0, width: s, height: s * 0.6)), with: .color(sakuraPink.opacity(0.8)))
        }
    }

    /// Miyajima: suyun içinde duran büyük torii ve yansıması.
    static func torii(_ ctx: inout GraphicsContext, _ size: CGSize, _ p: Palette, _ accent: Color) {
        let w = size.width, h = size.height
        let water = h * 0.64
        sky(&ctx, size, p, until: 0.64)
        sun(&ctx, CGPoint(x: w * 0.66, y: water - h * 0.2), 70, p)
        // uzak dağlar
        var m = Path()
        m.move(to: CGPoint(x: 0, y: water))
        m.addQuadCurve(to: CGPoint(x: w * 0.4, y: water), control: CGPoint(x: w * 0.18, y: water - 110))
        m.addQuadCurve(to: CGPoint(x: w, y: water), control: CGPoint(x: w * 0.75, y: water - 60))
        m.closeSubpath()
        ctx.fill(m, with: .color(p.m2.opacity(0.75)))
        ctx.fill(Path(CGRect(x: 0, y: water, width: w, height: h - water)), with: .linearGradient(Gradient(colors: [p.m1, p.m3]), startPoint: CGPoint(x: 0, y: water), endPoint: CGPoint(x: 0, y: h)))

        let cx = w * 0.66
        let tw = min(w * 0.42, 460)
        let th = tw * 0.86
        func gate(_ c: inout GraphicsContext) {
            let col = accent
            let top = water - th
            // kasagi (üst kiriş), kıvrık uçlu
            var kasagi = Path()
            kasagi.move(to: CGPoint(x: cx - tw * 0.62, y: top - tw * 0.05))
            kasagi.addQuadCurve(to: CGPoint(x: cx + tw * 0.62, y: top - tw * 0.05), control: CGPoint(x: cx, y: top + tw * 0.04))
            kasagi.addLine(to: CGPoint(x: cx + tw * 0.55, y: top + tw * 0.06))
            kasagi.addQuadCurve(to: CGPoint(x: cx - tw * 0.55, y: top + tw * 0.06), control: CGPoint(x: cx, y: top + tw * 0.12))
            kasagi.closeSubpath()
            c.fill(kasagi, with: .color(Color(hex: 0x2A2522)))
            c.fill(Path(CGRect(x: cx - tw * 0.52, y: top + tw * 0.06, width: tw * 1.04, height: tw * 0.05)), with: .color(col))
            // nuki (alt kiriş)
            c.fill(Path(CGRect(x: cx - tw * 0.5, y: top + tw * 0.2, width: tw, height: tw * 0.05)), with: .color(col))
            // gakuzuka (orta dikme)
            c.fill(Path(CGRect(x: cx - tw * 0.03, y: top + tw * 0.11, width: tw * 0.06, height: tw * 0.09)), with: .color(col))
            // direkler
            for sx in [-1.0, 1.0] {
                let x = cx + CGFloat(sx) * tw * 0.33
                var pillar = Path()
                pillar.move(to: CGPoint(x: x - tw * 0.035, y: top + tw * 0.1))
                pillar.addLine(to: CGPoint(x: x + tw * 0.035, y: top + tw * 0.1))
                pillar.addLine(to: CGPoint(x: x + tw * 0.045 * CGFloat(sx) + tw * 0.04, y: water))
                pillar.addLine(to: CGPoint(x: x + tw * 0.045 * CGFloat(sx) - tw * 0.04, y: water))
                pillar.closeSubpath()
                c.fill(pillar, with: .color(col))
                c.fill(Path(CGRect(x: x + tw * 0.045 * CGFloat(sx) - tw * 0.05, y: water - tw * 0.05, width: tw * 0.1, height: tw * 0.05)), with: .color(Color(hex: 0x2A2522)))
            }
        }
        gate(&ctx)
        // yansıma
        var r = ctx
        r.translateBy(x: 0, y: water * 2)
        r.scaleBy(x: 1, y: -1)
        r.opacity = 0.28
        r.clip(to: Path(CGRect(x: 0, y: 0, width: w, height: water)))
        gate(&r)
        // dalgacıklar
        var rng = Rng(s: 3)
        for i in 0..<26 {
            let y = water + 8 + CGFloat(i) * (h - water) / 26
            let x = rng.range(-40, w)
            let len = rng.range(40, 180)
            ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: len, height: 2.5), cornerRadius: 1.25), with: .color(p.snow.opacity(0.35)))
        }
    }

    /// Sade: hafif gradyan ve köşede silik bir ensō.
    static func plain(_ ctx: inout GraphicsContext, _ size: CGSize, _ p: Palette, _ accent: Color) {
        let w = size.width, h = size.height
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [p.bg, p.sky2]), startPoint: .zero, endPoint: CGPoint(x: w, y: h)))
        let r = min(w, h) * 0.34
        let c = CGPoint(x: w * 0.82, y: h * 0.78)
        let enso = Path { pth in pth.addArc(center: c, radius: r, startAngle: .degrees(-70), endAngle: .degrees(250), clockwise: false) }
        ctx.stroke(enso, with: .color(accent.opacity(0.10)), style: StrokeStyle(lineWidth: r * 0.16, lineCap: .round))
    }
}
