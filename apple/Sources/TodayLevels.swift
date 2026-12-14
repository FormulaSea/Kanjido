import SwiftUI

private func todayString() -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "tr_TR")
    f.dateFormat = "EEEE, d MMMM"
    return f.string(from: Date())
}

struct TodayView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.horizontalSizeClass) private var hSize

    var body: some View {
        let greeting = store.s.days.isEmpty ? "Hoş geldin, \(store.s.name)" : "Tekrar hoş geldin, \(store.s.name)"
        GeometryReader { geo in
            page(greeting, twoColumns: geo.size.width >= 860)
        }
    }

    private func page(_ greeting: String, twoColumns: Bool) -> some View {
        Screen(title: greeting, subtitle: todayString(), maxWidth: 980) {
            if twoColumns {
                HStack(alignment: .top, spacing: 18) {
                    VStack(spacing: 16) {
                        lessonCard
                        stats
                    }
                    .frame(maxWidth: 520)
                    Spacer(minLength: 0)
                    kanjiCard.frame(width: 360)
                }
            } else {
                lessonCard
                stats
                kanjiCard
            }
        }
    }

    private var lessonCard: some View {
        let th = store.theme
        let ses = store.todaysSession
        let due = store.dueChars().count
        let newCount = Planner.newCountToday(dailyNew: store.s.dailyNew, due: due, recent: store.s.recent).0
        let done = ses?.step == .done
        let headline: String = {
            if done { return "Bugünlük tamam" }
            if let ses { return "Adım \(min(ses.step.rawValue + 1, 4)) / 4 · devam et" }
            return "\(newCount) yeni kanji · \(due) tekrar"
        }()
        return VStack(alignment: .leading, spacing: 14) {
            Kicker(text: "Bugünkü ders", jp: "今日の稽古")
            Text(headline).font(.title(27))
            HStack(spacing: 8) {
                ForEach([("学", "Öğren"), ("書", "Yaz"), ("復", "Tekrar"), ("試", "Test")], id: \.0) { item in
                    HStack(spacing: 5) {
                        Text(item.0).font(.mincho(13)).foregroundStyle(th.accent)
                        Text(item.1).font(.system(size: 13, weight: .medium))
                    }
                    .padding(.horizontal, 11).frame(height: 32)
                    .background(th.sel, in: Capsule())
                }
            }
            Button {
                nav.showSession = true
            } label: {
                Label(done ? "Özeti gör" : (ses == nil ? "Başla" : "Devam et"), systemImage: done ? "checkmark" : "play.fill")
            }
            .buttonStyle(TintButtonStyle(color: th.accent, big: true))
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(26)
        .glassCard(32)
    }

    private var stats: some View {
        let th = store.theme
        let list = Db.ofLevel(store.s.level)
        let pct = list.isEmpty ? 0 : Double(store.learnedIn(store.s.level)) / Double(list.count)
        let queue = store.writingQueue(max: 6)
        return HStack(spacing: 16) {
            Button { nav.tab = .levels } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("N\(store.s.level) · \(levelName(store.s.level))").font(.system(size: 13, weight: .medium)).foregroundStyle(th.muted)
                    Text("%\(Int((pct * 100).rounded()))").font(.title(30))
                    ProgressView(value: pct).tint(th.accent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .glassCard(26)
            }
            .buttonStyle(.hit)
            Button { nav.writeChars = nil; nav.tab = .write } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Yazılış").font(.system(size: 13, weight: .medium)).foregroundStyle(th.muted)
                    Text("\(queue.count) bekliyor").font(.title(30)).lineLimit(1).minimumScaleFactor(0.7)
                    Text(queue.prefix(5).map(\.c).joined(separator: " ")).font(.kanji(17)).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .glassCard(26)
            }
            .buttonStyle(.hit)
        }
        .foregroundStyle(th.ink)
    }

    @ViewBuilder private var kanjiCard: some View {
        let th = store.theme
        let pick = store.todaysSession?.kanji.first ?? Planner.nextNew(store.known, store.s.level, 1).first
        if let k = Db.get(pick ?? "") ?? Db.ofLevel(store.s.level).first {
            let sentence = Db.sentencesFor(k.c).first
            VStack(alignment: .leading, spacing: 14) {
                Kicker(text: "Günün kanjisi · N\(k.lv)")
                Button { nav.detail = CharID(id: k.c) } label: {
                    HStack(spacing: 16) {
                        ZStack {
                            Circle().trim(from: 0.06, to: 0.92).stroke(th.accent.opacity(0.55), style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-60))
                            Text(k.c).font(.kanji(70))
                        }
                        .frame(width: 108, height: 108)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(k.meaning).font(.title(24)).multilineTextAlignment(.leading)
                            Text("\(k.st) çizgi").font(.system(size: 13)).foregroundStyle(th.muted)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.hit)
                .accessibilityLabel("\(k.c), \(k.meaning). Kanji detayı")
                Readings(k: k, maxKun: 2, maxOn: 2)
                if let sentence {
                    Divider()
                    Ruby(segs: sentence.s, size: 21, highlight: k.c)
                    Text(sentence.tr).font(.system(size: 14, design: .serif)).italic().foregroundStyle(th.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            .glassCard(32)
        }
    }
}

struct LevelsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @State private var lv: Int? = nil
    @State private var quizLevel: CharID? = nil
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        let th = store.theme
        let level = lv ?? store.s.level
        let list = Db.ofLevel(level)
        let learned = store.learnedIn(level)
        let pct = list.isEmpty ? 0 : Double(learned) / Double(list.count)
        Screen(title: "Seviyeler", jp: "漢字表", maxWidth: 1000) {
            Picker("Seviye", selection: Binding(get: { level }, set: { lv = $0 })) {
                ForEach(levels, id: \.lv) { l in Text("N\(l.lv)").tag(l.lv) }
            }
            .pickerStyle(.segmented)
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(levelName(level)).font(.system(size: 16, weight: .semibold))
                    Text("· \(learned) / \(list.count) öğrenildi").font(.system(size: 14)).foregroundStyle(th.muted)
                    Spacer()
                    Text("%\(Int((pct * 100).rounded()))").font(.system(size: 14, weight: .semibold, design: .monospaced))
                }
                ProgressView(value: pct).tint(th.accent)
                HStack(spacing: 10) {
                    Button("N\(level) testi") { quizLevel = CharID(id: "\(level)") }
                        .buttonStyle(TintButtonStyle(color: th.accent))
                    if level != store.s.level {
                        Button("Bu seviyeyi çalış") { store.s.level = level }
                            .buttonStyle(GlassButtonStyle(ink: th.ink))
                    }
                    Spacer()
                    legend("Öğrenildi", th.ok, true)
                    legend("Tekrarda", th.warn, true)
                    legend("Yeni", th.muted, false)
                }
                gridControls(th, hidden: store.s.hideLearned ? learned : 0)
                let tile = CGFloat(min(160, max(44, store.s.gridTile * Double(pinch))))
                let shown = store.s.hideLearned ? list.filter { store.status($0.c) != .learned } : list
                if shown.isEmpty {
                    Text("Bu seviyedeki bütün kanjileri öğrendin.").font(.system(size: 15)).foregroundStyle(th.muted).padding(.vertical, 20)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: tile), spacing: 8)], spacing: 8) {
                    ForEach(shown, id: \.c) { k in
                        Button { nav.detail = CharID(id: k.c) } label: {
                            VStack(spacing: 1) {
                                Text(k.c).font(.kanji(tile * 0.44))
                                if tile >= 58 {
                                    Text(k.shortMeaning).font(.system(size: min(14, tile * 0.155))).foregroundStyle(th.muted).lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity).frame(height: tile * 1.06)
                            .background(th.paper.opacity(0.85), in: RoundedRectangle(cornerRadius: tile * 0.2, style: .continuous))
                            .overlay(alignment: .topTrailing) { dot(store.status(k.c), th).padding(7) }
                        }
                        .buttonStyle(.hit)
                        .accessibilityLabel("\(k.c), \(k.meaning)")
                    }
                }
            }
            .padding(20)
            .glassCard(30)
            .simultaneousGesture(
                MagnifyGesture()
                    .updating($pinch) { v, state, _ in state = v.magnification }
                    .onEnded { v in store.s.gridTile = Double(min(160, max(44, CGFloat(store.s.gridTile) * v.magnification))) }
            )
        }
        .onAppear { if Demo.has("-quiz") { quizLevel = CharID(id: "5") } }
        .sheet(item: $quizLevel) { item in
            QuizSheet(level: Int(item.id) ?? 5).environmentObject(store).environmentObject(nav)
        }
    }

    private func gridControls(_ th: Theme, hidden: Int) -> some View {
        HStack(spacing: 10) {
            Button {
                store.s.hideLearned.toggle()
            } label: {
                Label(store.s.hideLearned ? "Öğrenilenler gizli (\(hidden))" : "Öğrenilenleri gizle",
                      systemImage: store.s.hideLearned ? "eye.slash" : "eye")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(store.s.hideLearned ? Color.white : th.ink)
                    .padding(.horizontal, 14).frame(height: 40)
                    .background(store.s.hideLearned ? th.accent : th.ink.opacity(0.07), in: Capsule())
            }
            .buttonStyle(.hit)
            .accessibilityAddTraits(store.s.hideLearned ? .isSelected : [])
            Spacer()
            Text("Kare").font(.system(size: 13)).foregroundStyle(th.muted)
            Button { store.s.gridTile = max(44, store.s.gridTile - 12) } label: {
                Image(systemName: "minus.magnifyingglass").font(.system(size: 17)).frame(width: 44, height: 40)
                    .background(th.ink.opacity(0.07), in: Capsule())
            }
            .buttonStyle(.hit)
            .disabled(store.s.gridTile <= 44)
            .accessibilityLabel("Kareleri küçült")
            Button { store.s.gridTile = min(160, store.s.gridTile + 12) } label: {
                Image(systemName: "plus.magnifyingglass").font(.system(size: 17)).frame(width: 44, height: 40)
                    .background(th.ink.opacity(0.07), in: Capsule())
            }
            .buttonStyle(.hit)
            .disabled(store.s.gridTile >= 160)
            .accessibilityLabel("Kareleri büyüt")
        }
        .foregroundStyle(th.ink)
    }

    private func legend(_ label: String, _ color: Color, _ filled: Bool) -> some View {
        HStack(spacing: 5) {
            Circle().strokeBorder(color, lineWidth: 1.5).background(Circle().fill(filled ? color : .clear)).frame(width: 8, height: 8)
            Text(label).font(.system(size: 12)).foregroundStyle(store.theme.muted)
        }
    }

    @ViewBuilder private func dot(_ s: KanjiStatus, _ th: Theme) -> some View {
        switch s {
        case .learned: Circle().fill(th.ok).frame(width: 7, height: 7)
        case .review: Circle().fill(th.warn).frame(width: 7, height: 7)
        case .fresh: Circle().strokeBorder(th.muted.opacity(0.6), lineWidth: 1.2).frame(width: 7, height: 7)
        }
    }
}

struct QuizSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let level: Int
    var body: some View {
        let th = store.theme
        NavigationStack {
            ScrollView {
                QuizRunner(level: level, count: 10, doneLabel: "Bitir") { _ in dismiss() }
                    .padding(20)
                    .frame(maxWidth: 820)
                    .frame(maxWidth: .infinity)
            }
            .background(th.p.bg)
            .navigationTitle("N\(level) testi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Kapat") { dismiss() } } }
        }
        .foregroundStyle(th.ink)
    }
}
