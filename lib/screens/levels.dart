import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'kanji_detail.dart';
import 'quiz.dart';

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key});
  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  int? _lv;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final lv = _lv ?? app.level;
    final list = Db.ofLevel(lv);
    final learned = app.learnedIn(lv);
    final pct = list.isEmpty ? 0.0 : learned / list.length;
    final name = levels.firstWhere((l) => l.lv == lv).name;
    final shown = _all ? list : list.take(30).toList();

    return KPage(
      header: const AppHeader(),
      children: [
        const PageTitle(title: 'Seviyeler', vertical: '漢字表'),
        const SizedBox(height: 16),
        Segmented<int>(
          mono: true,
          value: lv,
          onChanged: (v) => setState(() {
            _lv = v;
            _all = false;
          }),
          options: [for (final l in levels) (l.lv, 'N${l.lv}')],
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: name, style: S.strong(t.p.ink)),
              TextSpan(text: ' · $learned / ${list.length} öğrenildi', style: S.meta(t.p.muted)),
            ])),
          ),
          Text('%${(pct * 100).round()}', style: S.mono(t.p.ink)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          child: LinearProgressIndicator(value: pct, minHeight: 2, backgroundColor: t.p.line, color: t.p.ink),
        ),
        Wrap(spacing: 16, children: [
          Btn('N$lv testine başla', kind: BtnKind.link, onTap: () => Navigator.of(context).push(route(QuizScreen(level: lv)))),
          if (lv != app.level) Btn('Bu seviyeyi çalış', kind: BtnKind.link, onTap: () => app.update((s) => s.level = lv)),
        ]),
        Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.only(top: 12),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: t.p.ink))),
          child: Row(children: [
            Dot(t.p.ok),
            const SizedBox(width: 6),
            Text('Öğrenildi', style: S.label(t.p.muted)),
            const SizedBox(width: 14),
            Dot(t.p.warn),
            const SizedBox(width: 6),
            Text('Tekrarda', style: S.label(t.p.muted)),
            const SizedBox(width: 14),
            Dot(t.p.sl, hollow: true),
            const SizedBox(width: 6),
            Text('Yeni', style: S.label(t.p.muted)),
          ]),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: isWide(context) ? 9 : 5,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 0.9,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final k in shown)
              Semantics(
                button: true,
                label: '${k.c}, ${k.meaning}',
                child: Material(
                  color: t.p.paper,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: t.p.line)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => Navigator.of(context).push(route(KanjiDetailScreen(char: k.c))),
                    child: ExcludeSemantics(
                      child: Stack(children: [
                        Positioned(
                          top: 6,
                          right: 6,
                          child: switch (app.status(k.c)) {
                            KanjiStatus.learned => Dot(t.p.ok),
                            KanjiStatus.review => Dot(t.p.warn),
                            KanjiStatus.fresh => Dot(t.p.sl, hollow: true),
                          },
                        ),
                        Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(k.c, style: S.kanji(t.p.ink, 28).copyWith(height: 1.2)),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: Text(k.shortMeaning, maxLines: 1, overflow: TextOverflow.ellipsis, style: S.nav(t.p.muted, false)),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (!_all && list.length > 30) Center(child: Btn('${list.length} kanjinin tümünü göster', kind: BtnKind.link, onTap: () => setState(() => _all = true))),
      ],
    );
  }
}
