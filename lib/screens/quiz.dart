import 'package:flutter/material.dart';

import '../data.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/readings.dart';
import '../widgets/ruby.dart';

class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key, required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    return SheetPage(
      title: 'N$level testi',
      maxWidth: 820,
      child: QuizRunner(level: level, onDone: (_) => Navigator.of(context).maybePop()),
    );
  }
}

/// Anlam, okunuş ve "boşluğa hangi kanji" sorularını sırayla soran bileşen.
class QuizRunner extends StatefulWidget {
  const QuizRunner({super.key, required this.level, this.focus = const [], this.count = 10, this.onDone, this.doneLabel = 'Bitir'});
  final int level;
  final List<String> focus;
  final int count;
  final ValueChanged<int>? onDone;
  final String doneLabel;

  @override
  State<QuizRunner> createState() => _QuizRunnerState();
}

class _QuizRunnerState extends State<QuizRunner> {
  late List<Question> _qs = _build();
  int _idx = 0;
  int _score = 0;
  String? _picked;

  List<Question> _build() => QuizBuilder().build(widget.level, count: widget.count, focus: widget.focus, known: AppScope.read(context).known);

  void _pick(String o) {
    if (_picked != null) return;
    final q = _qs[_idx];
    setState(() {
      _picked = o;
      if (o == q.answer) _score++;
    });
    final app = AppScope.read(context);
    // Yanlış cevaplanan kanji tekrar destesine hemen geri döner.
    // Doğru cevap ustalık için o günü sayar.
    if (o != q.answer) {
      app.weak(q.kanji.split(''));
    } else {
      app.strong(q.kanji.split(''));
    }
    app.touchDay();
    final k = Db.get(q.kanji);
    if (app.autoSpeak && q.type == QType.meaning && k != null) Speech.say(Speech.primaryReading(k), context: context);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;

    if (_qs.isEmpty) {
      return Glass(
        radius: 30,
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Bu seviye için henüz soru yok.', style: S.text(t.ink, 15)),
          if (widget.onDone != null) ...[const SizedBox(height: 12), TintButton(widget.doneLabel, expand: true, onTap: () => widget.onDone!(0))],
        ]),
      );
    }

    if (_idx >= _qs.length) {
      final pct = (_score / _qs.length * 100).round();
      return Enter(key: const ValueKey('result'), child: Glass(
        radius: 32,
        padding: const EdgeInsets.all(26),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(pct >= 80 ? '見事' : (pct >= 50 ? 'いいね' : 'もう一度'), style: S.mincho(t.accent, size: 14)),
          const SizedBox(height: 10),
          Text('$_score / ${_qs.length} doğru', style: S.title(t.ink, 28)),
          const SizedBox(height: 4),
          Text('%$pct', style: S.mono(t.muted, size: 14, bold: true)),
          const SizedBox(height: 18),
          Row(children: [
            GlassButton('Yeniden', big: true, onTap: () => setState(() {
                  _qs = _build();
                  _idx = 0;
                  _score = 0;
                  _picked = null;
                })),
            if (widget.onDone != null) ...[
              const SizedBox(width: 10),
              Expanded(child: TintButton(widget.doneLabel, big: true, expand: true, onTap: () => widget.onDone!(_score))),
            ],
          ]),
        ]),
      ));
    }

    final q = _qs[_idx];
    final answered = _picked != null;
    final right = _picked == q.answer;
    final sentence = q.sentence;
    final qk = Db.get(q.kanji);
    final title = switch (q.type) {
      QType.meaning => 'Bu kanji ne anlama gelir?',
      QType.reading => 'Altı çizili kelime nasıl okunur?',
      QType.kanji => 'Boşluğa hangi kanji gelir?',
    };

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Text('${_idx + 1} / ${_qs.length}', style: S.text(t.ink, 14, weight: FontWeight.w600)),
        const SizedBox(width: 10),
        Expanded(child: SmoothProgress(value: _idx / _qs.length, color: t.accent, background: t.soft)),
        const SizedBox(width: 10),
        Text('$_score ✓', style: S.mono(t.p.ok, size: 13, bold: true)),
      ]),
      const SizedBox(height: 16),
      Enter(key: ValueKey('q$_idx'), from: const Offset(28, 0), child: Glass(
        radius: 34,
        padding: const EdgeInsets.all(26),
        child: Grow(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(header: true, child: Text(title, style: S.title(t.ink, 21))),
          const SizedBox(height: 14),
          if (sentence != null)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Ruby(
                    segments: sentence.s,
                    size: 32,
                    furigana: false,
                    underline: q.type == QType.reading ? q.target : null,
                    blank: q.type == QType.kanji ? q.target : null,
                    blankFill: answered ? sentence.s[q.target].t : null,
                    blankColor: answered ? (right ? t.p.ok : t.p.bad) : null,
                  ),
                  if (answered) ...[
                    if (q.type == QType.reading) Text(q.answer, style: S.jp(right ? t.p.ok : t.p.bad, size: 16, bold: true)),
                    Text(sentence.tr, style: S.serifItalic(t.muted).copyWith(fontSize: 16)),
                  ],
                ]),
              ),
              if (answered) IconButton(tooltip: 'Cümleyi dinle', icon: Icon(Icons.volume_up_outlined, color: t.muted), onPressed: () => Speech.say(sentence.plain, context: context)),
            ])
          else
            Column(children: [
              Text(q.kanji, style: S.kanji(t.ink, 110).copyWith(height: 1.2)),
              if (answered && qk != null) ...[const SizedBox(height: 8), Readings(kanji: qk, maxKun: 2, maxOn: 2)],
            ]),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: MediaQuery.sizeOf(context).width >= 700 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: q.type == QType.kanji ? 1.3 : 2.3,
            children: [for (final o in q.options) _option(o, q, answered, t)],
          ),
        ])),
      )),
      if (answered) ...[
        const SizedBox(height: 16),
        Enter(key: ValueKey('next$_idx'), child: TintButton(_idx == _qs.length - 1 ? 'Sonucu gör' : 'Sonraki', big: true, expand: true, onTap: () => setState(() {
              _idx++;
              _picked = null;
            }))),
      ],
    ]);
  }

  Widget _option(String o, Question q, bool answered, Kt t) {
    final correct = answered && o == q.answer;
    final wrong = answered && o == _picked && o != q.answer;
    final note = q.notes.where((n) => n.$1 == o).firstOrNull;
    final isKana = RegExp(r'[぀-ヿ]').hasMatch(o);
    final Widget label;
    if (q.type == QType.kanji) {
      label = Column(mainAxisSize: MainAxisSize.min, children: [
        Text(o, style: S.kanji(t.ink, 54).copyWith(height: 1.15)),
        if (answered && note != null)
          FittedBox(fit: BoxFit.scaleDown, child: Text('${note.$2} · ${note.$3}', maxLines: 1, style: S.text(t.muted, 12))),
      ]);
    } else if (isKana) {
      label = Text(o, textAlign: TextAlign.center, style: S.jp(t.ink, size: 20, bold: true));
    } else {
      label = Text(o, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: S.text(t.ink, 17, weight: FontWeight.w600));
    }
    return AnimatedOpacity(
      duration: Motion.of(context, Motion.quick),
      opacity: answered && !correct && !wrong ? 0.55 : 1,
      child: Tap(
        onTap: answered ? null : () => _pick(o),
        label: o + (correct ? ', doğru' : (wrong ? ', yanlış' : '')),
        radius: 24,
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.quick),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: correct ? t.p.ok.withValues(alpha: 0.22) : (wrong ? t.p.bad.withValues(alpha: 0.2) : t.sel),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: correct ? t.p.ok : (wrong ? t.p.bad : Colors.transparent), width: 2),
          ),
          child: Stack(children: [
            Center(child: label),
            if (correct) Positioned(top: 8, right: 0, child: Icon(Icons.check_circle, color: t.p.ok, size: 22)),
            if (wrong) Positioned(top: 8, right: 0, child: Icon(Icons.cancel, color: t.p.bad, size: 22)),
          ]),
        ),
      ),
    );
  }
}
