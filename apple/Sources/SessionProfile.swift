import SwiftUI

/// Günlük ders: Öğren → Yaz → Tekrar → Test → Bitti.
/// Tüm adımlar tek ekranda sırayla ilerler; yarıda kalırsa aynı adımdan sürer.
struct SessionView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var hSize

    @StateObject private var pad = PadModel()
    @State private var ses: SessionData? = nil
    @State private var i = 0
    @State private var written = false
    @State private var reviewed = 0
    @State private var quizScore: Int? = nil
    @State private var dueSnapshot: [String] = []

    private static let steps: [(SessionStep, String, String)] = [(.learn, "Öğren", "学"), (.write, "Yaz", "書"), (.review, "Tekrar", "復"), (.quiz, "Test", "試")]

    private func go(_ step: SessionStep) {
        guard var s = ses else { return }
        if step > .learn { store.introduce(s.kanji) } // yeni kanjiler tekrar destesine girer
        store.setStep(step)
        s.step = step
        i = 0
        written = false
        if step == .review { dueSnapshot = store.dueChars() } // kuyruk bu adıma girildiği anda hesaplanır
        ses = s
        if step == .write, let c = writable(s).first { pad.load(c) }
    }

    private func kanji(_ s: SessionData) -> [String] { s.kanji.filter { Db.get($0) != nil } }
    private func writable(_ s: SessionData) -> [String] { kanji(s).filter { Db.hasStrokes($0) } }

    var body: some View {
        let th = store.theme
        ZStack {
            th.p.bg.ignoresSafeArea()
            Scenery(p: th.p, accent: th.accent, showPath: false).opacity(0.7).ignoresSafeArea()
            VStack(spacing: 0) {
                header(th)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let s = ses {
                            if let note = s.note, s.step <= .learn {
                                Text(note).font(.system(size: 13)).foregroundStyle(th.muted)
                            }
                            stepBody(s, th)
                        }
                    }
                    .frame(maxWidth: 820, alignment: .leading)
                    .padding(.horizontal, hSize == .regular ? 28 : 16)
                    .padding(.vertical, 18)
                    .frame(maxWidth: .infinity)
                }
                .scrollIndicators(.hidden)
            }
        }
        .foregroundStyle(th.ink)
        .onAppear {
            guard ses == nil else { return }
            var s = store.startSession()
            // Öğrenilecek ya da yazılacak bir şey yoksa ilgili adımı atla.
            if s.step == .learn && kanji(s).isEmpty { s.step = .review }
            if s.step == .write && writable(s).isEmpty { s.step = .review }
            if s.step == .review { dueSnapshot = store.dueChars() }
            ses = s
            if s.step == .write, let c = writable(s).first { pad.load(c) }
        }
        .onChange(of: pad.complete) { _, complete in
            guard complete, let s = ses, s.step == .write else { return }
            let list = writable(s)
            guard list.indices.contains(i) else { return }
            store.recordWriting(list[i], mistakes: pad.mistakes, guided: true)
            if store.s.autoSpeak, let k = Db.get(list[i]) { Speech.say(Db.primaryReading(k)) }
            written = true
        }
    }

    private func header(_ th: Theme) -> some View {
        let step = ses?.step ?? .learn
        return HStack(spacing: 12) {
            IconGlassButton(icon: "xmark", label: "Dersi kapat", ink: th.ink) { dismiss() }
            Spacer(minLength: 0)
            HStack(spacing: 2) {
                ForEach(SessionView.steps, id: \.0) { item in
                    let done = item.0 < step
                    let now = item.0 == step
                    HStack(spacing: 7) {
                        if done {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(th.accent)
                        } else {
                            Text(item.2).font(.mincho(13)).foregroundStyle(now ? th.accent : th.muted)
                        }
                        if now || hSize == .regular {
                            Text(item.1).font(.system(size: 14, weight: now ? .semibold : .regular)).foregroundStyle(now ? th.ink : th.muted)
                        }
                    }
                    .padding(.horizontal, 12).frame(height: 40)
                    .background(now ? th.sel : Color.clear, in: Capsule())
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(now ? .isSelected : [])
                }
            }
            .padding(6)
            .glassCapsule()
            Spacer(minLength: 0)
            Color.clear.frame(width: 48, height: 48)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }

    @ViewBuilder private func stepBody(_ s: SessionData, _ th: Theme) -> some View {
        let list = kanji(s)
        let wl = writable(s)
        switch s.step {
        case .learn:
            learn(list, th)
        case .write:
            write(wl, th)
        case .review:
            ReviewDeck(chars: dueSnapshot) { n in
                reviewed = n
                go(.quiz)
            }
            .id(dueSnapshot)
        case .quiz:
            QuizRunner(level: store.s.level, focus: list, count: list.isEmpty ? 8 : min(10, max(5, list.count + 4)), doneLabel: "Dersi bitir") { score in
                quizScore = score
                go(.done)
            }
        case .done:
            finished(list, th)
        }
    }

    private func counter(_ label: String, _ n: Int, _ th: Theme) -> some View {
        HStack(spacing: 6) {
            Kicker(text: label)
            Spacer()
            ForEach(0..<n, id: \.self) { j in
                Capsule().fill(j <= i ? th.ink : th.ink.opacity(0.15)).frame(width: 16, height: 4)
            }
            Text("\(i + 1)/\(n)").font(.system(size: 13, weight: .medium, design: .monospaced)).foregroundStyle(th.muted)
        }
    }

    @ViewBuilder private func learn(_ list: [String], _ th: Theme) -> some View {
        let idx = min(i, max(list.count - 1, 0))
        if let k = Db.get(list.indices.contains(idx) ? list[idx] : "") {
            let last = idx >= list.count - 1
            counter("Yeni kanji", list.count, th)
            KanjiLesson(k: k, autoplay: true, compact: true)
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard(34)
            HStack(spacing: 10) {
                if idx > 0 {
                    Button("Önceki") { i = idx - 1 }.buttonStyle(GlassButtonStyle(ink: th.ink, big: true))
                }
                Button(last ? "Yazmaya geç" : "Sonraki kanji") {
                    if last { go(writable(ses ?? SessionData(date: "", kanji: [], step: .learn)).isEmpty ? .review : .write) } else { i = idx + 1 }
                }
                .buttonStyle(TintButtonStyle(color: th.accent, big: true, expand: true))
            }
        }
    }

    @ViewBuilder private func write(_ list: [String], _ th: Theme) -> some View {
        let idx = min(i, max(list.count - 1, 0))
        if let k = Db.get(list.indices.contains(idx) ? list[idx] : "") {
            let last = idx >= list.count - 1
            counter("Yazılış", list.count, th)
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Text(k.meaning).font(.title(22))
                    Text("\(k.st) çizgi").font(.system(size: 13, design: .monospaced)).foregroundStyle(th.muted)
                }
                Readings(k: k, maxKun: 2, maxOn: 2)
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading).glassCard(30)
            WritingPad(pad: pad, char: k.c, mode: .guided)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            HStack(spacing: 10) {
                IconGlassButton(icon: "arrow.uturn.backward", label: "Geri al", ink: th.ink, size: 54) { pad.undo(); written = false }
                IconGlassButton(icon: written ? "arrow.counterclockwise" : "lightbulb", label: written ? "Tekrar yaz" : "İpucu", ink: th.ink, size: 54) {
                    if written { pad.clear(); written = false } else { pad.showHint() }
                }
                if let miss = pad.miss {
                    Text(miss).font(.system(size: 13, weight: .medium)).foregroundStyle(th.bad)
                } else {
                    PadStatus(pad: pad)
                }
                Spacer(minLength: 0)
                Button(written ? (last ? "Tekrara geç" : "Sonraki") : "Geç") {
                    if last {
                        go(.review)
                    } else {
                        i = idx + 1
                        written = false
                        pad.load(list[idx + 1])
                    }
                }
                .buttonStyle(TintButtonStyle(color: written ? th.accent : th.muted, big: true))
            }
        }
    }

    private func finished(_ list: [String], _ th: Theme) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("今日の稽古 · おわり").font(.mincho(14)).foregroundStyle(th.accent)
                    Spacer()
                    Hanko(days: store.streak)
                }
                Text("Bugünlük tamam").font(.title(30))
                if !list.isEmpty {
                    FlowLayout(spacing: 8, lineSpacing: 8) {
                        ForEach(list, id: \.self) { c in
                            Text(c).font(.kanji(28)).frame(width: 52, height: 52)
                                .background(th.paper, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }
                HStack(spacing: 28) {
                    stat("\(list.count)", "yeni kanji", th)
                    stat("\(reviewed)", "tekrar", th)
                    stat(quizScore.map { "\($0)" } ?? "—", "doğru cevap", th)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(26)
            .glassCard(34)
            Button("Ana sayfaya dön") { dismiss() }
                .buttonStyle(TintButtonStyle(color: th.accent, big: true, expand: true))
            Button("Birkaç kanji daha") {
                let next = store.extraSession(3)
                guard !next.kanji.isEmpty else { return }
                i = 0
                reviewed = 0
                quizScore = nil
                ses = next
            }
            .buttonStyle(GlassButtonStyle(ink: th.ink, expand: true))
        }
    }

    private func stat(_ n: String, _ label: String, _ th: Theme) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(n).font(.title(26))
            Text(label).font(.system(size: 13)).foregroundStyle(th.muted)
        }
    }
}

struct ProfileView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let th = store.theme
        let learned = levels.reduce(0) { $0 + store.learnedIn($1.lv) }
        NavigationStack {
            Form {
                Section("Profil") {
                    HStack {
                        Text("Ad")
                        TextField("Adın", text: Binding(get: { store.s.name }, set: { v in
                            let t = String(v.prefix(24))
                            if !t.trimmingCharacters(in: .whitespaces).isEmpty { store.s.name = t }
                        }))
                        .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Öğrenilen kanji", value: "\(learned)")
                    LabeledContent("Destedeki kart", value: "\(store.s.cards.count)")
                    LabeledContent("Seri", value: "\(store.streak) gün")
                }
                Section("Tema") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 78), spacing: 10)], spacing: 10) {
                        ForEach(themes) { p in
                            let sel = p.id == store.s.themeId
                            Button { store.s.themeId = p.id } label: {
                                VStack(spacing: 4) {
                                    Text(p.jp).font(.kanji(28)).foregroundStyle(p.ink)
                                    Capsule().fill(p.fixedAccent ?? p.accents.first?.color ?? p.ink).frame(width: 22, height: 4)
                                    Text(p.name).font(.system(size: 12, weight: sel ? .semibold : .regular)).foregroundStyle(p.ink)
                                }
                                .frame(maxWidth: .infinity).frame(height: 84)
                                .background(LinearGradient(colors: [p.sky1, p.sky2], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(sel ? th.accent : p.line, lineWidth: sel ? 2.5 : 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(p.name) teması")
                            .accessibilityAddTraits(sel ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                    if !th.p.accents.isEmpty {
                        HStack(spacing: 12) {
                            Text("Vurgu")
                            Spacer()
                            ForEach(Array(th.p.accents.enumerated()), id: \.offset) { i, a in
                                Button { store.s.accent = i } label: {
                                    Circle().fill(a.color).frame(width: 28, height: 28)
                                        .padding(4)
                                        .overlay(Circle().stroke(i == store.s.accent ? th.ink : Color.clear, lineWidth: 2))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(a.name)
                                .accessibilityAddTraits(i == store.s.accent ? .isSelected : [])
                            }
                        }
                    }
                }
                Section("Çalışma") {
                    Picker("Günlük yeni kanji", selection: $store.s.dailyNew) {
                        Text("3").tag(3)
                        Text("5").tag(5)
                        Text("10").tag(10)
                    }
                    Picker("Çalışılan seviye", selection: $store.s.level) {
                        ForEach(levels, id: \.lv) { l in Text("N\(l.lv) · \(l.name)").tag(l.lv) }
                    }
                    Toggle("Furigana (ふりがな)", isOn: $store.s.furigana)
                    Toggle("Okunuşu otomatik seslendir", isOn: $store.s.autoSpeak)
                }
                Section("Hakkında") {
                    Text("Kanji listesi ve okunuşlar: KANJIDIC (EDRDG, CC BY-SA 4.0), kanji-data (MIT). JLPT seviyeleri: Jonathan Waller (CC BY). Yazılış sırası: KanjiVG, Ulrich Apel (CC BY-SA 3.0). Yazı tipleri: Klee One, BIZ UDPGothic, Noto Serif JP (SIL OFL 1.1).")
                        .font(.footnote).foregroundStyle(.secondary)
                    LabeledContent("Sürüm", value: (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "")
                }
            }
            .navigationTitle("Profil ve ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }
        .tint(th.accent)
    }
}

/// İlk açılış: ad, başlangıç seviyesi, günlük yeni kanji.
struct WelcomeView: View {
    @EnvironmentObject var store: Store
    @State private var name = ""
    @State private var level = 5
    @State private var daily = 5
    @FocusState private var focused: Bool

    private func start() {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return }
        var x = store.s
        x.name = String(n.prefix(24))
        x.level = level
        x.dailyNew = daily
        store.s = x
    }

    var body: some View {
        let th = store.theme
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    LogoMark()
                    Text("Kanjidō").font(.title(20))
                    Text("漢字道").font(.mincho(13)).foregroundStyle(th.muted)
                }
                Text("ようこそ").font(.mincho(14)).foregroundStyle(th.accent)
                Text("Kanji yoluna hoş geldin").font(.title(30)).accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Adın").font(.system(size: 13, weight: .medium)).foregroundStyle(th.muted)
                    TextField("Adın", text: $name)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                        .focused($focused)
                        .onSubmit(start)
                        .font(.system(size: 18))
                        .padding(.horizontal, 16).frame(height: 52)
                        .background(th.paper, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Nereden başlıyorsun?").font(.system(size: 13, weight: .medium)).foregroundStyle(th.muted)
                    Picker("Seviye", selection: $level) {
                        ForEach(levels, id: \.lv) { l in Text("N\(l.lv)").tag(l.lv) }
                    }
                    .pickerStyle(.segmented)
                    Text(levelName(level)).font(.system(size: 13)).foregroundStyle(th.muted)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Günde kaç yeni kanji?").font(.system(size: 13, weight: .medium)).foregroundStyle(th.muted)
                    Picker("Günlük", selection: $daily) {
                        Text("3 · rahat").tag(3)
                        Text("5 · dengeli").tag(5)
                        Text("10 · yoğun").tag(10)
                    }
                    .pickerStyle(.segmented)
                }
                Button("Başla", action: start)
                    .buttonStyle(TintButtonStyle(color: th.accent, big: true, expand: true))
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .padding(.top, 6)
            }
            .foregroundStyle(th.ink)
            .padding(28)
            .frame(maxWidth: 520)
            .glassCard(36)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .onAppear { focused = true }
    }
}
