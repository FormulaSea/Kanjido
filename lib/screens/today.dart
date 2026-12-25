import 'dart:math';

import 'package:flutter/material.dart';

import '../data.dart';
import '../planner.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/readings.dart';
import '../widgets/ruby.dart';
import 'kanji_detail.dart';
import 'session.dart';
import 'shell.dart';

const _days = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
const _months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = DateTime.now();
    final greeting = app.days.isEmpty ? 'Hoş geldin, ${app.name}' : 'Tekrar hoş geldin, ${app.name}';
    return LayoutBuilder(builder: (context, c) {
      final two = c.maxWidth >= 860;
      return Screen(
        title: greeting,
        subtitle: '${_days[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]}',
        maxWidth: 980,
        onProfile: () => Nav.profile(context),
        children: two
            ? [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: const Column(children: [LessonCard(), SizedBox(height: 16), _Stats()]),
                    ),
                  ),
                  const SizedBox(width: 18),
                  const SizedBox(width: 360, child: _KanjiCard()),
                ]),
              ]
            : const [LessonCard(), _Stats(), _KanjiCard()],
      );
    });
  }
}

class LessonCard extends StatelessWidget {
  const LessonCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final today = dayKey(DateTime.now());
    final ses = app.session?.date == today ? app.session : null;
    final due = app.dueChars().length;
    final (newCount, _) = Planner.newCountToday(dailyNew: app.dailyNew, due: due, recent: app.recent);
    final done = ses?.step == SessionStep.done;
    final headline = done ? 'Bugünlük tamam' : (ses != null ? 'Adım ${min(ses.step.index + 1, 4)} / 4 · devam et' : '$newCount yeni kanji · $due tekrar');
    return Glass(
      radius: 32,
      padding: const EdgeInsets.all(26),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Kicker('Bugünkü ders', jp: '今日の稽古'),
        const SizedBox(height: 14),
        Text(headline, style: S.title(t.ink, 27)),
        const SizedBox(height: 14),
        Row(children: [
          for (final (i, (jp, label)) in const [('学', 'Öğren'), ('書', 'Yaz'), ('復', 'Tekrar'), ('試', 'Test')].indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: Container(
              height: 34,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(color: t.sel, borderRadius: BorderRadius.circular(999)),
              child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(jp, style: S.mincho(t.accent, size: 13)),
                const SizedBox(width: 5),
                Text(label, style: S.text(t.ink, 13, weight: FontWeight.w500)),
              ])),
            )),
          ],
        ]),
        const SizedBox(height: 20),
        TintButton(
          done ? 'Özeti gör' : (ses == null ? 'Başla' : 'Devam et'),
          icon: done ? Icons.check : Icons.play_arrow_rounded,
          big: true,
          expand: true,
          onTap: () => Navigator.of(context).push(route(const SessionScreen(), fullscreen: true)),
        ),
      ]),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final list = Db.ofLevel(app.level);
    final pct = list.isEmpty ? 0.0 : app.knownIn(app.level) / list.length;
    final queue = app.writingQueue(max: 6);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: Glass(
          radius: 26,
          child: Tap(
            onTap: () => Nav.go(AppTab.levels),
            label: 'Seviyeler, yüzde ${(pct * 100).round()}',
            radius: 26,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('N${app.level} · ${levels.firstWhere((l) => l.lv == app.level).name}', style: S.text(t.muted, 13, weight: FontWeight.w500)),
                const SizedBox(height: 6),
                Text('%${(pct * 100).round()}', style: S.title(t.ink, 30)),
                const SizedBox(height: 6),
                Text('${app.learningIn(app.level)} öğreniliyor', maxLines: 1, overflow: TextOverflow.ellipsis, style: S.text(t.muted, 13)),
                const SizedBox(height: 8),
                MasteryBar(known: app.knownIn(app.level), learning: app.learningIn(app.level), total: list.length),
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Glass(
          radius: 26,
          child: Tap(
            onTap: () => Nav.go(AppTab.write),
            label: 'Yazılış, ${queue.length} bekliyor',
            radius: 26,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Yazılış', style: S.text(t.muted, 13, weight: FontWeight.w500)),
                const SizedBox(height: 6),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('${queue.length} bekliyor', maxLines: 1, softWrap: false, style: S.title(t.ink, 30))),
                const SizedBox(height: 6),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(queue.take(5).map((e) => e.$1).join(' '), maxLines: 1, softWrap: false, style: S.kanji(t.ink, 20))),
              ]),
            ),
          ),
        ),
      ),
    ]),
    );
  }
}

class _KanjiCard extends StatelessWidget {
  const _KanjiCard();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final today = dayKey(DateTime.now());
    final ses = app.session?.date == today ? app.session : null;
    final pick = (ses != null && ses.kanji.isNotEmpty) ? ses.kanji.first : Planner.nextNew(app.known, app.level, 1).firstOrNull;
    final k = Db.get(pick ?? '') ?? Db.ofLevel(app.level).firstOrNull;
    if (k == null) return const SizedBox();
    final sentence = Db.sentencesFor(k.c).firstOrNull;
    return Glass(
      radius: 32,
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Kicker('Günün kanjisi · N${k.lv}'),
        const SizedBox(height: 14),
        Tap(
          onTap: () => Navigator.of(context).push(route(KanjiDetailScreen(char: k.c))),
          label: '${k.c}, ${k.meaning}. Kanji detayı',
          child: Row(children: [
            SizedBox(
              width: 108,
              height: 108,
              child: Stack(alignment: Alignment.center, children: [
                Positioned.fill(child: CustomPaint(painter: _Enso(t.accent))),
                // Klee'nin harf kutusu aşağı kayık: halkanın tam ortasına al.
                Transform.translate(offset: const Offset(0, -5), child: Text(k.c, style: S.kanji(t.ink, 66).copyWith(height: 1.1))),
              ]),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(k.meaning, style: S.title(t.ink, 24)),
                const SizedBox(height: 3),
                Text('${k.st} çizgi', style: S.text(t.muted, 13)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Readings(kanji: k, maxKun: 2, maxOn: 2),
        if (sentence != null) ...[
          const SizedBox(height: 14),
          Divider(color: t.ink.withValues(alpha: 0.12), height: 1),
          const SizedBox(height: 14),
          Ruby(segments: sentence.s, size: 21, highlight: k.c, furigana: app.furigana),
          const SizedBox(height: 4),
          Text(sentence.tr, style: S.serifItalic(t.muted).copyWith(fontSize: 14)),
        ],
      ]),
    );
  }
}

class _Enso extends CustomPainter {
  _Enso(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(2.5, 2.5, s.width - 5, s.height - 5);
    canvas.drawArc(r, -pi / 3 + 0.06 * 2 * pi, 0.86 * 2 * pi, false, Paint()
      ..color = c.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_Enso o) => o.c != c;
}
