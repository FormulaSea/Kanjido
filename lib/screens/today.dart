import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kanji_strokes.dart';
import '../widgets/mountain_map.dart';
import '../widgets/readings.dart';
import '../widgets/ruby.dart';
import '../planner.dart';
import 'kanji_detail.dart';
import 'practice.dart';
import 'sentences.dart';
import 'session.dart';
import 'shell.dart';

const _days = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
const _months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final now = DateTime.now();
    final levelKanji = Db.ofLevel(app.level);
    final learned = app.learnedIn(app.level);
    final pct = levelKanji.isEmpty ? 0.0 : learned / levelKanji.length;
    final next = levels.where((l) => l.lv == app.level - 1).firstOrNull;

    // Günün kanjisi: bugünkü dersin ilki, ders yoksa öğretim sırasındaki bir sonraki kanji.
    final ses = app.session?.date == dayKey(now) ? app.session : null;
    final pick = (ses != null && ses.kanji.isNotEmpty) ? ses.kanji.first : Planner.nextNew(app.known, app.level, 1).firstOrNull;
    final k = Db.get(pick ?? '') ?? levelKanji.first;
    final sentence = Db.sentencesFor(k.c).firstOrNull;

    final step = ses?.step;
    final ctaTitle = step == SessionStep.done
        ? 'Bugünlük tamam'
        : step == null
            ? 'Bugünkü çalışmaya başla'
            : 'Bugünkü çalışmaya devam et';
    final due = app.dueChars().length;
    final (newToday, _) = Planner.newCountToday(dailyNew: app.dailyNew, due: due, recent: app.recent);

    final greeting = Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${_days[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]}', style: S.label(t.p.muted)),
              const SizedBox(height: 6),
              Semantics(header: true, child: Text(app.days.isEmpty ? 'Hoş geldin, ${app.name}' : 'Tekrar hoş geldin, ${app.name}', style: S.page(t.p.ink).copyWith(fontSize: 24))),
            ]),
          ),
          const SizedBox(width: 12),
          Hanko(app.streak),
        ]);
    final cta = Material(
          color: t.p.ink,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.of(context).push(route(const SessionScreen())),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
                  child: Icon(step == SessionStep.done ? Icons.check : Icons.play_arrow_rounded, color: const Color(0xFFFCF9F2), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ctaTitle, style: TextStyle(fontFamily: F.sans, fontWeight: FontWeight.w600, fontSize: 15, color: t.p.onPrimary)),
                    Text(
                      step == null ? '$newToday yeni · $due tekrar' : 'Adım ${(step.index + 1).clamp(1, 4)} / 4',
                      style: S.label(t.p.line2),
                    ),
                  ]),
                ),
                Icon(Icons.chevron_right, color: t.p.onPrimary),
              ]),
            ),
          ),
        );
    final map = Container(
          decoration: BoxDecoration(color: t.p.paper, border: Border.all(color: t.p.line), borderRadius: BorderRadius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            MountainMap(level: app.level, progress: pct),
            Container(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: t.p.line))),
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('N${app.level} durağındasın · %${(pct * 100).round()}', style: S.strong(t.p.ink)),
                    Text(next != null ? 'Sıradaki durak: N${next.lv} · ${next.name}' : 'Zirvedesin', style: S.meta(t.p.muted)),
                  ]),
                ),
                TextButton(
                  onPressed: () => Shell.tab.value = 1,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Seviyeler', style: S.body(t.p.ink).copyWith(fontWeight: FontWeight.w500)),
                    Icon(Icons.chevron_right, size: 18, color: t.p.ink),
                  ]),
                ),
              ]),
            ),
          ]),
        );
    final kanjiCard = Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(color: t.p.paper, border: Border.all(color: t.p.line), borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('GÜNÜN KANJİSİ · N${k.lv}', style: S.kicker(t.accent)),
            const SizedBox(height: 12),
            Row(children: [
              InkWell(
                onTap: () => Navigator.of(context).push(route(KanjiDetailScreen(char: k.c))),
                child: KanjiStrokes(char: k.c, size: 100, numbers: true, enso: true, strokeWidth: 6),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  InkWell(
                    onTap: () => Navigator.of(context).push(route(KanjiDetailScreen(char: k.c))),
                    child: CustomPaint(
                      painter: BrushStroke(t.accentSoft),
                      child: Padding(padding: const EdgeInsets.only(bottom: 2, right: 8), child: Text(k.meaning, style: S.big(t.p.ink).copyWith(fontSize: 24))),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const SizedBox(height: 4),
                  Readings(kanji: k, maxKun: 2, maxOn: 1),
                  const SizedBox(height: 2),
                  Text('${k.st} çizgi', style: S.meta(t.p.muted)),
                ]),
              ),
            ]),
            if (sentence != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.only(top: 10),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: t.p.line))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Ruby(segments: sentence.s, size: 18, highlight: k.c, furigana: app.furigana),
                  Text(sentence.tr, style: S.serifItalic(t.p.muted).copyWith(fontSize: 14)),
                ]),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(spacing: 16, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Btn('Yazılışı çalış', onTap: () => Navigator.of(context).push(route(PracticeScreen(chars: [k.c], standalone: true)))),
              Btn('Diğer örnek cümleler', kind: BtnKind.link, onTap: () => Navigator.of(context).push(route(SentencesScreen(char: k.c)))),
            ]),
          ]),
        );

    if (isWide(context)) {
      return KPage(
        header: const AppHeader(),
        maxWidth: 1080,
        children: [
          greeting,
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [cta, const SizedBox(height: 12), map])),
            const SizedBox(width: 16),
            Expanded(child: kanjiCard),
          ]),
        ],
      );
    }
    return KPage(
      header: const AppHeader(),
      children: [greeting, const SizedBox(height: 14), cta, const SizedBox(height: 12), map, const SizedBox(height: 12), kanjiCard],
    );
  }
}
