import 'package:flutter/material.dart';

import '../data.dart';
import '../fsrs.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ruby.dart';

/// Tekrar sekmesi: zamanı gelen kartlar.
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return KPage(
      header: const AppHeader(),
      children: [
        const PageTitle(title: 'Tekrar', vertical: '復習'),
        const SizedBox(height: 16),
        // Kuyruk ekran her açıldığında yeniden hesaplanır.
        ReviewDeck(chars: AppScope.read(context).dueChars()),
      ],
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
    final app = AppScope.read(context);
    final c = _queue[_idx];
    app.review(c, m);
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
      return PaperCard(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_queue.isEmpty ? '今日はなし' : 'お疲れさま', style: S.mincho(t.accent, size: 14)),
          const SizedBox(height: 8),
          Text(_queue.isEmpty ? 'Şu an tekrar edilecek kart yok' : 'Tekrar bitti', style: S.big(t.p.ink).copyWith(fontSize: 24)),
          if (_reviewed > 0) ...[
            const SizedBox(height: 12),
            Row(children: [
              _Tally(label: 'Bildim', n: _tally[Mark.good]!, color: t.p.ok),
              _Tally(label: 'Emin değilim', n: _tally[Mark.hard]!, color: t.p.warn),
              _Tally(label: 'Bilemedim', n: _tally[Mark.again]!, color: t.p.bad),
            ]),
          ],
          if (widget.onDone != null) ...[
            const SizedBox(height: 16),
            Btn('Devam', expand: true, big: true, onTap: () => widget.onDone!(_reviewed)),
          ],
        ]),
      );
    }

    final c = _queue[_idx];
    final k = Db.get(c);
    final word = Db.wordsFor(c).firstOrNull;
    final sentence = Db.sentencesFor(c).firstOrNull;
    final card = app.cards[c];
    final now = DateTime.now();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Text('${_idx + 1} / ${_queue.length}', style: S.mono(t.p.muted)),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(value: _idx / _queue.length, minHeight: 3, backgroundColor: t.p.line, color: t.p.ink),
          ),
        ),
      ]),
      const SizedBox(height: 12),
      PaperCard(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(children: [
          Text(card == null || card.reps == 0 ? 'YENİ' : 'N${k?.lv ?? ''}', style: S.kicker(t.accent)),
          const SizedBox(height: 4),
          Text(c, style: S.kanji(t.p.ink, 104).copyWith(height: 1.15)),
          if (_revealed && k != null) ...[
            Container(height: 1, color: t.p.line, margin: const EdgeInsets.symmetric(vertical: 12)),
            Text(k.meaning, textAlign: TextAlign.center, style: S.big(t.p.ink).copyWith(fontSize: 24)),
            const SizedBox(height: 6),
            Text(
              [if (k.on.isNotEmpty) '音 ${k.on.take(3).join('・')}', if (k.kun.isNotEmpty) '訓 ${k.kun.take(3).join('・')}'].join('   '),
              textAlign: TextAlign.center,
              style: S.jp(t.p.muted, size: 14),
            ),
            if (word != null) ...[
              const SizedBox(height: 12),
              InkWell(
                onTap: () => Speech.say(word.r),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${word.w} ', style: S.kanji(t.p.ink, 20)),
                      TextSpan(text: '${word.r} · ', style: S.jp(t.p.muted, size: 13)),
                      TextSpan(text: word.tr, style: S.body(t.p.ink)),
                    ]),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
            if (sentence != null) ...[
              const SizedBox(height: 8),
              Ruby(segments: sentence.s, size: 17, highlight: c, furigana: app.furigana),
              Text(sentence.tr, textAlign: TextAlign.center, style: S.serifItalic(t.p.muted).copyWith(fontSize: 13.5)),
            ],
          ],
        ]),
      ),
      const SizedBox(height: 14),
      if (!_revealed)
        Btn('Göster', big: true, expand: true, onTap: () => setState(() => _revealed = true))
      else
        Row(children: [
          for (final (m, label, color) in [
            (Mark.again, 'Bilemedim', t.p.bad),
            (Mark.hard, 'Emin değilim', t.p.warn),
            (Mark.good, 'Bildim', t.p.ok),
          ]) ...[
            if (m != Mark.again) const SizedBox(width: 8),
            Expanded(
              child: Material(
                color: m == Mark.good ? t.p.ink : t.p.paper,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: m == Mark.good ? BorderSide.none : BorderSide(color: t.p.line2)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _mark(m),
                  child: SizedBox(
                    height: 60,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Dot(m == Mark.good ? t.p.onPrimary : color),
                        const SizedBox(width: 6),
                        Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: S.strong(m == Mark.good ? t.p.onPrimary : t.p.ink))),
                      ]),
                      Text(Fsrs.formatWait(card, m, now), style: S.mono(m == Mark.good ? t.p.line2 : t.p.muted, size: 11)),
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ]),
    ]);
  }
}

class _Tally extends StatelessWidget {
  const _Tally({required this.label, required this.n, required this.color});
  final String label;
  final int n;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$n', style: S.big(t.p.ink).copyWith(fontSize: 26)),
        Row(children: [Dot(color), const SizedBox(width: 5), Flexible(child: Text(label, style: S.label(t.p.muted)))]),
      ]),
    );
  }
}
