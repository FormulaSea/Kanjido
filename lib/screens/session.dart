import 'dart:math';

import 'package:flutter/material.dart';

import '../data.dart';
import '../planner.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/readings.dart';
import '../widgets/scenery.dart';
import 'kanji_detail.dart';
import 'quiz.dart';
import 'review.dart';
import 'write.dart';

/// Günlük ders: Öğren → Yaz → Tekrar → Test → Bitti.
/// Tüm adımlar tek ekranda sırayla ilerler; yarıda kalırsa aynı adımdan sürer.
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  final pad = PadController();
  final _scroll = ScrollController();
  late SessionData _s;
  int _i = 0;
  bool _written = false;
  int _reviewed = 0;
  int? _quizScore;
  List<String> _due = const [];
  bool _ready = false;

  static const _steps = [(SessionStep.learn, 'Öğren', '学'), (SessionStep.write, 'Yaz', '書'), (SessionStep.review, 'Tekrar', '復'), (SessionStep.quiz, 'Test', '試')];

  List<String> get _kanji => _s.kanji.where((c) => Db.get(c) != null).toList();
  List<String> get _writable => _kanji.where((c) => Db.strokes(c) != null).toList();

  @override
  void initState() {
    super.initState();
    pad.addListener(_onPad);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final app = AppScope.read(context);
    _s = app.todaySession();
    // Öğrenilecek ya da yazılacak bir şey yoksa ilgili adımı atla.
    if (_s.step == SessionStep.learn && _kanji.isEmpty) _s.step = SessionStep.review;
    if (_s.step == SessionStep.write && _writable.isEmpty) _s.step = SessionStep.review;
    if (_s.step == SessionStep.review) _due = app.dueChars();
    if (_s.step == SessionStep.write) pad.load(_writable.first);
  }

  @override
  void dispose() {
    pad.removeListener(_onPad);
    pad.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onPad() {
    if (!pad.complete || _written || _s.step != SessionStep.write) return;
    final list = _writable;
    if (_i >= list.length) return;
    final app = AppScope.read(context);
    app.recordWriting(list[_i], mistakes: pad.mistakes, guided: true);
    final k = Db.get(list[_i]);
    if (app.autoSpeak && k != null) Speech.say(Speech.primaryReading(k), context: context);
    setState(() => _written = true);
  }

  void _go(SessionStep step) {
    final app = AppScope.read(context);
    if (step.index > SessionStep.learn.index) app.introduce(_s.kanji); // yeni kanjiler tekrar destesine girer
    app.setStep(step);
    setState(() {
      _s.step = step;
      _i = 0;
      _written = false;
      if (step == SessionStep.review) _due = app.dueChars(); // kuyruk bu adıma girildiği anda hesaplanır
    });
    if (step == SessionStep.write && _writable.isNotEmpty) pad.load(_writable.first);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return Scaffold(
      backgroundColor: t.p.bg,
      body: GlassBackdrop(
        signature: Object.hash(t.p, app.background),
        background: ColoredBox(color: t.p.bg, child: Opacity(opacity: 0.7, child: Scenery(t: t, style: app.background))),
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(children: [
                IconGlassButton(icon: Icons.close, label: 'Dersi kapat', onTap: () => Navigator.of(context).maybePop()),
                const Spacer(),
                Flexible(flex: 8, child: _stepper(t, wide)),
                const Spacer(),
                const SizedBox(width: 48),
              ]),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, c) {
                final side = c.maxWidth > 820 + 56 ? (c.maxWidth - 820) / 2 : (wide ? 28.0 : 16.0);
                return ListView(
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(side, 18, side, 28),
                  children: [
                    if (_s.note != null && _s.step.index <= SessionStep.learn.index) ...[
                      Text(_s.note!, style: S.text(t.muted, 13)),
                      const SizedBox(height: 12),
                    ],
                    Enter(key: ValueKey(_s.step), from: const Offset(28, 0), child: _body(t)),
                  ],
                );
              }),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _stepper(Kt t, bool wide) {
    final step = _s.step;
    return Glass(
      stadium: true,
      floating: true,
      padding: const EdgeInsets.all(6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final (s, label, jp) in _steps)
            Semantics(
              selected: s == step,
              label: label,
              child: ExcludeSemantics(
                child: AnimatedContainer(
                  duration: Motion.of(context),
                  curve: Motion.curve,
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: s == step ? t.sel : t.sel.withValues(alpha: 0), borderRadius: BorderRadius.circular(999)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (s.index < step.index) Icon(Icons.check_circle, size: 18, color: t.accent) else Text(jp, style: S.mincho(s == step ? t.accent : t.muted, size: 13)),
                    if (s == step || wide) ...[
                      const SizedBox(width: 7),
                      Text(label, style: S.text(s == step ? t.ink : t.muted, 14, weight: s == step ? FontWeight.w600 : FontWeight.w400)),
                    ],
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _body(Kt t) {
    final app = AppScope.read(context);
    switch (_s.step) {
      case SessionStep.learn:
        if (_kanji.isNotEmpty) return _learn(t);
        return const SizedBox();
      case SessionStep.write:
        if (_writable.isNotEmpty) return _write(t);
        return const SizedBox();
      case SessionStep.review:
        return ReviewDeck(
          key: ValueKey('review${_due.join()}'),
          chars: _due,
          onDone: (n) {
            _reviewed = n;
            _go(SessionStep.quiz);
          },
        );
      case SessionStep.quiz:
        final list = _kanji;
        return QuizRunner(
          key: const ValueKey('quiz'),
          level: app.level,
          focus: list,
          count: list.isEmpty ? 8 : min(10, max(5, list.length + 4)),
          doneLabel: 'Dersi bitir',
          onDone: (score) {
            _quizScore = score;
            _go(SessionStep.done);
          },
        );
      case SessionStep.done:
        return _done(t);
    }
  }

  Widget _counter(String label, int n, Kt t) => Row(children: [
        Kicker(label),
        const Spacer(),
        for (var j = 0; j < n; j++)
          AnimatedContainer(
            duration: Motion.of(context),
            width: 16,
            height: 4,
            margin: const EdgeInsets.only(left: 6),
            decoration: BoxDecoration(color: j <= _i ? t.ink : t.ink.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(2)),
          ),
        const SizedBox(width: 8),
        Text('${_i + 1}/$n', style: S.mono(t.muted, size: 13)),
      ]);

  Widget _learn(Kt t) {
    final list = _kanji;
    final idx = _i.clamp(0, list.length - 1).toInt();
    final k = Db.get(list[idx])!;
    final last = idx >= list.length - 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _counter('Yeni kanji', list.length, t),
      const SizedBox(height: 16),
      Enter(key: ValueKey('card${k.c}'), from: const Offset(28, 0), child: Glass(radius: 34, padding: const EdgeInsets.all(24), child: KanjiLesson(key: ValueKey(k.c), kanji: k, autoplay: true, compact: true))),
      const SizedBox(height: 16),
      GlassButton('Zaten biliyorum', expand: true, onTap: () {
        final app = AppScope.read(context);
        app.skipInSession(k.c);
        if (_kanji.isEmpty) {
          _go(SessionStep.review);
          return;
        }
        setState(() => _i = idx.clamp(0, _kanji.length - 1).toInt());
        if (_scroll.hasClients) _scroll.jumpTo(0);
      }),
      const SizedBox(height: 10),
      Row(children: [
        if (idx > 0) ...[GlassButton('Önceki', big: true, onTap: () => setState(() => _i = idx - 1)), const SizedBox(width: 10)],
        Expanded(
          child: TintButton(last ? 'Yazmaya geç' : 'Sonraki kanji', big: true, expand: true, onTap: () {
            if (last) {
              _go(_writable.isEmpty ? SessionStep.review : SessionStep.write);
            } else {
              setState(() => _i = idx + 1);
              if (_scroll.hasClients) _scroll.jumpTo(0);
            }
          }),
        ),
      ]),
    ]);
  }

  Widget _write(Kt t) {
    final list = _writable;
    final idx = _i.clamp(0, list.length - 1).toInt();
    final k = Db.get(list[idx])!;
    final last = idx >= list.length - 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _counter('Yazılış', list.length, t),
      const SizedBox(height: 16),
      Enter(key: ValueKey('info${k.c}'), from: const Offset(28, 0), child: Glass(
        radius: 30,
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(k.meaning, style: S.title(t.ink, 22))),
            const SizedBox(width: 12),
            Text('${k.st} çizgi', style: S.mono(t.muted, size: 13)),
          ]),
          const SizedBox(height: 12),
          Readings(kanji: k, maxKun: 2, maxOn: 2),
        ]),
      )),
      const SizedBox(height: 16),
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: AspectRatio(aspectRatio: 1, child: WritingPad(pad: pad, char: k.c, mode: WriteMode.guided)))),
      const SizedBox(height: 16),
      ListenableBuilder(
        listenable: pad,
        builder: (_, __) => Row(children: [
          IconGlassButton(icon: Icons.undo, label: 'Geri al', size: 54, onTap: () {
            pad.undo();
            setState(() => _written = false);
          }),
          const SizedBox(width: 10),
          IconGlassButton(
            icon: _written ? Icons.refresh : Icons.lightbulb_outline,
            label: _written ? 'Tekrar yaz' : 'İpucu',
            size: 54,
            onTap: () {
              if (_written) {
                pad.clear();
                setState(() => _written = false);
              } else {
                pad.showHint();
              }
            },
          ),
          const SizedBox(width: 10),
          Expanded(child: pad.miss != null ? Text(pad.miss!, style: S.text(t.p.bad, 13, weight: FontWeight.w500)) : PadStatus(pad: pad)),
          const SizedBox(width: 10),
          TintButton(
            _written ? (last ? 'Tekrara geç' : 'Sonraki') : 'Geç',
            big: true,
            color: _written ? t.accent : t.muted,
            onTap: () {
              if (last) {
                _go(SessionStep.review);
              } else {
                setState(() {
                  _i = idx + 1;
                  _written = false;
                });
                pad.load(list[idx + 1]);
              }
            },
          ),
        ]),
      ),
    ]);
  }

  Widget _done(Kt t) {
    final app = AppScope.read(context);
    final list = _kanji;
    Widget stat(String n, String label) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n, style: S.title(t.ink, 26)),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(label, maxLines: 1, style: S.text(t.muted, 13))),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Glass(
        radius: 34,
        padding: const EdgeInsets.all(26),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text('今日の稽古 · おわり', style: S.mincho(t.accent, size: 14))), Hanko(app.streak)]),
          const SizedBox(height: 10),
          Text('Bugünlük tamam', style: S.title(t.ink, 30)),
          if (list.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in list)
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: t.paper, borderRadius: BorderRadius.circular(14)),
                  child: Text(c, style: S.kanji(t.ink, 28).copyWith(height: 1.15)),
                ),
            ]),
          ],
          const SizedBox(height: 16),
          Row(children: [
            stat('${list.length}', 'yeni kanji'),
            stat('$_reviewed', 'tekrar'),
            stat(_quizScore == null ? '—' : '$_quizScore', 'doğru cevap'),
          ]),
          if (list.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Yeni kanjiler yarın tekrar sorulacak. Üç farklı günde hatırladığın kanji "biliniyor" olur.', style: S.text(t.muted, 14)),
          ],
        ]),
      ),
      const SizedBox(height: 16),
      TintButton('Ana sayfaya dön', big: true, expand: true, onTap: () => Navigator.of(context).maybePop()),
      const SizedBox(height: 10),
      GlassButton('Birkaç kanji daha', expand: true, onTap: () {
        if (Planner.nextNew(app.known, app.level, 1).isEmpty) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('Öğrenilecek yeni kanji kalmadı. Tebrikler!')));
          return;
        }
        final next = app.extraSession(3);
        setState(() {
          _s = next;
          _i = 0;
          _reviewed = 0;
          _quizScore = null;
        });
      }),
    ]);
  }
}
