import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'kanji_detail.dart';
import 'quiz.dart';
import 'shell.dart';

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key});
  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  int? _lv;
  // İki parmakla büyütme: ham dokunuşlar izlenir, kaydırmayla çakışmaz.
  final _pointers = <int, Offset>{};
  double? _startDist;
  double _startTile = 68;
  double _pinch = 1;

  double _dist() {
    final p = _pointers.values.toList();
    return (p[0] - p[1]).distance;
  }

  void _down(PointerDownEvent e) {
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2) {
      _startDist = _dist();
      _startTile = AppScope.read(context).gridTile;
    }
  }

  void _move(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2 && _startDist != null && _startDist! > 0) {
      setState(() => _pinch = _dist() / _startDist!);
    }
  }

  void _up(PointerEvent e) {
    _pointers.remove(e.pointer);
    if (_startDist != null && _pointers.length < 2) {
      final v = (_startTile * _pinch).clamp(44.0, 160.0).toDouble();
      _startDist = null;
      _pinch = 1;
      AppScope.read(context).update((s) => s.gridTile = v);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final level = _lv ?? app.level;
    final list = Db.ofLevel(level);
    final learned = app.learnedIn(level);
    final pct = list.isEmpty ? 0.0 : learned / list.length;
    final tile = (_startDist != null ? _startTile * _pinch : app.gridTile).clamp(44.0, 160.0).toDouble();
    final shown = app.hideLearned ? list.where((k) => app.status(k.c) != KanjiStatus.learned).toList() : list;

    Widget legend(String label, Color color, bool filled) => Row(mainAxisSize: MainAxisSize.min, children: [
          Dot(color, hollow: !filled),
          const SizedBox(width: 5),
          Text(label, style: S.text(t.muted, 12)),
        ]);

    Widget zoom(IconData icon, String label, VoidCallback? onTap) => Opacity(
          opacity: onTap == null ? 0.4 : 1,
          child: Tap(
            onTap: onTap,
            label: label,
            radius: 999,
            child: Container(width: 44, height: 40, decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(999)), child: Icon(icon, size: 20, color: t.ink)),
          ),
        );

    return Screen(
      title: 'Seviyeler',
      jp: '漢字表',
      maxWidth: 1000,
      onProfile: () => Nav.profile(context),
      children: [
        Segments<int>(value: level, glass: true, onChanged: (v) => setState(() => _lv = v), options: [for (final l in levels) (l.lv, 'N${l.lv}')]),
        Listener(
          onPointerDown: _down,
          onPointerMove: _move,
          onPointerUp: _up,
          onPointerCancel: _up,
          child: Glass(
            radius: 30,
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text(levels.firstWhere((l) => l.lv == level).name, style: S.text(t.ink, 16, weight: FontWeight.w600)),
                const SizedBox(width: 6),
                Expanded(child: Text('· $learned / ${list.length} öğrenildi', style: S.text(t.muted, 14))),
                Text('%${(pct * 100).round()}', style: S.mono(t.ink, size: 14, bold: true)),
              ]),
              const SizedBox(height: 10),
              ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: pct, minHeight: 5, backgroundColor: t.soft, color: t.accent)),
              const SizedBox(height: 14),
              Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                TintButton('N$level testi', onTap: () => Navigator.of(context).push(route(QuizScreen(level: level), fullscreen: true))),
                if (level != app.level) GlassButton('Bu seviyeyi çalış', onTap: () => app.update((s) => s.level = level)),
                legend('Öğrenildi', t.p.ok, true),
                legend('Tekrarda', t.p.warn, true),
                legend('Yeni', t.muted, false),
              ]),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Flexible(
                  child: Pill(
                  app.hideLearned ? 'Öğrenilenler gizli ($learned)' : 'Öğrenilenleri gizle',
                  icon: app.hideLearned ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  selected: app.hideLearned,
                  onTap: () => app.update((s) => s.hideLearned = !s.hideLearned),
                  ),
                ),
                const SizedBox(width: 8),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Kare', style: S.text(t.muted, 13)),
                  const SizedBox(width: 8),
                  zoom(Icons.zoom_out, 'Kareleri küçült', app.gridTile <= 44 ? null : () => app.update((s) => s.gridTile = (s.gridTile - 12).clamp(44.0, 160.0).toDouble())),
                  const SizedBox(width: 8),
                  zoom(Icons.zoom_in, 'Kareleri büyüt', app.gridTile >= 160 ? null : () => app.update((s) => s.gridTile = (s.gridTile + 12).clamp(44.0, 160.0).toDouble())),
                ]),
              ]),
              const SizedBox(height: 14),
              if (shown.isEmpty)
                Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Text('Bu seviyedeki bütün kanjileri öğrendin.', style: S.text(t.muted, 15))),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: shown.length,
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: tile * 1.35, mainAxisSpacing: 8, crossAxisSpacing: 8, mainAxisExtent: tile * 1.06),
                itemBuilder: (context, i) {
                  final k = shown[i];
                  final st = app.status(k.c);
                  return Tap(
                    onTap: () => Navigator.of(context).push(route(KanjiDetailScreen(char: k.c))),
                    label: '${k.c}, ${k.meaning}',
                    radius: tile * 0.2,
                    child: Container(
                      decoration: BoxDecoration(color: t.paper.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(tile * 0.2)),
                      child: Stack(children: [
                        Positioned(
                          top: 7,
                          right: 7,
                          child: switch (st) {
                            KanjiStatus.learned => Dot(t.p.ok, size: 7),
                            KanjiStatus.review => Dot(t.p.warn, size: 7),
                            KanjiStatus.fresh => Dot(t.muted.withValues(alpha: 0.6), hollow: true, size: 7),
                          },
                        ),
                        Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(k.c, style: S.kanji(t.ink, tile * 0.44).copyWith(height: 1.15)),
                            if (tile >= 58)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(k.shortMeaning, maxLines: 1, overflow: TextOverflow.ellipsis, style: S.text(t.muted, (tile * 0.155).clamp(9.0, 14.0).toDouble())),
                              ),
                          ]),
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ]),
          ),
        ),
      ],
    );
  }
}
