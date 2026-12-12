import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kanjido/data.dart';
import 'package:kanjido/fsrs.dart';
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

  test('test soruları geçerli', () {
    var n = 0;
    for (var seed = 0; seed < 60; seed++) {
      for (final q in QuizBuilder(seed).build(5, count: 10, focus: seed.isEven ? ['日', '本'] : const [])) {
        n++;
        expect(q.options.toSet().length, q.options.length, reason: 'tekrarlı şık');
        expect(q.options.where((o) => o == q.answer).length, 1, reason: 'doğru cevap tek olmalı');
        expect(q.options.length, 4);
        final seg = q.sentence.s[q.target];
        if (q.type == QType.reading) {
          expect(q.answer, seg.r);
        } else {
          expect(q.answer, seg.t);
        }
      }
    }
    expect(n, greaterThan(300));
  });
}
