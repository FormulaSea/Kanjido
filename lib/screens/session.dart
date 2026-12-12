import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../speech.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/readings.dart';
import 'kanji_detail.dart';
import 'practice.dart';
import 'quiz.dart';
import 'review.dart';

/// Günlük ders: Öğren → Yaz → Tekrar → Test → Bitti.
/// Tüm adımlar tek ekranda, sırayla ilerler; yarıda kalırsa aynı adımdan sürer.
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  late SessionData _s;
  final _scroll = ScrollController();
  final _pad = GlobalKey<WritingPadState>();
  int _i = 0; // öğren / yaz adımında sıradaki kanji
  bool _written = false;
  int _reviewed = 0, _quizScore = 0, _quizTotal = 0;

  static const _steps = [
    (SessionStep.learn, 'Öğren', '学'),
    (SessionStep.write, 'Yaz', '書'),
    (SessionStep.review, 'Tekrar', '復'),
    (SessionStep.quiz, 'Test', '試'),
  ];

  @override
  void initState() {
    super.initState();
    _s = AppScope.read(context).todaySession();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(SessionStep step) {
    final app = AppScope.read(context);
    if (step.index > SessionStep.learn.index) app.introduce(_s.kanji); // yeni kanjiler tekrar destesine girer
    app.setStep(step);
    setState(() {
      _s = app.session ?? _s;
      _i = 0;
      _written = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final step = _s.step;
    final kanji = _s.kanji.where((c) => Db.get(c) != null).toList();
    final writable = kanji.where((c) => Db.strokes(c) != null).toList();

    final Widget body = switch (step) {
      SessionStep.learn when kanji.isNotEmpty => _learn(kanji, t),
      SessionStep.write when writable.isNotEmpty => _write(writable, t),
      SessionStep.learn || SessionStep.write || SessionStep.review => ReviewDeck(
          key: const ValueKey('review'),
          // Kuyruk bu adıma girildiği anda hesaplanır: bugünün yeni kanjileri de içinde.
          chars: app.dueChars(),
          onDone: (n) {
            _reviewed = n;
            _go(SessionStep.quiz);
          },
        ),
      SessionStep.quiz => QuizRunner(
          key: const ValueKey('quiz'),
          level: app.level,
          focus: kanji,
          count: kanji.isEmpty ? 8 : (kanji.length + 4).clamp(5, 10).toInt(),
          doneLabel: 'Dersi bitir',
          onDone: (score) {
            _quizScore = score;
            _quizTotal = 1;
            _go(SessionStep.done);
          },
        ),
      SessionStep.done => _done(kanji, t),
    };

    return Scaffold(
      backgroundColor: t.p.bg,
      body: SafeArea(
        child: Column(children: [
          SubHeader(title: 'Bugünkü ders', close: true),
          _Stepper(current: step, steps: _steps, skipLearn: kanji.isEmpty),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(_side(context), 12, _side(context), 28),
              children: [
                if (_s.note != null && step.index <= SessionStep.learn.index) ...[
                  Text(_s.note!, style: S.label(t.p.muted)),
                  const SizedBox(height: 10),
                ],
                body,
              ],
            ),
          ),
        ]),
      ),
    );
  }

  double _side(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w > 792 ? (w - 760) / 2 : 16;
  }

  Widget _learn(List<String> kanji, Kt t) {
    final k = Db.get(kanji[_i.clamp(0, kanji.length - 1).toInt()])!;
    final last = _i >= kanji.length - 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Counter(label: 'Yeni kanji', i: _i, n: kanji.length),
      const SizedBox(height: 14),
      KanjiLesson(key: ValueKey(k.c), kanji: k, autoplay: true, compact: true),
      const SizedBox(height: 20),
      Row(children: [
        if (_i > 0) ...[
          Btn('Önceki', kind: BtnKind.outline, onTap: () => setState(() => _i--)),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Btn(
            last ? 'Yazmaya geç' : 'Sonraki kanji',
            big: true,
            expand: true,
            onTap: () {
              if (last) {
                _go(SessionStep.write);
              } else {
                setState(() => _i++);
                if (_scroll.hasClients) _scroll.jumpTo(0);
              }
            },
          ),
        ),
      ]),
    ]);
  }

  Widget _write(List<String> kanji, Kt t) {
    final c = kanji[_i.clamp(0, kanji.length - 1).toInt()];
    final k = Db.get(c)!;
    final last = _i >= kanji.length - 1;
    void next() {
      if (last) {
        _go(SessionStep.review);
      } else {
        setState(() {
          _i++;
          _written = false;
        });
      }
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Counter(label: 'Yazılış', i: _i, n: kanji.length),
      const SizedBox(height: 6),
      Text.rich(TextSpan(children: [
        TextSpan(text: '${k.meaning} ', style: S.sub(t.p.ink)),
        TextSpan(text: '· ${k.st} çizgi', style: S.mono(t.p.muted)),
      ])),
      const SizedBox(height: 10),
      Readings(kanji: k, maxKun: 2, maxOn: 2),
      const SizedBox(height: 12),
      WritingPad(
        key: _pad,
        char: c,
        mode: WriteMode.guided,
        onComplete: (mistakes) {
          final app = AppScope.read(context);
          app.recordWriting(c, mistakes: mistakes, guided: true);
          if (app.autoSpeak) Speech.say(Speech.primaryReading(k), context: context);
          setState(() => _written = true);
        },
      ),
      const SizedBox(height: 14),
      Row(children: [
        Btn('Geri al', kind: BtnKind.outline, icon: Icons.undo, onTap: () => _pad.currentState?.undo()),
        const SizedBox(width: 8),
        Btn(_written ? 'Tekrar yaz' : 'İpucu', kind: BtnKind.outline, onTap: () {
          if (_written) {
            _pad.currentState?.reset();
            setState(() => _written = false);
          } else {
            _pad.currentState?.showHint();
          }
        }),
        const SizedBox(width: 8),
        Expanded(
          child: Btn(
            _written ? (last ? 'Tekrara geç' : 'Sonraki') : 'Geç',
            kind: _written ? BtnKind.primary : BtnKind.outline,
            expand: true,
            onTap: next,
          ),
        ),
      ]),
    ]);
  }

  Widget _done(List<String> kanji, Kt t) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PaperCard(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('今日の稽古 · おわり', style: S.mincho(t.accent, size: 14))),
            Hanko(AppScope.read(context).streak),
          ]),
          const SizedBox(height: 8),
          Text('Bugünlük tamam', style: S.big(t.p.ink)),
          const SizedBox(height: 16),
          if (kanji.isNotEmpty) ...[
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in kanji)
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: t.p.bg, border: Border.all(color: t.p.line), borderRadius: BorderRadius.circular(8)),
                  child: Text(c, style: S.kanji(t.p.ink, 26).copyWith(height: 1.2)),
                ),
            ]),
            const SizedBox(height: 16),
          ],
          Row(children: [
            _Stat(n: '${kanji.length}', label: 'yeni kanji'),
            _Stat(n: '$_reviewed', label: 'tekrar'),
            _Stat(n: _quizTotal == 0 ? '—' : '$_quizScore', label: 'doğru cevap'),
          ]),
        ]),
      ),
      const SizedBox(height: 14),
      Btn('Ana sayfaya dön', big: true, expand: true, onTap: () => Navigator.of(context).maybePop()),
      const SizedBox(height: 4),
      Center(
        child: Btn('Birkaç kanji daha', kind: BtnKind.link, onTap: () {
          final next = AppScope.read(context).extraSession(3);
          if (next.kanji.isEmpty) return;
          setState(() {
            _s = next;
            _i = 0;
            _reviewed = 0;
            _quizTotal = 0;
          });
        }),
      ),
    ]);
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.label, required this.i, required this.n});
  final String label;
  final int i, n;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Row(children: [
      Text(label.toUpperCase(), style: S.kicker(t.accent)),
      const Spacer(),
      for (var j = 0; j < n; j++)
        Container(
          width: 14,
          height: 4,
          margin: const EdgeInsets.only(left: 4),
          decoration: BoxDecoration(color: j <= i ? t.p.ink : t.p.line, borderRadius: BorderRadius.circular(2)),
        ),
      const SizedBox(width: 8),
      Text('${i + 1}/$n', style: S.mono(t.p.muted)),
    ]);
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.current, required this.steps, required this.skipLearn});
  final SessionStep current;
  final List<(SessionStep, String, String)> steps;
  final bool skipLearn;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.p.line))),
      child: Row(children: [
        for (final (s, label, jp) in steps)
          Expanded(
            child: Opacity(
              opacity: skipLearn && (s == SessionStep.learn || s == SessionStep.write) ? 0.35 : 1,
              child: Column(children: [
                Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: s.index < current.index ? t.p.ink : (s == current ? t.accent : t.p.line),
                  ),
                ),
                const SizedBox(height: 6),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(jp, style: S.mincho(s == current ? t.accent : t.p.sl, size: 12)),
                  const SizedBox(width: 4),
                  Text(label, style: S.nav(s == current ? t.p.ink : t.p.muted, s == current)),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.n, required this.label});
  final String n, label;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(n, style: S.big(t.p.ink).copyWith(fontSize: 24)),
        Text(label, style: S.label(t.p.muted)),
      ]),
    );
  }
}
