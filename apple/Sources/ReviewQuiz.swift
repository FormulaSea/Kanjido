import SwiftUI

/// Tekrar sekmesi: zamanı gelen kartlar.
struct ReviewView: View {
    @EnvironmentObject var store: Store
    @State private var chars: [String]? = nil

    var body: some View {
        Screen(title: "Tekrar", jp: "復習", maxWidth: 720) {
            if let chars {
                ReviewDeck(chars: chars, onDone: nil)
            }
        }
        .onAppear {
            // Kuyruk ekran her açıldığında yeniden hesaplanır.
            if chars == nil { chars = store.dueChars() }
        }
    }
}

/// Kart destesi. Günlük derste de aynı bileşen kullanılır.
struct ReviewDeck: View {
    @EnvironmentObject var store: Store
    let onDone: ((Int) -> Void)?

    @State private var queue: [String]
    @State private var again: [String: Int] = [:]
    @State private var idx = 0
    @State private var reviewed = 0
    @State private var revealed = false
    @State private var tally: [Mark: Int] = [:]

    init(chars: [String], onDone: ((Int) -> Void)?) {
        self.onDone = onDone
        _queue = State(initialValue: chars)
    }

    private func mark(_ m: Mark) {
        let c = queue[idx]
        store.review(c, m)
        reviewed += 1
        tally[m, default: 0] += 1
        // Bilinemeyen kart destenin sonunda bir kez daha gelir.
        if m == .again && again[c, default: 0] < 2 {
            again[c, default: 0] += 1
            queue.append(c)
        }
        idx += 1
        revealed = false
    }

    var body: some View {
        let th = store.theme
        if queue.isEmpty || idx >= queue.count {
            VStack(alignment: .leading, spacing: 12) {
                Text(queue.isEmpty ? "今日はなし" : "お疲れさま").font(.mincho(14)).foregroundStyle(th.accent)
                Text(queue.isEmpty ? "Şu an tekrar edilecek kart yok" : "Tekrar bitti").font(.title(26))
                if reviewed > 0 {
                    HStack(spacing: 24) {
                        tallyView("Bildim", tally[.good, default: 0], th.ok, th)
                        tallyView("Emin değilim", tally[.hard, default: 0], th.warn, th)
                        tallyView("Bilemedim", tally[.again, default: 0], th.bad, th)
                    }
                }
                if let onDone {
                    Button("Devam") { onDone(reviewed) }
                        .buttonStyle(TintButtonStyle(color: th.accent, big: true, expand: true))
                        .padding(.top, 6)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(26)
            .glassCard(32)
            .enter("done")
        } else {
            card(queue[idx], th)
        }
    }

    private func tallyView(_ label: String, _ n: Int, _ color: Color, _ th: Theme) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(n)").font(.title(28))
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(label).font(.system(size: 13)).foregroundStyle(th.muted)
            }
        }
    }

    @ViewBuilder private func card(_ c: String, _ th: Theme) -> some View {
        let k = Db.get(c)
        let word = Db.wordsFor(c).first
        let sentence = Db.sentencesFor(c).first
        let srs = store.s.cards[c]
        let now = Date()
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                Text("\(idx + 1) / \(queue.count)").font(.system(size: 14, weight: .semibold)).monospacedDigit()
                ProgressView(value: Double(idx), total: Double(max(queue.count, 1))).tint(th.accent).animation(Motion.normal, value: idx)
            }
            VStack(spacing: 10) {
                Kicker(text: (srs?.reps ?? 0) == 0 ? "Yeni" : "N\(k?.lv ?? 5)")
                Text(c).font(.kanji(120))
                if revealed, let k {
                    Divider()
                    Text(k.meaning).font(.title(26)).multilineTextAlignment(.center)
                    Readings(k: k)
                    if let word {
                        Button { Speech.say(word.r) } label: {
                            HStack(spacing: 8) {
                                Text(word.w).font(.kanji(21))
                                Text("\(word.r) · \(word.tr)").font(.system(size: 14)).foregroundStyle(th.muted)
                            }
                            .frame(minHeight: 44)
                        }
                        .buttonStyle(.hit)
                    }
                    if let sentence {
                        Ruby(segs: sentence.s, size: 19, highlight: c)
                        Text(sentence.tr).font(.system(size: 14, design: .serif)).italic().foregroundStyle(th.muted)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(26)
            .glassCard(34)
            .enter(idx, x: 28, y: 0)

            if !revealed {
                Button("Göster") {
                    withAnimation(Motion.normal) { revealed = true }
                    if store.s.autoSpeak, let k { Speech.say(Db.primaryReading(k)) }
                }
                .buttonStyle(TintButtonStyle(color: th.accent, big: true, expand: true))
            } else {
                HStack(spacing: 10) {
                    markButton(.again, "Bilemedim", th.bad, srs, now, th)
                    markButton(.hard, "Emin değilim", th.warn, srs, now, th)
                    markButton(.good, "Bildim", th.ok, srs, now, th)
                }
                .enter("marks\(idx)")
            }
        }
    }

    private func markButton(_ m: Mark, _ label: String, _ color: Color, _ srs: SrsCard?, _ now: Date, _ th: Theme) -> some View {
        Button { mark(m) } label: {
            VStack(spacing: 3) {
                HStack(spacing: 6) {
                    Circle().fill(m == .good ? Color.white : color).frame(width: 8, height: 8)
                    Text(label).font(.system(size: 15, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                }
                Text(Fsrs.formatWait(srs, m, now)).font(.system(size: 12, design: .monospaced)).opacity(0.75)
            }
            .foregroundStyle(m == .good ? Color.white : th.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 62)
            .glass(in: RoundedRectangle(cornerRadius: 22, style: .continuous), tint: m == .good ? th.accent : nil, interactive: true)
        }
        .buttonStyle(.hit)
    }
}

/// Anlam, okunuş ve "boşluğa hangi kanji" sorularını sırayla soran bileşen.
struct QuizRunner: View {
    @EnvironmentObject var store: Store
    let level: Int
    var focus: [String] = []
    var count = 10
    var doneLabel = "Bitir"
    let onDone: ((Int) -> Void)?

    @State private var qs: [Question]? = nil
    @State private var idx = 0
    @State private var score = 0
    @State private var picked: String? = nil

    private func build() {
        qs = QuizBuilder().build(level: level, count: count, focus: focus, known: store.known)
        idx = 0
        score = 0
        picked = nil
    }

    private func pick(_ o: String, _ q: Question) {
        guard picked == nil else { return }
        withAnimation(Motion.quick) { picked = o }
        if o == q.answer {
            score += 1
            store.strong(q.kanji.map { String($0) }) // doğru cevap ustalık için o günü sayar
        } else {
            // Yanlış cevaplanan kanji tekrar destesine hemen geri döner.
            store.weak(q.kanji.map { String($0) })
        }
        store.touchDay()
        if store.s.autoSpeak, q.type == .meaning, let k = Db.get(q.kanji) { Speech.say(Db.primaryReading(k)) }
    }

    var body: some View {
        let th = store.theme
        Group {
            if let qs {
                if qs.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Bu seviye için henüz soru yok.")
                        if let onDone { Button(doneLabel) { onDone(0) }.buttonStyle(TintButtonStyle(color: th.accent, expand: true)) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(24).glassCard()
                } else if idx >= qs.count {
                    result(qs.count, th)
                } else {
                    question(qs[idx], qs.count, th)
                }
            } else {
                ProgressView()
            }
        }
        .onAppear { if qs == nil { build() } }
    }

    private func result(_ total: Int, _ th: Theme) -> some View {
        let pct = Int((Double(score) / Double(max(total, 1)) * 100).rounded())
        return VStack(alignment: .leading, spacing: 10) {
            Text(pct >= 80 ? "見事" : (pct >= 50 ? "いいね" : "もう一度")).font(.mincho(14)).foregroundStyle(th.accent)
            Text("\(score) / \(total) doğru").font(.title(28))
            Text("%\(pct)").font(.system(size: 14, weight: .semibold, design: .monospaced)).foregroundStyle(th.muted)
            HStack(spacing: 10) {
                Button("Yeniden") { build() }.buttonStyle(GlassButtonStyle(ink: th.ink, big: true))
                if let onDone {
                    Button(doneLabel) { onDone(score) }.buttonStyle(TintButtonStyle(color: th.accent, big: true, expand: true))
                }
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(26)
        .glassCard(32)
        .enter("result")
    }

    @ViewBuilder private func question(_ q: Question, _ total: Int, _ th: Theme) -> some View {
        let answered = picked != nil
        let right = picked == q.answer
        let title: String = {
            switch q.type {
            case .meaning: return "Bu kanji ne anlama gelir?"
            case .reading: return "Altı çizili kelime nasıl okunur?"
            case .kanji: return "Boşluğa hangi kanji gelir?"
            }
        }()
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Text("\(idx + 1) / \(total)").font(.system(size: 14, weight: .semibold)).monospacedDigit()
                ProgressView(value: Double(idx), total: Double(total)).tint(th.accent).animation(Motion.normal, value: idx)
                Text("\(score) ✓").font(.system(size: 13, weight: .semibold, design: .monospaced)).foregroundStyle(th.ok)
            }
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.title(21)).accessibilityAddTraits(.isHeader)
                if let s = q.sentence {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Ruby(segs: s.s, size: 32,
                                 underline: q.type == .reading ? q.target : nil,
                                 blank: q.type == .kanji ? q.target : nil,
                                 blankFill: answered ? s.s[q.target].t : nil,
                                 blankColor: answered ? (right ? th.ok : th.bad) : nil,
                                 quiz: true)
                            if answered {
                                if q.type == .reading { Text(q.answer).font(.kana(16, bold: true)).foregroundStyle(right ? th.ok : th.bad) }
                                Text(s.tr).font(.system(size: 16, design: .serif)).italic().foregroundStyle(th.muted)
                            }
                        }
                        Spacer()
                        if answered {
                            Button { Speech.say(s.plain) } label: {
                                Image(systemName: "speaker.wave.2").foregroundStyle(th.muted).frame(width: 44, height: 44)
                            }
                            .accessibilityLabel("Cümleyi dinle")
                        }
                    }
                } else {
                    VStack(spacing: 10) {
                        Text(q.kanji).font(.kanji(110))
                        if answered, let k = Db.get(q.kanji) { Readings(k: k, maxKun: 2, maxOn: 2) }
                    }
                    .frame(maxWidth: .infinity)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                    ForEach(q.options, id: \.self) { o in
                        option(o, q, answered, th)
                    }
                }
            }
            .padding(26)
            .glassCard(34)
            .enter(idx, x: 28, y: 0)

            if answered {
                Button(idx == total - 1 ? "Sonucu gör" : "Sonraki") {
                    idx += 1
                    picked = nil
                }
                .buttonStyle(TintButtonStyle(color: th.accent, big: true, expand: true))
            }
        }
    }

    private func option(_ o: String, _ q: Question, _ answered: Bool, _ th: Theme) -> some View {
        let correct = answered && o == q.answer
        let wrong = answered && o == picked && o != q.answer
        let note = q.notes.first { $0.c == o }
        let isKana = o.unicodeScalars.contains { $0.value >= 0x3040 && $0.value <= 0x30ff }
        return Button { pick(o, q) } label: {
            VStack(spacing: 3) {
                if q.type == .kanji {
                    Text(o).font(.kanji(54))
                    if answered, let note { Text("\(note.reading) · \(note.meaning)").font(.system(size: 12)).foregroundStyle(th.muted).lineLimit(1).minimumScaleFactor(0.7) }
                } else if isKana {
                    Text(o).font(.kana(20, bold: true))
                } else {
                    Text(o).font(.system(size: 17, weight: .semibold)).multilineTextAlignment(.center)
                }
            }
            .foregroundStyle(th.ink)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: q.type == .kanji ? 128 : 72)
            .background((correct ? th.ok.opacity(0.22) : (wrong ? th.bad.opacity(0.2) : th.sel)), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(correct ? th.ok : (wrong ? th.bad : Color.clear), lineWidth: 2))
            .overlay(alignment: .topTrailing) {
                if correct { Image(systemName: "checkmark.circle.fill").foregroundStyle(th.ok).padding(8) }
                if wrong { Image(systemName: "xmark.circle.fill").foregroundStyle(th.bad).padding(8) }
            }
            .opacity(answered && !correct && !wrong ? 0.55 : 1)
        }
        .buttonStyle(.hit)
        .disabled(answered)
        .accessibilityLabel(o + (correct ? ", doğru" : (wrong ? ", yanlış" : "")))
    }
}
