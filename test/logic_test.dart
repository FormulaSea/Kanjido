import 'package:flutter_test/flutter_test.dart';
import 'package:kanjido/data.dart';
import 'package:kanjido/fsrs.dart';
import 'package:kanjido/planner.dart';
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
      for (final q in QuizBuilder(seed).build(5, count: 10)) {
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
