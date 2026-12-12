import 'package:flutter/material.dart';

import '../data.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ruby.dart';

class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key, required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    return KPage(
      header: SubHeader(title: 'N$level testi', close: true),
      children: [QuizRunner(level: level, onDone: (_) => Navigator.of(context).maybePop())],
    );
  }
}

/// Okunuş ve "hangi kanji" sorularını sırayla soran bileşen.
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
  late List<Question> _qs = QuizBuilder().build(widget.level, count: widget.count, focus: widget.focus);
  int _idx = 0;
  int _score = 0;
  String? _picked;

  void _pick(String o) {
    if (_picked != null) return;
    final q = _qs[_idx];
    setState(() {
      _picked = o;
      if (o == q.answer) _score++;
    });
    AppScope.read(context).touchDay();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;

    if (_qs.isEmpty) {
      return PaperCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Bu seviye için henüz soru yok.', style: S.body(t.p.ink)),
          if (widget.onDone != null) ...[const SizedBox(height: 12), Btn(widget.doneLabel, expand: true, onTap: () => widget.onDone!(0))],
        ]),
      );
    }

    if (_idx >= _qs.length) {
      final pct = (_score / _qs.length * 100).round();
      return PaperCard(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(pct >= 80 ? '見事' : (pct >= 50 ? 'いいね' : 'もう一度'), style: S.mincho(t.accent, size: 14)),
          const SizedBox(height: 8),
          Text('$_score / ${_qs.length} doğru', style: S.big(t.p.ink)),
          const SizedBox(height: 4),
          Text('%$pct', style: S.mono(t.p.muted)),
          const SizedBox(height: 16),
          Row(children: [
            Btn('Yeniden', kind: BtnKind.outline, onTap: () => setState(() {
                  _qs = QuizBuilder().build(widget.level, count: widget.count, focus: widget.focus);
                  _idx = 0;
                  _score = 0;
                  _picked = null;
                })),
            if (widget.onDone != null) ...[
              const SizedBox(width: 8),
              Expanded(child: Btn(widget.doneLabel, expand: true, onTap: () => widget.onDone!(_score))),
            ],
          ]),
        ]),
      );
    }

    final q = _qs[_idx];
    final seg = q.sentence.s[q.target];
    final answered = _picked != null;
    final isReading = q.type == QType.reading;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Text('${_idx + 1} / ${_qs.length}', style: S.mono(t.p.muted)),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(value: _idx / _qs.length, minHeight: 3, backgroundColor: t.p.line, color: t.p.ink),
          ),
        ),
        const SizedBox(width: 10),
        Text('$_score ✓', style: S.mono(t.p.ok)),
      ]),
      const SizedBox(height: 14),
      Text(isReading ? 'Altı çizili kelime nasıl okunur?' : 'Boşluğa hangi kanji gelir?', style: S.sub(t.p.ink)),
      const SizedBox(height: 10),
      PaperCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Ruby(
                segments: q.sentence.s,
                size: 22,
                furigana: false,
                underline: isReading ? q.target : null,
                blank: isReading ? null : q.target,
                blankFill: answered ? seg.t : null,
                blankColor: answered ? (_picked == q.answer ? t.p.ok : t.p.bad) : null,
              ),
              if (answered) Text(q.sentence.tr, style: S.serifItalic(t.p.muted)),
            ]),
          ),
          if (answered)
            IconButton(tooltip: 'Cümleyi dinle', icon: Icon(Icons.volume_up_outlined, color: t.p.sl, size: 20), onPressed: () => Speech.say(q.sentence.plain)),
        ]),
      ),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: isReading ? 2.6 : 1.9,
        children: [
          for (final o in q.options) _Option(text: o, kanji: !isReading, state: !answered ? 0 : (o == q.answer ? 1 : (o == _picked ? 2 : 3)), onTap: () => _pick(o)),
        ],
      ),
      if (answered && !isReading && q.notes.isNotEmpty) ...[
        const SizedBox(height: 12),
        for (final (c, r, m) in q.notes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              SizedBox(width: 30, child: Text(c, style: S.kanji(c == q.answer ? t.p.ok : t.p.ink, 20))),
              SizedBox(width: 92, child: Text(r, overflow: TextOverflow.ellipsis, style: S.jp(t.p.muted, size: 12.5))),
              Expanded(child: Text(m, overflow: TextOverflow.ellipsis, style: S.body(t.p.ink))),
            ]),
          ),
      ],
      const SizedBox(height: 14),
      if (answered)
        Btn(_idx == _qs.length - 1 ? 'Sonucu gör' : 'Sonraki', big: true, expand: true, onTap: () => setState(() {
              _idx++;
              _picked = null;
            })),
    ]);
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.text, required this.kanji, required this.state, required this.onTap});
  final String text;
  final bool kanji;
  final int state; // 0 seçilmedi, 1 doğru, 2 yanlış seçim, 3 diğer
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final bg = switch (state) { 1 => t.p.okSoft, 2 => t.p.badSoft, _ => t.p.paper };
    final border = switch (state) { 1 => t.p.ok, 2 => t.p.bad, _ => t.p.line2 };
    return Semantics(
      button: true,
      label: text + (state == 1 ? ', doğru' : (state == 2 ? ', yanlış' : '')),
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: border, width: state == 1 || state == 2 ? 1.5 : 1)),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: state == 0 ? onTap : null,
          child: Center(
            child: Opacity(
              opacity: state == 3 ? 0.5 : 1,
              child: Text(text, style: kanji ? S.kanji(t.p.ink, 34).copyWith(height: 1.2) : S.jp(t.p.ink, size: 18, bold: true)),
            ),
          ),
        ),
      ),
    );
  }
}
