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
            Scenery(p: th.p, accent: th.accent, showPath: false, style: store.s.background).opacity(0.7).ignoresSafeArea()
            VStack(spacing: 0) {
                header(th)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let s = ses {
                            if let note = s.note, s.step <= .learn {
                                Text(note).font(.system(size: 13)).foregroundStyle(th.muted)
                            }
                            VStack(alignment: .leading, spacing: 16) { stepBody(s, th) }
                                .enter(s.step, x: 28, y: 0)
                        }
                    }
                    .frame(maxWidth: 820, alignment: .leading)
                    .padding(.horizontal, hSize == .regular ? 28 : 16)
                    .padding(.vertical, 18)
                    .frame(maxWidth: .infinity)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)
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
            .animation(Motion.slide, value: step)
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
                .enter(k.c, x: 28, y: 0)
            Button("Zaten biliyorum") {
                guard let s = store.skipInSession(k.c) else { return }
                ses = s
                let rest = kanji(s)
                if rest.isEmpty { go(.review) } else { i = min(idx, rest.count - 1) }
            }
            .buttonStyle(GlassButtonStyle(ink: th.ink, expand: true))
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
            .enter(k.c, x: 28, y: 0)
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
                if !list.isEmpty {
                    Text("Yeni kanjiler yarın tekrar sorulacak. Üç farklı günde hatırladığın kanji \"biliniyor\" olur.")
                        .font(.system(size: 14)).foregroundStyle(th.muted)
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
    @State private var picker = false
    @State private var editingName = false
    @State private var nameDraft = ""

    var body: some View {
        let th = store.theme
        let learned = levels.reduce(0) { $0 + store.knownIn($1.lv) }
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 16) {
                        Button { picker = true } label: {
                            AvatarView(avatar: store.s.avatar, size: 84)
                                .overlay(alignment: .bottomTrailing) {
                                    Image(systemName: "pencil").font(.system(size: 12, weight: .bold)).foregroundStyle(th.paper)
                                        .frame(width: 28, height: 28).background(th.ink, in: Circle())
                                        .overlay(Circle().stroke(th.p.bg, lineWidth: 2))
                                }
                        }
                        .buttonStyle(.hit)
                        .accessibilityLabel("Profil resmini değiştir")
                        VStack(alignment: .leading, spacing: 4) {
                            Button {
                                nameDraft = store.s.name
                                editingName = true
                            } label: {
                                HStack(spacing: 6) {
                                    Text(store.s.name).font(.title(24)).lineLimit(1)
                                    Image(systemName: "pencil").font(.system(size: 14)).foregroundStyle(th.muted)
                                }
                            }
                            .buttonStyle(.hit)
                            .accessibilityLabel("Adını değiştir: \(store.s.name)")
                            Text("N\(store.s.level) · \(levelName(store.s.level))").font(.system(size: 14)).foregroundStyle(th.muted)
                        }
                        Spacer()
                        Hanko(days: store.streak)
                    }
                    .padding(.vertical, 6)
                    HStack(spacing: 0) {
                        stat("\(learned)", "bilinen kanji", th)
                        stat("\(store.s.cards.count)", "destedeki kart", th)
                        stat("\(store.s.writing.count)", "yazılan kanji", th)
                        stat("\(store.s.days.count)", "çalışılan gün", th)
                    }
                    Heatmap(days: store.s.days).padding(.vertical, 4)
                }
                Section("Arka plan") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 10)], spacing: 10) {
                        ForEach(backdrops) { b in
                            let sel = store.s.background == b.id
                            Button { store.s.background = b.id } label: {
                                ZStack(alignment: .bottomLeading) {
                                    Scenery(p: th.p, accent: th.accent, showPath: false, style: b.id)
                                    HStack(spacing: 5) {
                                        Text(b.name).font(.system(size: 13, weight: .semibold))
                                        Text(b.jp).font(.mincho(11)).opacity(0.75)
                                    }
                                    .foregroundStyle(th.ink)
                                    .padding(.horizontal, 9).frame(height: 26)
                                    .background(th.paper.opacity(0.85), in: Capsule())
                                    .padding(7)
                                }
                                .frame(height: 96)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(sel ? th.accent : th.line, lineWidth: sel ? 3 : 1))
                            }
                            .buttonStyle(.hit)
                            .accessibilityLabel("\(b.name) arka planı")
                            .accessibilityAddTraits(sel ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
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
                            .buttonStyle(.hit)
                            .accessibilityLabel("\(p.name) teması")
                            .accessibilityAddTraits(sel ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                    if !th.p.accents.isEmpty {
                        HStack(spacing: 10) {
                            Text("Vurgu")
                            Spacer()
                            ForEach(Array(th.p.accents.enumerated()), id: \.offset) { i, a in
                                Button { store.s.accent = i } label: {
                                    Circle().fill(a.color).frame(width: 28, height: 28)
                                        .padding(4)
                                        .overlay(Circle().stroke(i == store.s.accent ? th.ink : Color.clear, lineWidth: 2))
                                }
                                .buttonStyle(.hit)
                                .accessibilityLabel(a.name)
                                .accessibilityAddTraits(i == store.s.accent ? .isSelected : [])
                            }
                        }
                    }
                }
                Section("Çalışma") {
                    Stepper(value: $store.s.dailyNew, in: 1...50) {
                        HStack {
                            Text("Günlük yeni kanji")
                            Spacer()
                            Text("\(store.s.dailyNew)").font(.system(size: 17, weight: .semibold, design: .rounded)).foregroundStyle(th.accent)
                        }
                    }
                    HStack(spacing: 8) {
                        ForEach([3, 5, 10, 15, 20, 30], id: \.self) { n in
                            Button { store.s.dailyNew = n } label: {
                                Text("\(n)").font(.system(size: 14, weight: store.s.dailyNew == n ? .semibold : .regular))
                                    .foregroundStyle(store.s.dailyNew == n ? Color.white : th.ink)
                                    .frame(maxWidth: .infinity).frame(height: 36)
                                    .background(store.s.dailyNew == n ? th.accent : th.ink.opacity(0.07), in: Capsule())
                            }
                            .buttonStyle(.hit)
                            .accessibilityAddTraits(store.s.dailyNew == n ? .isSelected : [])
                        }
                    }
                    if store.s.dailyNew > 10 {
                        Text("Günde \(store.s.dailyNew) yeni kanji, birkaç hafta içinde her gün yüzlerce tekrar demek. Tekrar birikirse uygulama yeni kanji sayısını kendiliğinden azaltır.")
                            .font(.footnote).foregroundStyle(th.muted)
                    }
                    Picker("Çalışılan seviye", selection: $store.s.level) {
                        ForEach(levels, id: \.lv) { l in Text("N\(l.lv) · \(l.name)").tag(l.lv) }
                    }
                    Toggle("Furigana (ふりがな)", isOn: $store.s.furigana)
                }
                Section("Kalem") {
                    Picker("Kalınlık", selection: $store.s.penSize) {
                        Text("İnce").tag(0)
                        Text("Orta").tag(1)
                        Text("Kalın").tag(2)
                    }
                    .pickerStyle(.segmented)
                }
                Section("Ses") {
                    Picker("Okuma hızı", selection: $store.s.speechRate) {
                        ForEach(0..<Speech.rateNames.count, id: \.self) { i in Text(Speech.rateNames[i]).tag(i) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: store.s.speechRate) { _, _ in Speech.say("日本語を勉強します。") }
                    Toggle("Okunuşu otomatik seslendir", isOn: $store.s.autoSpeak)
                    Button("Dinle: 日本語を勉強します。") { Speech.say("日本語を勉強します。") }
                }
                Section("Hakkında") {
                    Text("Kanji listesi ve okunuşlar: KANJIDIC (EDRDG, CC BY-SA 4.0), kanji-data (MIT). JLPT seviyeleri: Jonathan Waller (CC BY). Yazılış sırası: KanjiVG, Ulrich Apel (CC BY-SA 3.0). Yazı tipleri: Klee One, BIZ UDPGothic, Noto Serif JP (SIL OFL 1.1).")
                        .font(.footnote).foregroundStyle(.secondary)
                    LabeledContent("Sürüm", value: (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "")
                }
            }
            .onAppear { if Demo.has("-avatars") { picker = true } }
            .navigationTitle("Profil ve ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
            .sheet(isPresented: $picker) {
                AvatarPickerView().environmentObject(store)
            }
            .alert("Adın", isPresented: $editingName) {
                TextField("Adın", text: $nameDraft).textInputAutocapitalization(.words)
                Button("Vazgeç", role: .cancel) {}
                Button("Kaydet") {
                    let t = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !t.isEmpty { store.s.name = String(t.prefix(24)) }
                }
            }
        }
        .tint(th.accent)
    }

    private func stat(_ n: String, _ label: String, _ th: Theme) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(n).font(.title(22))
            Text(label).font(.system(size: 12)).foregroundStyle(th.muted).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Son haftaların çalışma ısı haritası.
struct Heatmap: View {
    @EnvironmentObject var store: Store
    let days: [String: Int]
    var weeks = 20

    var body: some View {
        let th = store.theme
        let cal = Calendar(identifier: .iso8601)
        let today = cal.startOfDay(for: Date())
        let weekday = (cal.component(.weekday, from: today) + 5) % 7 // Pazartesi = 0
        let start = cal.date(byAdding: .day, value: -((weeks - 1) * 7 + weekday), to: today) ?? today
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                let gap: CGFloat = 3
                let cell = min(16, (geo.size.width - gap * CGFloat(weeks - 1)) / CGFloat(weeks))
                HStack(spacing: gap) {
                    ForEach(0..<weeks, id: \.self) { w in
                        VStack(spacing: gap) {
                            ForEach(0..<7, id: \.self) { d in
                                let day = cal.date(byAdding: .day, value: w * 7 + d, to: start) ?? today
                                let n = days[dayKey(day)] ?? 0
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(day > today ? Color.clear : color(n, th))
                                    .frame(width: cell, height: cell)
                            }
                        }
                    }
                }
            }
            .frame(height: 7 * 16 + 6 * 3)
            HStack(spacing: 4) {
                Text("Son \(weeks) hafta").font(.system(size: 12)).foregroundStyle(th.muted)
                Spacer()
                Text("Az").font(.system(size: 11)).foregroundStyle(th.muted)
                ForEach([0, 3, 10, 20, 40], id: \.self) { n in
                    RoundedRectangle(cornerRadius: 2).fill(color(n, th)).frame(width: 10, height: 10)
                }
                Text("Çok").font(.system(size: 11)).foregroundStyle(th.muted)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Çalışma takvimi: son \(weeks) haftada \(days.count) gün çalışıldı")
    }

    private func color(_ n: Int, _ th: Theme) -> Color {
        if n <= 0 { return th.ink.opacity(0.08) }
        let f = n >= 30 ? 1.0 : (n >= 15 ? 0.75 : (n >= 5 ? 0.5 : 0.28))
        return th.accent.opacity(0.2 + 0.8 * f)
    }
}

/// Profil resmi seçici: manzaralar, kültür ögeleri, sevilen kanji mührü.
struct AvatarPickerView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var a = AvatarChoice()
    private static let fav = ["道", "心", "夢", "空", "花", "山", "月", "火", "水", "力", "愛", "風"]

    var body: some View {
        let th = store.theme
        let learned = store.s.cards.keys.sorted().filter { !Self.fav.contains($0) }.prefix(24)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(spacing: 8) {
                        AvatarView(avatar: a, size: 124)
                        Text(a.kind == "kanji" ? "「\(a.kanji)」" : (avatarInfo(a.kind)?.sub ?? ""))
                            .font(.kana(14)).foregroundStyle(th.muted)
                    }
                    .frame(maxWidth: .infinity)
                    Kicker(text: "Manzaralar", jp: "風景")
                    grid(landscapeAvatars, th)
                    Kicker(text: "Kültür", jp: "文化")
                    grid(cultureAvatars, th)
                    Kicker(text: "Sevdiğin kanji", jp: "好きな字")
                    FlowLayout(spacing: 8, lineSpacing: 8) {
                        ForEach(Self.fav + Array(learned), id: \.self) { c in
                            let sel = a.kind == "kanji" && a.kanji == c
                            Button {
                                a.kind = "kanji"
                                a.kanji = c
                            } label: {
                                Text(c).font(.kanji(26)).foregroundStyle(th.ink)
                                    .frame(width: 52, height: 52)
                                    .background(th.paper, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(sel ? th.accent : th.line, lineWidth: sel ? 2.5 : 1))
                            }
                            .buttonStyle(.hit)
                            .accessibilityAddTraits(sel ? .isSelected : [])
                        }
                    }
                    Text("Mühür rengi").font(.system(size: 13, weight: .medium)).foregroundStyle(th.muted)
                    HStack(spacing: 12) {
                        ForEach(avatarTints, id: \.0) { item in
                            let sel = a.tint == item.0
                            Button {
                                a.tint = item.0
                                a.kind = "kanji"
                            } label: {
                                Circle().fill(item.1.bg).overlay(Circle().stroke(item.1.ring, lineWidth: 1))
                                    .frame(width: 34, height: 34).padding(4)
                                    .overlay(Circle().stroke(sel ? th.ink : Color.clear, lineWidth: 2))
                            }
                            .buttonStyle(.hit)
                            .accessibilityLabel(item.1.name)
                            .accessibilityAddTraits(sel ? .isSelected : [])
                        }
                    }
                }
                .padding(24)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(th.p.bg)
            .navigationTitle("Profil resmi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        store.s.avatar = a
                        dismiss()
                    }
                }
            }
            .onAppear { a = store.s.avatar }
        }
        .foregroundStyle(th.ink)
        .tint(th.accent)
    }

    private func grid(_ items: [AvatarInfo], _ th: Theme) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 12)], spacing: 14) {
            ForEach(items, id: \.id) { info in
                let sel = a.kind == info.id
                Button { a.kind = info.id } label: {
                    VStack(spacing: 5) {
                        AvatarView(avatar: AvatarChoice(kind: info.id, kanji: a.kanji, tint: a.tint), size: 70)
                            .padding(3)
                            .overlay(Circle().stroke(sel ? th.accent : Color.clear, lineWidth: 2.5))
                        Text(info.short).font(.system(size: 12, weight: sel ? .semibold : .regular)).foregroundStyle(sel ? th.ink : th.muted)
                    }
                }
                .buttonStyle(.hit)
                .accessibilityLabel(info.name)
                .accessibilityAddTraits(sel ? .isSelected : [])
            }
        }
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
                        Text("20 · çok yoğun").tag(20)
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
