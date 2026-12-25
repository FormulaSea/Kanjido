import 'package:flutter/material.dart';

import '../data.dart';
import '../lookup.dart';
import '../mastery.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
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
  bool _marking = false; // karelere dokunmak "biliyorum" işareti koyar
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

  Future<void> _markAll(AppState app, int level) async {
    final rest = [for (final k in Db.ofLevel(level)) if (!app.status(k.c).isKnown) k.c];
    if (rest.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('N$level tümü biliniyor mu?'),
        content: Text('${rest.length} kanji "biliyorum" olarak işaretlenecek ve derslerde çıkmayacak.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('İşaretle')),
        ],
      ),
    );
    if (ok == true) app.setKnown(rest, true);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final level = _lv ?? app.level;
    final list = Db.ofLevel(level);
    final learned = app.knownIn(level);
    final learning = app.learningIn(level);
    final pct = list.isEmpty ? 0.0 : learned / list.length;
    final tile = (_startDist != null ? _startTile * _pinch : app.gridTile).clamp(44.0, 160.0).toDouble();
    final shown = app.hideLearned && !_marking ? list.where((k) => !app.status(k.c).isKnown).toList() : list;

    Widget legend(KanjiStatus s) => Row(mainAxisSize: MainAxisSize.min, children: [
          MasteryMark(s),
          const SizedBox(width: 5),
          Text(s.label, style: S.text(t.muted, 12)),
        ]);

    Widget zoom(IconData icon, String label, VoidCallback? onTap) => Opacity(
          opacity: onTap == null ? 0.4 : 1,
          child: Tap(
            onTap: onTap,
            label: label,
            radius: 999,
            child: Container(height: 40, decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(999)), child: Icon(icon, size: 20, color: t.ink)),
          ),
        );

    Widget pair(Widget a, Widget? b) => Row(children: [
          Expanded(child: a),
          if (b != null) ...[const SizedBox(width: 10), Expanded(child: b)],
        ]);
    Widget labelled(String label, Widget child) => Row(children: [
          SizedBox(width: 62, child: Text(label, style: S.text(t.muted, 14))),
          Expanded(child: child),
        ]);

    // İki parmakla büyütme bütün sayfada; ızgara tembel çizilir (N1'de 1232 kanji).
    return Listener(
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: Screen(
      title: 'Seviyeler',
      jp: '漢字表',
      maxWidth: 1000,
      onProfile: () => Nav.profile(context),
      children: [
        Segments<int>(value: level, glass: true, onChanged: (v) => setState(() => _lv = v), options: [for (final l in levels) (l.lv, 'N${l.lv}')]),
        Glass(
            radius: 30,
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text(levels.firstWhere((l) => l.lv == level).name, style: S.text(t.ink, 16, weight: FontWeight.w600)),
                const SizedBox(width: 6),
                Expanded(child: Text('· $learned / ${list.length} biliniyor', style: S.text(t.muted, 14))),
                Text('%${(pct * 100).round()}', style: S.text(t.ink, 15, weight: FontWeight.w600)),
              ]),
              const SizedBox(height: 10),
              MasteryBar(known: learned, learning: learning, total: list.length),
              const SizedBox(height: 14),
              Wrap(spacing: 12, runSpacing: 6, children: [for (final s in KanjiStatus.values) legend(s)]),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    pair(
                      TintButton('N$level testi', expand: true, onTap: () => Navigator.of(context).push(route(QuizScreen(level: level), fullscreen: true))),
                      level == app.level ? null : GlassButton('Bu seviyeyi çalış', expand: true, onTap: () => app.update((s) => s.level = level)),
                    ),
                    const SizedBox(height: 10),
                    pair(
                      Pill(
                        _marking ? 'Seçimi bitir' : 'Bildiklerimi seç',
                        icon: _marking ? Icons.check : Icons.playlist_add_check,
                        selected: _marking,
                        expand: true,
                        onTap: () => setState(() => _marking = !_marking),
                      ),
                      _marking
                          ? Pill('Tümünü biliyorum', selected: false, expand: true, onTap: learned < list.length ? () => _markAll(app, level) : null)
                          : Pill(
                              app.hideLearned ? 'Bilinenleri göster' : 'Bilinenleri gizle',
                              icon: app.hideLearned ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              selected: app.hideLearned,
                              expand: true,
                              onTap: () => app.update((s) => s.hideLearned = !s.hideLearned),
                            ),
                    ),
                    if (_marking) ...[
                      const SizedBox(height: 8),
                      Text('Bildiğin kanjilere dokun. İşareti kaldırmak için yeniden dokun.', style: S.text(t.muted, 13)),
                    ],
                    const SizedBox(height: 12),
                    labelled('Okunuş', Segments<int>(value: app.gridReading, options: const [(0, 'Kapalı'), (1, 'かな'), (2, 'Romaji')], onChanged: (v) => app.update((s) => s.gridReading = v))),
                    const SizedBox(height: 10),
                    labelled(
                      'Kare',
                      pair(
                        zoom(Icons.remove, 'Kareleri küçült', app.gridTile <= 44 ? null : () => app.update((s) => s.gridTile = (s.gridTile - 12).clamp(44.0, 160.0).toDouble())),
                        zoom(Icons.add, 'Kareleri büyüt', app.gridTile >= 160 ? null : () => app.update((s) => s.gridTile = (s.gridTile + 12).clamp(44.0, 160.0).toDouble())),
                      ),
                    ),
                  ]),
                ),
              ),
              if (shown.isEmpty)
                Padding(padding: const EdgeInsets.only(top: 18, bottom: 4), child: Text('Bu seviyedeki bütün kanjileri biliyorsun.', style: S.text(t.muted, 15))),
            ]),
          ),
      ],
      // Seviye değişince ızgara yumuşakça belirir.
      tail: TweenAnimationBuilder<double>(
        key: ValueKey(level),
        tween: Tween(begin: 0, end: 1),
        duration: Motion.of(context),
        curve: Motion.curve,
        builder: (_, v, grid) => SliverOpacity(opacity: v, sliver: grid),
        child: SliverGrid.builder(
        itemCount: shown.length,
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: tile * 1.35, mainAxisSpacing: 8, crossAxisSpacing: 8, mainAxisExtent: tile * (app.gridReading != 0 && tile >= 58 ? 1.26 : 1.06)),
        itemBuilder: (context, i) {
                  final k = shown[i];
                  final st = app.status(k.c);
                  final (kana, latin) = Lookup.readingOf(k);
                  final marked = app.cards[k.c]?.marked != null;
                  return Tap(
                    // İşaretleme sırasında çalışılarak öğrenilmiş kanjiler değişmez.
                    onTap: () {
                      if (!_marking) {
                        Navigator.of(context).push(route(KanjiDetailScreen(char: k.c)));
                      } else if (marked || !st.isKnown) {
                        app.setKnown([k.c], !marked);
                      }
                    },
                    label: '${k.c}, ${app.gridReading == 0 ? '' : '$kana, '}${k.meaning}, ${st.label}',
                    selected: _marking && st.isKnown,
                    radius: tile * 0.2,
                    child: AnimatedContainer(
                      duration: Motion.of(context, Motion.quick),
                      decoration: BoxDecoration(
                        color: t.paper.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(tile * 0.2),
                        border: _marking && st.isKnown ? Border.all(color: t.p.ok, width: 2) : null,
                      ),
                      child: Stack(children: [
                        Positioned(
                          top: 7,
                          right: 7,
                          child: MasteryMark(st, size: 7),
                        ),
                        Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(k.c, style: S.kanji(t.ink, tile * 0.44).copyWith(height: 1.15)),
                            if (app.gridReading != 0)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(app.gridReading == 1 ? kana : latin, maxLines: 1, style: S.jp(t.ink, size: (tile * 0.16).clamp(9.0, 15.0).toDouble()).copyWith(height: 1.25)),
                                ),
                              ),
                            if (tile >= 58)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(k.shortMeaning, maxLines: 1, overflow: TextOverflow.ellipsis, style: S.text(t.muted, (tile * 0.165).clamp(10.0, 14.0).toDouble())),
                              ),
                          ]),
                        ),
                      ]),
                    ),
                  );
                },
      )),
    ));
  }
}
