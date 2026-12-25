import 'package:flutter/material.dart';

import '../data.dart';
import '../fsrs.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/readings.dart';
import '../widgets/ruby.dart';
import 'shell.dart';

/// Tekrar sekmesi: zamanı gelen kartlar.
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Screen(
      title: 'Tekrar',
      jp: '復習',
      maxWidth: 720,
      onProfile: () => Nav.profile(context),
      // Kuyruk ekran her açıldığında yeniden hesaplanır.
      children: [ReviewDeck(chars: AppScope.read(context).dueChars())],
    );
  }
}

/// Kart destesi. Günlük derste de aynı bileşen kullanılır.
class ReviewDeck extends StatefulWidget {
  const ReviewDeck({super.key, required this.chars, this.onDone});
  final List<String> chars;
  final ValueChanged<int>? onDone;

  @override
  State<ReviewDeck> createState() => _ReviewDeckState();
}

class _ReviewDeckState extends State<ReviewDeck> {
  late final List<String> _queue = [...widget.chars];
  final _again = <String, int>{};
  int _idx = 0;
  int _reviewed = 0;
  bool _revealed = false;
  final _tally = {Mark.good: 0, Mark.hard: 0, Mark.again: 0};

  void _mark(Mark m) {
    final c = _queue[_idx];
    AppScope.read(context).review(c, m);
    _reviewed++;
    _tally[m] = _tally[m]! + 1;
    // Bilinemeyen kart destenin sonunda bir kez daha gelir.
    if (m == Mark.again && (_again[c] ?? 0) < 2) {
      _again[c] = (_again[c] ?? 0) + 1;
      _queue.add(c);
    }
    setState(() {
      _idx++;
      _revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;

    if (_queue.isEmpty || _idx >= _queue.length) {
      Widget tally(String label, int n, Color color) => Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$n', style: S.title(t.ink, 28)),
              Row(children: [Dot(color), const SizedBox(width: 5), Flexible(child: Text(label, style: S.text(t.muted, 13)))]),
            ]),
          );
      return Enter(key: const ValueKey('done'), child: Glass(
        radius: 32,
        padding: const EdgeInsets.all(26),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_queue.isEmpty ? '今日はなし' : 'お疲れさま', style: S.mincho(t.accent, size: 14)),
          const SizedBox(height: 10),
          Text(_queue.isEmpty ? 'Şu an tekrar edilecek kart yok' : 'Tekrar bitti', style: S.title(t.ink, 26)),
          if (_reviewed > 0) ...[
            const SizedBox(height: 14),
            Row(children: [
              tally('Bildim', _tally[Mark.good]!, t.p.ok),
              tally('Emin değilim', _tally[Mark.hard]!, t.p.warn),
              tally('Bilemedim', _tally[Mark.again]!, t.p.bad),
            ]),
          ],
          if (widget.onDone != null) ...[
            const SizedBox(height: 18),
            TintButton('Devam', big: true, expand: true, onTap: () => widget.onDone!(_reviewed)),
          ],
        ]),
      ));
    }

    final c = _queue[_idx];
    final k = Db.get(c);
    final word = Db.wordsFor(c).firstOrNull;
    final sentence = Db.sentencesFor(c).firstOrNull;
    final card = app.cards[c];
    final now = DateTime.now();

    Widget markButton(Mark m, String label, Color color) => Expanded(
          child: Glass(
            radius: 22,
            shadow: false,
            tint: m == Mark.good ? t.accent.withValues(alpha: 0.92) : null,
            child: Tap(
              onTap: () => _mark(m),
              label: label,
              radius: 22,
              child: Container(
                height: 62,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Dot(m == Mark.good ? Colors.white : color),
                    const SizedBox(width: 6),
                    Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: S.text(m == Mark.good ? Colors.white : t.ink, 15, weight: FontWeight.w600)))),
                  ]),
                  const SizedBox(height: 3),
                  Opacity(opacity: 0.75, child: Text(Fsrs.formatWait(card, m, now), style: S.mono(m == Mark.good ? Colors.white : t.ink, size: 12))),
                ]),
              ),
            ),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Text('${_idx + 1} / ${_queue.length}', style: S.text(t.ink, 14, weight: FontWeight.w600)),
        const SizedBox(width: 10),
        Expanded(child: SmoothProgress(value: _idx / _queue.length, color: t.accent, background: t.soft)),
      ]),
      const SizedBox(height: 16),
      Enter(key: ValueKey('card$_idx'), from: const Offset(28, 0), child: Glass(
        radius: 34,
        padding: const EdgeInsets.all(26),
        child: Grow(child: Column(children: [
          Kicker(card == null || card.reps == 0 ? 'Yeni' : 'N${k?.lv ?? 5}'),
          Text(c, style: S.kanji(t.ink, 120).copyWith(height: 1.2)),
          if (_revealed && k != null)
            Enter(key: const ValueKey('answer'), from: const Offset(0, 8), child: Column(children: [
            Divider(height: 20, color: t.ink.withValues(alpha: 0.12)),
            Text(k.meaning, textAlign: TextAlign.center, style: S.title(t.ink, 26)),
            const SizedBox(height: 10),
            Readings(kanji: k, center: true),
            if (word != null) ...[
              const SizedBox(height: 10),
              Tap(
                onTap: () => Speech.say(word.r, context: context),
                label: '${word.w}, ${word.r}, ${word.tr}',
                radius: 8,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(word.w, style: S.kanji(t.ink, 21)),
                    const SizedBox(width: 8),
                    Flexible(child: Text('${word.r} · ${word.tr}', style: S.text(t.muted, 14))),
                  ]),
                ),
              ),
            ],
            if (sentence != null) ...[
              const SizedBox(height: 8),
              Ruby(segments: sentence.s, size: 19, highlight: c, furigana: app.furigana),
              const SizedBox(height: 3),
              Text(sentence.tr, textAlign: TextAlign.center, style: S.serifItalic(t.muted).copyWith(fontSize: 14)),
            ],
          ])),
        ])),
      )),
      const SizedBox(height: 16),
      if (!_revealed)
        TintButton('Göster', big: true, expand: true, onTap: () {
          setState(() => _revealed = true);
          if (app.autoSpeak && k != null) Speech.say(Speech.primaryReading(k), context: context);
        })
      else
        Enter(key: ValueKey('marks$_idx'), child: Row(children: [
          markButton(Mark.again, 'Bilemedim', t.p.bad),
          const SizedBox(width: 10),
          markButton(Mark.hard, 'Emin değilim', t.p.warn),
          const SizedBox(width: 10),
          markButton(Mark.good, 'Bildim', t.p.ok),
        ])),
    ]);
  }
}
