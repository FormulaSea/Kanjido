import 'package:flutter_test/flutter_test.dart';
import 'package:kanjido/data.dart';
import 'package:kanjido/fsrs.dart';
import 'package:kanjido/lookup.dart';
import 'package:kanjido/mastery.dart';
import 'package:kanjido/planner.dart';
import 'package:kanjido/state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kanjido/svg_path.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async => Db.load());

  test('veri yüklenir', () {
    expect(Db.ofLevel(5).length, 79);
    expect(Db.get('日'), isNotNull);
    expect(Db.strokes('日'), isNotNull);
    expect(Db.sentences, isNotEmpty);
  });

  test('FSRS: Bildim ileri, Bilemedim kısa aralık', () {
    final now = DateTime(2026, 1, 1, 9);
    final good = Fsrs.next(SrsCard.fresh(now), Mark.good, now);
    expect(good.state, CardState.review);
    expect(good.due.isAfter(now.add(const Duration(hours: 12))), isTrue);
    final again = Fsrs.next(SrsCard.fresh(now), Mark.again, now);
    expect(again.due.difference(now).inMinutes, 1);
    final lapse = Fsrs.next(good, Mark.again, good.due);
    expect(lapse.state, CardState.relearning);
    expect(lapse.lapses, 1);
  });

  test('ustalık: tek ders yetmez, üç ayrı gün gerekir', () {
    var now = DateTime(2026, 1, 1, 9);
    var card = SrsCard.fresh(now);
    void good() {
      card = Fsrs.next(card, Mark.good, now);
      Mastery.success(card, dayKey(now));
    }

    good();
    good(); // aynı gün ikinci kez: gün sayısı artmaz
    expect(Mastery.okDays(card), 1);
    expect(Mastery.of(card, null), KanjiStatus.learning);
    now = card.due;
    good();
    expect(Mastery.of(card, null), KanjiStatus.firm);
    now = card.due;
    good();
    expect(Mastery.of(card, null), KanjiStatus.known);
    expect(now.difference(DateTime(2026, 1, 1)).inDays, inInclusiveRange(4, 30));
    for (var i = 0; i < 4; i++) {
      now = card.due;
      good();
    }
    expect(Mastery.of(card, null), KanjiStatus.known, reason: 'yazmadan usta olunmaz');
    expect(Mastery.of(card, Fsrs.next(SrsCard.fresh(now), Mark.good, now)), KanjiStatus.master);
    Mastery.miss(card);
    expect(Mastery.of(Fsrs.next(card, Mark.again, now), null).isKnown, isFalse);
  });

  test('ustalık: eski sürümde tek dersle öğrenilmiş sayılan kart geri iner', () {
    final old = SrsCard.fromJson({'due': '2026-01-05T09:00:00', 's': 3.7, 'd': 5.1, 'r': 1, 'l': 0, 'st': CardState.review.index});
    expect(Mastery.of(old, null), KanjiStatus.learning);
  });

  test('biliyorum işareti: konur, kaydedilir, kaldırılır, unutulunca düşer', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await AppState.load();
    s.setKnown(['会', '日'], true);
    expect(s.status('会'), KanjiStatus.known);
    expect(s.dueChars(), isEmpty);
    expect(Planner.nextNew(s.known, 5, 79), isNot(contains('日')));
    expect(s.writingQueue().map((e) => e.$1), isNot(contains('日')));
    final again = await AppState.load();
    expect(again.status('会'), KanjiStatus.known);
    s.setKnown(['会'], false);
    expect(s.status('会'), KanjiStatus.fresh);
    s.review('日', Mark.again);
    expect(s.status('日'), KanjiStatus.learning);
    // Destede olan kart: işaret kalkınca ilerlemesi durur.
    s.introduce(['人']);
    s.review('人', Mark.good);
    s.setKnown(['人'], true);
    expect(s.status('人'), KanjiStatus.known);
    s.setKnown(['人'], false);
    expect(s.status('人'), KanjiStatus.learning);
  });

  test('derste zaten biliyorum: yerine yeni kanji gelir', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await AppState.load();
    final ses = s.todaySession();
    final c = ses.kanji.first, n = ses.kanji.length;
    s.skipInSession(c);
    expect(s.session!.kanji, isNot(contains(c)));
    expect(s.session!.kanji.toSet().length, n);
    expect(s.status(c), KanjiStatus.known);
  });

  test('N4 içeriği tam ve seviyeyi aşmaz', () {
    for (final k in Db.kanji.where((k) => k.lv >= 4)) {
      expect(k.tr, isNotEmpty, reason: k.c);
      expect(Db.wordsFor(k.c), isNotEmpty, reason: k.c);
      expect(Db.sentencesFor(k.c).length, greaterThanOrEqualTo(2), reason: k.c);
      expect(Db.sentencesFor(k.c).every((s) => s.lv >= k.lv), isTrue, reason: k.c);
    }
  });

  test('ana okunuş: sayılar ve yaygın kanjiler', () {
    String r(String c) => Lookup.readingOf(Db.get(c)!).$1;
    expect([for (final c in '一三五百万気毎'.split('')) r(c)], ['いち', 'さん', 'ご', 'ひゃく', 'まん', 'き', 'まい']);
  });

  test('dizin: Türkçe, kana, kanji ve romaji ile bulur', () {
    expect(Lookup.romaji('がっこう'), 'gakkou');
    expect(Lookup.romaji('しゅっぱつ'), 'shuppatsu');
    String first(String q) => Lookup.search(q).words.first.w;
    for (final q in ['tokyo', 'Tōkyō', 'toukyou', 'とうきょう', 'トウキョウ', '東京', 'TOKYO']) {
      expect(first(q), '東京', reason: q);
    }
    expect(first('İSTASYON'), '駅');
    expect(first('gorus'), '意見');
    expect(Lookup.search('su').kanji.first.c, '水');
    expect(Lookup.search('会社').kanji.map((k) => k.c), containsAll(['会', '社']));
    expect(Lookup.search('kais').words.map((w) => w.w), contains('会社'));
    expect(Lookup.search('qqq').words, isEmpty);
    expect(Lookup.all.length, Db.words.length);
    for (final k in Db.kanji) {
      final (kana, latin) = Lookup.readingOf(k);
      if (kana != k.c) expect(latin, matches(RegExp(r'^[a-z]+$')), reason: '${k.c} $kana');
    }
    expect(Lookup.exampleFor(Db.words.firstWhere((w) => w.w == '会う'))!.s.any((g) => g.t == '会' && g.r == 'あ'), isTrue);
  });

  test('çizgi kontrolü: doğru çizgi kabul, ters çizgi ret', () {
    var ok = 0, total = 0, reversed = 0;
    for (final k in Db.ofLevel(5)) {
      final st = Db.strokes(k.c);
      if (st == null) continue;
      for (final d in st.paths) {
        final p = parseSvgPath(d);
        final pts = samplePathPoints(p);
        total++;
        if (judgeStroke(pts, p) == StrokeIssue.none) ok++;
        if (judgeStroke(pts.reversed.toList(), p) != StrokeIssue.none) reversed++;
      }
    }
    expect(ok, total);
    expect(reversed / total, greaterThan(0.6));
  });

  test('çizgi kontrolü: başka yerde çizilen çizgi ret', () {
    final p = parseSvgPath(Db.strokes('一')!.paths.first);
    final pts = samplePathPoints(p).map((o) => o + const Offset(0, 40)).toList();
    expect(judgeStroke(pts, p), isNot(StrokeIssue.none));
  });

  void checkQuestion(Question q) {
    expect(q.options.toSet().length, q.options.length, reason: 'tekrarlı şık');
    expect(q.options.where((o) => o == q.answer).length, 1, reason: 'doğru cevap tek olmalı');
    expect(q.options.length, 4);
    final s = q.sentence;
    if (q.type == QType.meaning) {
      expect(s, isNull);
      expect(q.answer, Db.get(q.kanji)!.shortMeaning);
    } else {
      final seg = s!.s[q.target];
      expect(q.answer, q.type == QType.reading ? seg.r : seg.t);
    }
  }

  test('test soruları geçerli (tüm seviye)', () {
    var n = 0;
    for (var seed = 0; seed < 40; seed++) {
      for (final q in [...QuizBuilder(seed).build(5, count: 10), ...QuizBuilder(seed).build(4, count: 10)]) {
        n++;
        checkQuestion(q);
      }
    }
    expect(n, greaterThan(300));
  });

  test('başlangıç testi: yalnızca bilinen kanjiler sorulur', () {
    final first = Planner.nextNew({}, 5, 5);
    var n = 0;
    for (var seed = 0; seed < 40; seed++) {
      final qs = QuizBuilder(seed).build(5, count: 9, focus: first, known: first.toSet());
      expect(qs.length, greaterThanOrEqualTo(5));
      expect(qs.first.type, QType.meaning);
      for (final q in qs) {
        n++;
        checkQuestion(q);
        for (final ch in q.kanji.split('')) {
          expect(first, contains(ch), reason: 'bilinmeyen kanji soruldu: ${q.kanji}');
        }
        if (q.type == QType.kanji) {
          // Çeldiriciler öncelikle bilinen kanjilerden.
          expect(q.options.where(first.contains).length, greaterThanOrEqualTo(3));
        }
      }
    }
    expect(n, greaterThan(150));
  });

  test('öğretim sırası: parçalar önce, sıklık öncelikli', () {
    final order = Planner.nextNew({}, 5, 79);
    expect(order.toSet().length, 79);
    expect(order.every((c) => Db.get(c)!.lv == 5), isTrue);
    for (final c in order) {
      for (final part in Db.elements(c)) {
        final p = Db.get(part);
        if (p == null || p.lv != 5 || part == c) continue;
        expect(order.indexOf(part), lessThan(order.indexOf(c)), reason: '$part, $c kanjisinden önce gelmeli');
      }
    }
    // Seviye bitince bir sonrakine geçer.
    final next = Planner.nextNew(order.toSet(), 5, 3);
    expect(next.every((c) => Db.get(c)!.lv == 4), isTrue);
  });

  test('günlük yeni kanji birikmiş tekrara göre azalır', () {
    expect(Planner.newCountToday(dailyNew: 5, due: 3, recent: const []).$1, 5);
    expect(Planner.newCountToday(dailyNew: 5, due: 25, recent: const []).$1, 3);
    expect(Planner.newCountToday(dailyNew: 5, due: 45, recent: const []).$1, 0);
    final bad = List.filled(20, Mark.again.index);
    expect(Planner.newCountToday(dailyNew: 6, due: 0, recent: bad).$1, 3);
  });
}
