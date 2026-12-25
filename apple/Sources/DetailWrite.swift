import SwiftUI

/// Kanji dersi: yazılış (animasyon + adım adım), anlam, okunuşlar, kelimeler, cümleler.
struct KanjiLesson: View {
    @EnvironmentObject var store: Store
    let k: Kanji
    var autoplay = false
    var compact = false
    @State private var play = 0

    var body: some View {
        let th = store.theme
        let shapes = Db.shapes(k.c)
        let words = Array(Db.wordsFor(k.c).prefix(compact ? 3 : 6))
        let sentences = Array(Db.sentencesFor(k.c).prefix(compact ? 1 : 6))
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 20) {
                Button { play += 1 } label: {
                    StrokeView(char: k.c, numbers: true, guides: true, playKey: play, lineWidth: 4.6)
                        .frame(width: 180, height: 180)
                        .background(th.paper, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(th.line, lineWidth: 1))
                }
                .buttonStyle(.hit)
                .accessibilityLabel("\(k.c) yazılış animasyonunu oynat")
                VStack(alignment: .leading, spacing: 8) {
                    Kicker(text: "N\(k.lv) · \(k.st) çizgi")
                    Text(k.meaning).font(.title(28)).accessibilityAddTraits(.isHeader)
                    Readings(k: k, big: true)
                }
            }
            if !shapes.isEmpty {
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    ForEach(0..<shapes.count, id: \.self) { i in
                        StrokeView(char: k.c, upto: i + 1, lineWidth: 6.5)
                            .frame(width: 52, height: 52)
                            .background(th.paper, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .accessibilityElement()
                .accessibilityLabel("\(k.c) yazılış sırası, \(shapes.count) adım")
            }
            if !words.isEmpty {
                Kicker(text: "Kelimeler", jp: "言葉")
                VStack(spacing: 0) {
                    ForEach(words, id: \.id) { w in
                        Button { Speech.say(w.r) } label: {
                            HStack(spacing: 12) {
                                Text(w.w).font(.kanji(22))
                                Text(w.r).font(.kana(13)).foregroundStyle(th.muted)
                                Spacer()
                                Text(w.tr).font(.system(size: 15)).multilineTextAlignment(.trailing)
                                Image(systemName: "speaker.wave.2").font(.system(size: 13)).foregroundStyle(th.muted)
                            }
                            .frame(minHeight: 48)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.hit)
                        if w.id != words.last?.id { Divider() }
                    }
                }
            }
            if !sentences.isEmpty {
                Kicker(text: "Örnek cümleler", jp: "例文")
                ForEach(sentences, id: \.id) { s in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Ruby(segs: s.s, size: 21, highlight: k.c)
                            Text(s.tr).font(.system(size: 14, design: .serif)).italic().foregroundStyle(th.muted)
                        }
                        Spacer()
                        Button { Speech.say(s.plain) } label: {
                            Image(systemName: "speaker.wave.2").foregroundStyle(th.muted).frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Cümleyi dinle")
                    }
                }
            }
        }
        .foregroundStyle(th.ink)
        .onAppear { start() }
        .onChange(of: k.c) { _, _ in start() }
    }

    private func start() {
        guard autoplay else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            play += 1
            if store.s.autoSpeak { Speech.say(Db.primaryReading(k)) }
        }
    }
}

struct KanjiDetailView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.dismiss) private var dismiss
    let char: String
    /// Dizinden açıldıysa onu da kapatmak için.
    var onWrite: () -> Void = {}

    var body: some View {
        let th = store.theme
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let k = Db.get(char) {
                        KanjiLesson(k: k, autoplay: true)
                        MasteryPanel(char: char)
                        if Db.hasStrokes(char) {
                            Button {
                                nav.writeChars = [char]
                                nav.tab = .write
                                dismiss()
                                onWrite()
                            } label: {
                                Label("Kendin yaz", systemImage: "pencil.tip")
                            }
                            .buttonStyle(TintButtonStyle(color: th.accent, big: true, expand: true))
                        }
                    } else {
                        Text("Bulunamadı.")
                    }
                }
                .padding(24)
                .frame(maxWidth: 760, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(th.p.bg)
            .navigationTitle("Kanji detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Kapat") { dismiss() } } }
        }
        .foregroundStyle(th.ink)
    }
}

/// Yazılış sekmesi. Sıra: bugün öğrenilenler → yazma tekrarı gelenler → hiç yazılmamışlar → sıradaki yeni kanjiler.
struct WriteView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.horizontalSizeClass) private var hSize
    let chars: [String]?

    @StateObject private var pad = PadModel()
    @State private var queue: [WriteItem] = []
    @State private var idx = 0
    @State private var mode: WriteMode = .guided
    @State private var play = 0
    @State private var done = Set<String>()

    private var current: WriteItem? { queue.indices.contains(idx) ? queue[idx] : nil }

    var body: some View {
        let th = store.theme
        GeometryReader { geo in
            if let item = current, let k = Db.get(item.c) {
                if geo.size.width >= 900 {
                    wide(item, k, th)
                } else {
                    narrow(item, k, th)
                }
            } else {
                Screen(title: "Yazılış", jp: "書") {
                    Text("Şu an yazılacak kanji yok. Bugünkü derste yeni kanji öğrenince burada görünür.")
                        .padding(22).frame(maxWidth: .infinity, alignment: .leading).glassCard()
                }
            }
        }
        .onAppear {
            if queue.isEmpty { reload() }
        }
        .onChange(of: pad.complete) { _, complete in
            guard complete, let item = current else { return }
            store.recordWriting(item.c, mistakes: pad.mistakes, guided: mode == .guided)
            done.insert(item.c)
            if store.s.autoSpeak, let k = Db.get(item.c) { Speech.say(Db.primaryReading(k)) }
        }
    }

    private func reload() {
        queue = chars.map { $0.map { WriteItem(c: $0, reason: nil) } } ?? store.writingQueue()
        done = []
        go(0)
    }

    private func go(_ i: Int) {
        guard queue.indices.contains(i) else { return }
        idx = i
        let c = queue[i].c
        pad.load(c)
        mode = store.s.writing[c]?.state == .review ? .free : .guided
    }

    private func next() {
        if idx + 1 < queue.count {
            go(idx + 1)
        } else if chars != nil {
            nav.writeChars = nil
        } else {
            reload()
        }
    }

    private func info(_ item: WriteItem, _ k: Kanji, _ th: Theme) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let r = item.reason {
                Text(r.rawValue).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 10).frame(height: 26).background(th.accent, in: Capsule())
            }
            HStack(spacing: 14) {
                Text(k.c).font(.kanji(64))
                VStack(alignment: .leading, spacing: 2) {
                    Text(k.meaning).font(.title(21))
                    Text("N\(k.lv) · \(k.st) çizgi").font(.system(size: 13)).foregroundStyle(th.muted)
                }
            }
            Readings(k: k, maxKun: 2, maxOn: 2)
            if let w = Db.wordsFor(k.c).first(where: { $0.w != k.c }) ?? Db.wordsFor(k.c).first {
                Divider()
                Button { Speech.say(w.r) } label: {
                    HStack(spacing: 8) {
                        Text(w.w).font(.kanji(19))
                        Text("\(w.r) · \(w.tr)").font(.system(size: 13)).foregroundStyle(th.muted).multilineTextAlignment(.leading)
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.hit)
            }
        }
        .foregroundStyle(th.ink)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(30)
    }

    private func modeBar(_ th: Theme) -> some View {
        HStack(spacing: 2) {
            ForEach(WriteMode.allCases) { m in
                Button {
                    mode = m
                    pad.clear()
                    if m == .watch { play += 1 }
                } label: {
                    Text(m.rawValue).font(.system(size: 14, weight: mode == m ? .semibold : .regular))
                        .padding(.horizontal, 16).frame(height: 40)
                        .background(mode == m ? th.sel : Color.clear, in: Capsule())
                        .contentShape(Rectangle())
                }
                .buttonStyle(.hit)
                .accessibilityAddTraits(mode == m ? .isSelected : [])
            }
        }
        .foregroundStyle(th.ink)
        .padding(5)
        .glassCapsule()
    }

    private func toolbar(_ th: Theme) -> some View {
        HStack(spacing: 6) {
            if mode == .watch {
                Button { play += 1 } label: { Label("Tekrar oynat", systemImage: "play.fill") }
                    .buttonStyle(TintButtonStyle(color: th.accent))
            } else {
                toolIcon("arrow.uturn.backward", "Geri al", th) { pad.undo() }
                toolIcon("trash", "Temizle", th) { pad.clear() }
                toolIcon("lightbulb", "İpucu", th) { pad.showHint() }
                Divider().frame(height: 28).padding(.horizontal, 6)
                if let miss = pad.miss {
                    Text(miss).font(.system(size: 13, weight: .medium)).foregroundStyle(th.bad).lineLimit(1)
                } else {
                    PadStatus(pad: pad)
                }
                Divider().frame(height: 28).padding(.horizontal, 6)
                Button { next() } label: {
                    HStack(spacing: 4) {
                        Text(pad.complete ? (idx + 1 < queue.count ? "Sonraki" : "Bitir") : "Geç")
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold))
                    }
                }
                .buttonStyle(TintButtonStyle(color: pad.complete ? th.accent : th.muted))
            }
        }
        .padding(.horizontal, 9)
        .frame(height: 64)
        .glassCapsule()
    }

    private func toolIcon(_ icon: String, _ label: String, _ th: Theme, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 19, weight: .medium)).foregroundStyle(th.ink).frame(width: 48, height: 48).contentShape(Rectangle())
        }
        .buttonStyle(.hit)
        .accessibilityLabel(label)
    }

    private func rail(_ th: Theme, vertical: Bool) -> some View {
        let tiles = ForEach(Array(queue.enumerated()), id: \.element.id) { i, item in
            Button { go(i) } label: {
                VStack(spacing: 1) {
                    Text(item.c).font(.kanji(28))
                    if let r = item.reason { Text(r.rawValue).font(.system(size: 11, weight: .medium)).foregroundStyle(th.muted).lineLimit(1) }
                }
                .frame(width: 68, height: 72)
                .background(i == idx ? th.paper : th.sel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(i == idx ? th.accent : Color.clear, lineWidth: 2))
                .overlay(alignment: .topTrailing) {
                    if done.contains(item.c) {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 15)).foregroundStyle(th.accent).padding(4)
                    }
                }
            }
            .buttonStyle(.hit)
            .accessibilityLabel("\(item.c)\(item.reason.map { ", " + $0.rawValue } ?? "")")
            .accessibilityAddTraits(i == idx ? .isSelected : [])
        }
        return Group {
            if vertical {
                VStack(spacing: 10) { tiles }.padding(12)
            } else {
                ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 10) { tiles }.padding(12) }
            }
        }
        .foregroundStyle(th.ink)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .glassCard(30)
    }

    private func wide(_ item: WriteItem, _ k: Kanji, _ th: Theme) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Text("Yazılış").font(.title(20))
                Text("\(idx + 1) / \(queue.count)").font(.system(size: 13, weight: .medium, design: .monospaced)).foregroundStyle(th.muted)
                modeBar(th)
            }
            .padding(.top, 18)
            HStack(alignment: .top, spacing: 18) {
                info(item, k, th).frame(width: 270)
                WritingPad(pad: pad, char: item.c, mode: mode, playKey: play)
                    .frame(maxWidth: 580, maxHeight: .infinity)
                    .frame(maxWidth: .infinity)
                if queue.count > 1 { rail(th, vertical: true) } else { Color.clear.frame(width: 1) }
            }
            .padding(.horizontal, 20)
            toolbar(th).padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func narrow(_ item: WriteItem, _ k: Kanji, _ th: Theme) -> some View {
        Screen(title: "Yazılış", jp: "書", maxWidth: 720) {
            VStack(spacing: 16) {
                modeBar(th)
                info(item, k, th).enter(item.c, x: 28, y: 0)
                WritingPad(pad: pad, char: item.c, mode: mode, playKey: play)
                    .frame(maxWidth: 560)
                ViewThatFits(in: .horizontal) {
                    toolbar(th)
                    toolbar(th).scaleEffect(0.82)
                }
                if queue.count > 1 { rail(th, vertical: false) }
            }
            .frame(maxWidth: .infinity)
        }
    }
}
