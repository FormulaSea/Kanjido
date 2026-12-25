import AVFoundation
import SwiftUI

/// Cihazın Japonca sesi.
enum Speech {
    private static let synth = AVSpeechSynthesizer()
    private static var prepared = false
    static var rateIndex = 1
    static let rateNames = ["Çok yavaş", "Yavaş", "Normal"]
    private static let rates: [Float] = [0.22, 0.3, 0.4]

    /// Cihazdaki en kaliteli Japonca ses (geliştirilmiş/premium varsa o).
    private static let voice: AVSpeechSynthesisVoice? = {
        let ja = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "ja-JP" }
        return ja.max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: "ja-JP")
    }()

    static func say(_ text: String) {
        if !prepared {
            prepared = true
            try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        }
        synth.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: text)
        u.voice = voice
        u.rate = rates[min(max(rateIndex, 0), rates.count - 1)]
        u.preUtteranceDelay = 0.05
        synth.speak(u)
    }
}

/// Profil resmi: manzara/kültür çizimi ya da kanji mührü.
struct AvatarTint {
    let name: String
    let bg: Color
    let ink: Color
    let ring: Color
}

let avatarTints: [(String, AvatarTint)] = [
    ("washi", AvatarTint(name: "Washi", bg: Color(hex: 0xF3EDE1), ink: Color(hex: 0x1E1A15), ring: Color(hex: 0xCDC2AD))),
    ("shu", AvatarTint(name: "Shu kırmızısı", bg: Color(hex: 0xB4471B), ink: Color(hex: 0xFCF9F2), ring: Color(hex: 0xE9A07E))),
    ("ai", AvatarTint(name: "Ai çividi", bg: Color(hex: 0x14213A), ink: Color(hex: 0xEEF0F6), ring: Color(hex: 0x3A4C70))),
    ("matcha", AvatarTint(name: "Matcha", bg: Color(hex: 0x4F6B1E), ink: Color(hex: 0xF8F9F0), ring: Color(hex: 0x7E9450))),
    ("sumi", AvatarTint(name: "Sumi mürekkebi", bg: Color(hex: 0x1E1A15), ink: Color(hex: 0xF3EDE1), ring: Color(hex: 0x45423D))),
]

struct AvatarInfo {
    let id: String
    let short: String
    let name: String
    let sub: String
}

let landscapeAvatars = [
    AvatarInfo(id: "fuji", short: "Fuji", name: "Fuji dağı", sub: "富士山 · Yamanashi / Shizuoka"),
    AvatarInfo(id: "kyoto", short: "Kyoto", name: "Kyoto pagodası", sub: "京都 · Kansai"),
    AvatarInfo(id: "miyajima", short: "Miyajima", name: "Miyajima", sub: "宮島 · Hiroshima"),
    AvatarInfo(id: "hokkaido", short: "Furano", name: "Furano", sub: "富良野 · Hokkaido"),
    AvatarInfo(id: "okinawa", short: "Okinawa", name: "Okinawa kıyısı", sub: "沖縄 · Ryūkyū adaları"),
    AvatarInfo(id: "tokyo", short: "Tokyo", name: "Tokyo gecesi", sub: "東京 · Kantō"),
]
let cultureAvatars = [
    AvatarInfo(id: "tsuru", short: "Turna", name: "Origami turna", sub: "折鶴 · orizuru"),
    AvatarInfo(id: "koi", short: "Koi", name: "Koi balığı", sub: "鯉 · koi"),
    AvatarInfo(id: "daruma", short: "Daruma", name: "Daruma", sub: "だるま · dilek bebeği"),
    AvatarInfo(id: "chochin", short: "Fener", name: "Chōchin feneri", sub: "提灯 · chōchin"),
    AvatarInfo(id: "sakura", short: "Sakura", name: "Sakura dalı", sub: "桜 · sakura"),
    AvatarInfo(id: "seigaiha", short: "Dalga", name: "Seigaiha dalgası", sub: "青海波 · seigaiha"),
]

func avatarInfo(_ id: String) -> AvatarInfo? { (landscapeAvatars + cultureAvatars).first { $0.id == id } }

struct AvatarView: View {
    let avatar: AvatarChoice
    var size: CGFloat = 48

    var body: some View {
        Group {
            if avatar.kind == "kanji" {
                let t = avatarTints.first { $0.0 == avatar.tint }?.1 ?? avatarTints[0].1
                ZStack {
                    Circle().fill(t.bg)
                    Circle().stroke(t.ring, lineWidth: max(1, size * 0.02)).padding(size * 0.07)
                    Text(avatar.kanji).font(.kanji(size * 0.5)).foregroundStyle(t.ink)
                }
            } else {
                ZStack {
                    Image("avatar-" + avatar.kind).resizable().scaledToFill()
                    if avatar.kind == "chochin" {
                        Text("祭").font(.mincho(size * 0.17)).foregroundStyle(Color(hex: 0xFCF9F2)).offset(y: size * 0.04)
                    }
                }
                .clipShape(Circle())
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement()
        .accessibilityLabel(avatar.kind == "kanji" ? "Kanji mührü \(avatar.kanji)" : (avatarInfo(avatar.kind)?.name ?? "Profil resmi"))
    }
}

/// Arka plan: gökyüzü, güneş/ay, sıradağlar, Fuji ve Kanji Yolu.
struct Scenery: View {
    let p: Palette
    let accent: Color
    var showPath = true
    var progress: Double = 0
    var level: Int = 5
    var style = "mountain"

    var body: some View {
        Canvas { ctx, size in
            if style != "mountain" {
                Backdrops.draw(style, &ctx, size, p, accent)
                return
            }
            let w = size.width, h = size.height
            let base = h * 0.68
            let rise = min(h * 0.38, 330)
            let top = base - rise
            let fx = w * 0.66
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [p.sky1, p.sky2]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.75)))

            let sc = CGPoint(x: w * 0.86, y: top + 30)
            ctx.fill(Path(ellipseIn: CGRect(x: sc.x - 170, y: sc.y - 170, width: 340, height: 340)), with: .radialGradient(Gradient(colors: [p.sun.opacity(0.5), p.sun.opacity(0)]), center: sc, startRadius: 0, endRadius: 170))
            ctx.fill(Path(ellipseIn: CGRect(x: sc.x - 54, y: sc.y - 54, width: 108, height: 108)), with: .color(p.sun))

            func hills(_ y: CGFloat, _ amp: CGFloat, _ color: Color, _ phase: CGFloat) {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: y))
                let n = 6
                for i in 0..<n {
                    let x0 = w * CGFloat(i) / CGFloat(n), x1 = w * CGFloat(i + 1) / CGFloat(n)
                    let dir: CGFloat = (i + Int(phase)) % 2 == 0 ? -1 : 1
                    path.addQuadCurve(to: CGPoint(x: x1, y: y + dir * amp * 0.25), control: CGPoint(x: (x0 + x1) / 2, y: y + dir * amp))
                }
                path.addLine(to: CGPoint(x: w, y: h))
                path.addLine(to: CGPoint(x: 0, y: h))
                path.closeSubpath()
                ctx.fill(path, with: .color(color))
            }
            hills(base - 30, 46, p.m1, 0)

            var fuji = Path()
            fuji.move(to: CGPoint(x: fx - rise * 1.15, y: base + 70))
            fuji.addLine(to: CGPoint(x: fx - rise * 0.2, y: top + 10))
            fuji.addQuadCurve(to: CGPoint(x: fx + rise * 0.2, y: top + 10), control: CGPoint(x: fx, y: top - 14))
            fuji.addLine(to: CGPoint(x: fx + rise * 1.25, y: base + 70))
            fuji.closeSubpath()
            ctx.fill(fuji, with: .color(p.m2))

            let r = rise * 0.2
            var snow = Path()
            snow.move(to: CGPoint(x: fx - r, y: top + 10))
            snow.addQuadCurve(to: CGPoint(x: fx + r, y: top + 10), control: CGPoint(x: fx, y: top - 14))
            snow.addLine(to: CGPoint(x: fx + r * 1.5, y: top + 52))
            snow.addLine(to: CGPoint(x: fx + r * 0.95, y: top + 40))
            snow.addLine(to: CGPoint(x: fx + r * 0.5, y: top + 62))
            snow.addLine(to: CGPoint(x: fx, y: top + 42))
            snow.addLine(to: CGPoint(x: fx - r * 0.45, y: top + 64))
            snow.addLine(to: CGPoint(x: fx - r * 0.9, y: top + 44))
            snow.addLine(to: CGPoint(x: fx - r * 1.5, y: top + 54))
            snow.closeSubpath()
            ctx.fill(snow, with: .color(p.snow))

            ctx.fill(Path(CGRect(x: 0, y: base - 40, width: w, height: 120)), with: .linearGradient(Gradient(colors: [p.sky2.opacity(0), p.sky2.opacity(0.85)]), startPoint: CGPoint(x: 0, y: base - 40), endPoint: CGPoint(x: 0, y: base + 80)))
            hills(base + 80, 34, p.m3.opacity(0.55), 1)
            hills(base + 160, 30, p.m3, 0)

            guard showPath else { return }
            let stations = [CGPoint(x: fx - rise * 0.5, y: base + 95), CGPoint(x: fx - rise * 0.13, y: base + 20), CGPoint(x: fx + rise * 0.06, y: base - rise * 0.32), CGPoint(x: fx + 8, y: top + 44), CGPoint(x: fx, y: top + 6)]
            var road = Path()
            road.move(to: CGPoint(x: fx - rise * 0.85, y: h - 20))
            var prev = CGPoint(x: fx - rise * 0.85, y: h - 20)
            for s in stations {
                road.addQuadCurve(to: s, control: CGPoint(x: prev.x + (s.x - prev.x) * 0.15, y: s.y + (prev.y - s.y) * 0.2))
                prev = s
            }
            ctx.stroke(road, with: .color(p.snow.opacity(0.9)), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [2, 9]))
            let reached = 5 - level
            let frac = (0.22 + 0.78 * (Double(reached) + progress) / 5)
            ctx.stroke(road.trimmedPath(from: 0, to: min(1, frac * 0.999)), with: .color(accent), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            for (i, s) in stations.enumerated() {
                let here = i == reached
                let rr: CGFloat = here ? 9 : 6
                ctx.fill(Path(ellipseIn: CGRect(x: s.x - rr, y: s.y - rr, width: rr * 2, height: rr * 2)), with: .color(i <= reached ? accent : p.snow))
                if here {
                    ctx.stroke(Path(ellipseIn: CGRect(x: s.x - 16, y: s.y - 16, width: 32, height: 32)), with: .color(accent.opacity(0.5)), lineWidth: 2)
                } else if i > reached {
                    ctx.stroke(Path(ellipseIn: CGRect(x: s.x - rr, y: s.y - rr, width: rr * 2, height: rr * 2)), with: .color(p.m3), lineWidth: 2)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Çizgileri sırayla çizen, animasyonlu biçim (109×109 koordinat).
struct StrokesShape: Shape {
    let shapes: [StrokeShape]
    var t: Double
    var only: Int? = nil

    var animatableData: Double {
        get { t }
        set { t = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var out = Path()
        let k = rect.width / 109
        let tf = CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: k, y: k)
        for (i, s) in shapes.enumerated() {
            if let only, only != i { continue }
            let f = min(1, max(0, t - Double(i)))
            if f <= 0 { continue }
            let p = Path(s.path)
            out.addPath(f >= 1 ? p : p.trimmedPath(from: 0, to: f), transform: tf)
        }
        return out
    }
}

/// Kanjinin yazılış sırası: numaralı, isteğe bağlı animasyonlu.
struct StrokeView: View {
    @EnvironmentObject var store: Store
    let char: String
    var upto: Int? = nil
    var numbers = false
    var guides = false
    var playKey = 0
    var lineWidth: CGFloat = 5

    @State private var t: Double = 1000

    var body: some View {
        let th = store.theme
        let shapes = Db.shapes(char)
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let k = side / 109
            ZStack(alignment: .topLeading) {
                if guides {
                    Path { p in
                        p.move(to: CGPoint(x: side / 2, y: 8)); p.addLine(to: CGPoint(x: side / 2, y: side - 8))
                        p.move(to: CGPoint(x: 8, y: side / 2)); p.addLine(to: CGPoint(x: side - 8, y: side / 2))
                    }
                    .stroke(th.line, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }
                if shapes.isEmpty {
                    Text(char).font(.kanji(side * 0.72)).foregroundStyle(th.ink).frame(width: side, height: side)
                } else {
                    if playKey > 0 || upto != nil {
                        StrokesShape(shapes: shapes, t: 1000)
                            .stroke(th.line.opacity(0.6), style: StrokeStyle(lineWidth: lineWidth * k, lineCap: .round, lineJoin: .round))
                    }
                    StrokesShape(shapes: shapes, t: upto.map { Double($0) } ?? t)
                        .stroke(th.ink, style: StrokeStyle(lineWidth: lineWidth * k, lineCap: .round, lineJoin: .round))
                    if let upto, upto >= 1 {
                        StrokesShape(shapes: shapes, t: 1000, only: upto - 1)
                            .stroke(th.accent, style: StrokeStyle(lineWidth: lineWidth * k, lineCap: .round, lineJoin: .round))
                    }
                    if numbers {
                        ForEach(Array(Db.numbers(char).enumerated()), id: \.offset) { i, pt in
                            Text("\(i + 1)")
                                .font(.system(size: max(8, 6.5 * k), weight: .semibold, design: .monospaced))
                                .foregroundStyle(th.accent)
                                .position(x: pt.x * k + 2 * k, y: pt.y * k - 2 * k)
                        }
                    }
                }
            }
            .frame(width: side, height: side)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("\(char) yazılış sırası")
        .onChange(of: playKey) { _, _ in play(shapes.count) }
        .onChange(of: char) { _, _ in t = 1000 }
    }

    private func play(_ n: Int) {
        guard n > 0 else { return }
        var tr = Transaction()
        tr.disablesAnimations = true
        withTransaction(tr) { t = 0 }
        DispatchQueue.main.async {
            withAnimation(.linear(duration: Double(n) * 0.55)) { t = Double(n) }
        }
    }
}

/// Furiganalı Japonca cümle. Henüz öğrenilmemiş kanjilerin okunuşu her zaman gösterilir.
struct Ruby: View {
    @EnvironmentObject var store: Store
    let segs: [Segment]
    var size: CGFloat = 20
    var highlight: String? = nil
    var underline: Int? = nil
    var blank: Int? = nil
    var blankFill: String? = nil
    var blankColor: Color? = nil
    /// Testte: genel furigana ayarı yok sayılır, yalnızca bilinmeyen kanjilerin okunuşu görünür.
    var quiz = false

    private func needs(_ i: Int) -> Bool {
        let seg = segs[i]
        if seg.r == nil || i == underline { return false }
        if (store.s.furigana && !quiz) || i == blank { return true }
        return kanjiChars(seg.t).contains { store.s.cards[$0] == nil }
    }

    private func base(_ i: Int, _ th: Theme) -> Text {
        let seg = segs[i]
        if i == blank {
            return Text(blankFill ?? "＿").foregroundColor(blankColor ?? th.accent)
        }
        var out = Text("")
        for ch in seg.t {
            let s = String(ch)
            out = out + Text(s).foregroundColor(s == highlight ? th.accent : th.ink)
        }
        return out
    }

    var body: some View {
        let th = store.theme
        let on = segs.indices.map(needs)
        let any = on.contains(true)
        FlowLayout(spacing: 0, lineSpacing: 4) {
            ForEach(Array(segs.indices), id: \.self) { i in
                VStack(spacing: 1) {
                    if any {
                        Text(on[i] ? (segs[i].r ?? " ") : " ")
                            .font(.kana(size * 0.5, bold: i == blank))
                            .foregroundStyle(i == blank ? th.accent : th.muted)
                    }
                    base(i, th)
                        .font(.kanji(size))
                        .underline(i == underline, color: th.accent)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(segs.map(\.t).joined())
        .environment(\.locale, Locale(identifier: "ja"))
    }
}

/// Kanjinin okunuşları hiragana olarak; her biri dokununca seslendirilir.
struct Readings: View {
    @EnvironmentObject var store: Store
    let k: Kanji
    var big = false
    var maxKun = 3
    var maxOn = 2

    private func uniq(_ xs: [String], _ n: Int) -> [String] {
        var out: [String] = []
        for x in xs where !x.isEmpty && !out.contains(x) {
            out.append(x)
            if out.count == n { break }
        }
        return out
    }

    private func chip(_ tag: String, _ r: String, _ main: Bool, _ th: Theme) -> some View {
        Button {
            Speech.say(r)
        } label: {
            HStack(spacing: 5) {
                if !tag.isEmpty { Text(tag).font(.mincho(11)).opacity(0.8) }
                Text(r).font(.kana(big ? 18 : 15, bold: true))
            }
            .foregroundStyle(main ? Color.white : th.ink)
            .padding(.horizontal, 13)
            .frame(height: big ? 44 : 40)
            .background(main ? th.accent : th.sel, in: Capsule())
        }
        .buttonStyle(.hit)
        .accessibilityLabel("\(r), dinle")
    }

    var body: some View {
        let th = store.theme
        let primary = Db.primaryReading(k)
        let kun = uniq(k.kun.map(Db.cleanReading), maxKun)
        let on = uniq(k.on.map(toHiragana), maxOn)
        FlowLayout(spacing: 7, lineSpacing: 7) {
            Button {
                Speech.say(primary)
            } label: {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: big ? 17 : 15))
                    .foregroundStyle(.white)
                    .frame(width: big ? 44 : 40, height: big ? 44 : 40)
                    .background(th.accent, in: Circle())
            }
            .buttonStyle(.hit)
            .accessibilityLabel("\(k.c) okunuşunu dinle: \(primary)")
            if !kun.contains(primary) && !on.contains(primary) { chip("", primary, true, th) }
            ForEach(kun, id: \.self) { r in chip("訓", r, r == primary, th) }
            ForEach(on, id: \.self) { r in chip("音", r, r == primary, th) }
        }
    }
}

/// Mühür biçimli gün serisi.
struct Hanko: View {
    @EnvironmentObject var store: Store
    let days: Int
    private static let digits = ["〇", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
    private var text: String {
        if days <= 0 { return "初日" }
        if days < 10 { return Hanko.digits[days] + "日" }
        if days < 100 {
            let t = days / 10, o = days % 10
            return (t > 1 ? Hanko.digits[t] : "") + "十" + (o > 0 ? Hanko.digits[o] : "")
        }
        return "百日"
    }
    var body: some View {
        let th = store.theme
        VStack(spacing: 0) {
            ForEach(Array(Array(text.prefix(3)).enumerated()), id: \.offset) { _, ch in
                Text(String(ch)).font(.mincho(12))
            }
        }
        .foregroundStyle(th.accent)
        .frame(width: 30, height: 40)
        .overlay(RoundedRectangle(cornerRadius: 5).stroke(th.accent, lineWidth: 2))
        .rotationEffect(.degrees(-4))
        .accessibilityElement()
        .accessibilityLabel("\(days) günlük seri")
    }
}

/// Ustalık işareti: boş halka → turuncu → yeşil halka → yeşil → yıldız.
struct MasteryMark: View {
    @EnvironmentObject var store: Store
    let status: KanjiStatus
    var size: CGFloat = 8
    var body: some View {
        let th = store.theme
        switch status {
        case .fresh: Circle().strokeBorder(th.muted.opacity(0.6), lineWidth: 1.4).frame(width: size, height: size)
        case .learning: Circle().fill(th.warn).frame(width: size, height: size)
        case .firm: Circle().strokeBorder(th.ok, lineWidth: 1.6).frame(width: size, height: size)
        case .known: Circle().fill(th.ok).frame(width: size, height: size)
        case .master: Image(systemName: "star.fill").font(.system(size: size + 3)).foregroundStyle(th.accent)
        }
    }
}

/// İki katmanlı ilerleme: dolu kısım bilinenler, soluk kısım öğrenilmekte olanlar.
struct MasteryBar: View {
    @EnvironmentObject var store: Store
    let known: Int
    let learning: Int
    let total: Int
    var body: some View {
        let th = store.theme
        GeometryReader { geo in
            let unit = geo.size.width / CGFloat(max(total, 1))
            ZStack(alignment: .leading) {
                Rectangle().fill(th.ink.opacity(0.08))
                Capsule().fill(th.accent.opacity(0.35)).frame(width: min(geo.size.width, unit * CGFloat(known + learning)))
                Capsule().fill(th.accent).frame(width: min(geo.size.width, unit * CGFloat(known)))
            }
        }
        .frame(height: 6)
        .clipShape(Capsule())
        .animation(Motion.normal, value: known)
        .animation(Motion.normal, value: learning)
        .accessibilityHidden(true)
    }
}

/// Kanjinin hangi ustalık aşamasında olduğu, sıradaki aşama ve "biliyorum" düğmesi.
struct MasteryPanel: View {
    @EnvironmentObject var store: Store
    let char: String
    var body: some View {
        let th = store.theme
        let st = store.status(char)
        let card = store.s.cards[char]
        let marked = card?.marked != nil
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                MasteryMark(status: st, size: 10)
                Text(st.label).font(.system(size: 16, weight: .semibold))
            }
            HStack(spacing: 4) {
                ForEach(1..<KanjiStatus.allCases.count, id: \.self) { i in
                    Capsule().fill(i <= st.rawValue ? (st.isKnown ? th.ok : th.warn) : th.ink.opacity(0.08)).frame(height: 5)
                }
            }
            .accessibilityHidden(true)
            Text(Mastery.hint(card, store.s.writing[char])).font(.system(size: 14)).foregroundStyle(th.muted)
            if marked || !st.isKnown {
                Button(marked ? "Biliyorum işaretini kaldır" : "Bunu biliyorum") { store.setKnown([char], !marked) }
                    .buttonStyle(GlassButtonStyle(ink: th.ink, expand: true))
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Kicker: View {
    @EnvironmentObject var store: Store
    let text: String
    var jp: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            Text(text.uppercased(with: Locale(identifier: "tr"))).font(.kicker()).tracking(1).foregroundStyle(store.theme.accent)
            if let jp { Text(jp).font(.mincho(12)).foregroundStyle(store.theme.muted) }
        }
    }
}
