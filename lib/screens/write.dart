import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../data.dart';
import '../fsrs.dart';
import '../planner.dart';
import '../speech.dart';
import '../state.dart';
import '../svg_path.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/kanji_strokes.dart';
import '../widgets/readings.dart';
import 'lookup_screen.dart';
import 'shell.dart';

enum WriteMode { watch, guided, free }

extension WriteModeName on WriteMode {
  String get label => const ['İzle', 'Kılavuzlu', 'Serbest'][index];
}

extension WriteReasonLabel2 on WriteReason {
  String get title => switch (this) {
        WriteReason.today => 'Bugün',
        WriteReason.due => 'Tekrar',
        WriteReason.unwritten => 'Yazılmadı',
        WriteReason.next => 'Sıradaki',
      };
}

/// Kalem kalınlığı (109'luk KanjiVG ızgarasında birim).
const penWidths = [3.7, 5.2, 7.0];

/// Yazma alanının durumu: kabul edilen çizgiler, hatalar, ipucu.
class PadController extends ChangeNotifier {
  List<Path> shapes = const [];
  final done = <List<Offset>>[];
  List<Offset> live = [];
  List<Offset>? missStroke;
  String? miss;
  bool hint = false;
  int mistakes = 0;

  int get accepted => done.length;
  int get total => shapes.length;
  bool get complete => shapes.isNotEmpty && done.length >= shapes.length;

  void load(String c) {
    shapes = (Db.strokes(c)?.paths ?? const []).map(parseSvgPath).toList();
    _reset();
    notifyListeners();
  }

  void _reset() {
    done.clear();
    live = [];
    missStroke = null;
    miss = null;
    hint = false;
    mistakes = 0;
  }

  void clear() {
    _reset();
    notifyListeners();
  }

  void undo() {
    if (done.isNotEmpty) done.removeLast();
    miss = null;
    missStroke = null;
    notifyListeners();
  }

  void showHint() {
    if (!hint) mistakes++; // ipucu bir hata sayılır
    hint = true;
    notifyListeners();
  }

  void start(Offset p) {
    live = [p];
    notifyListeners();
  }

  void add(Offset p) {
    live.add(p);
    notifyListeners();
  }

  void end() {
    final pts = live;
    live = [];
    // Kazara dokunuş (nokta, kısa sürtünme) hata sayılmaz, yok sayılır.
    var length = 0.0;
    for (var i = 1; i < pts.length; i++) {
      length += (pts[i] - pts[i - 1]).distance;
    }
    if (complete || pts.length < 2 || length < 4) {
      notifyListeners();
      return;
    }
    final issue = judgeStroke(pts, shapes[done.length]);
    if (issue == StrokeIssue.none) {
      done.add(pts);
      miss = null;
      missStroke = null;
      hint = false;
    } else {
      mistakes++;
      missStroke = pts;
      miss = switch (issue) {
        StrokeIssue.direction => 'Yön ters',
        StrokeIssue.position => 'Başlangıç ya da bitiş yeri farklı',
        _ => 'Biçim farklı',
      };
    }
    notifyListeners();
  }
}

class _ImmediatePan extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

/// Yazma kâğıdı: kılavuz çizgiler, sıradaki çizgi ipucu, parmak/kalem girişi.
class WritingPad extends StatelessWidget {
  const WritingPad({super.key, required this.pad, required this.char, required this.mode, this.playKey = 0, this.maxSide = 560});
  final PadController pad;
  final String char;
  final WriteMode mode;
  final int playKey;
  final double maxSide;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    return LayoutBuilder(builder: (context, c) {
      final side = [c.maxWidth, maxSide, if (c.maxHeight.isFinite) c.maxHeight].reduce((a, b) => a < b ? a : b);
      final scale = 109 / side;
      Widget inner;
      if (mode == WriteMode.watch) {
        inner = KanjiStrokes(char: char, size: side, numbers: true, guides: true, playKey: playKey, strokeWidth: 5);
      } else {
        inner = Semantics(
          label: 'Yazma alanı',
          child: RawGestureDetector(
            gestures: {
              _ImmediatePan: GestureRecognizerFactoryWithHandlers<_ImmediatePan>(
                () => _ImmediatePan(),
                (r) => r
                  ..dragStartBehavior = DragStartBehavior.down
                  ..onStart = (d) {
                    pad.start(d.localPosition * scale);
                  }
                  ..onUpdate = (d) {
                    pad.add(d.localPosition * scale);
                  }
                  ..onEnd = (_) {
                    pad.end();
                  },
              ),
            },
            child: ListenableBuilder(
              listenable: pad,
              builder: (_, __) => CustomPaint(
                size: Size.square(side),
                painter: _PadPainter(pad, t, mode == WriteMode.guided, penWidths[app.penSize.clamp(0, 2).toInt()]),
              ),
            ),
          ),
        );
      }
      return Center(
        child: Container(
          width: side,
          height: side,
          decoration: BoxDecoration(
            color: t.paper,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: t.line),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 24, offset: const Offset(0, 14))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            if (mode != WriteMode.watch) Positioned.fill(child: CustomPaint(painter: _Guides(t.line))),
            Positioned.fill(child: inner),
          ]),
        ),
      );
    });
  }
}

class _Guides extends CustomPainter {
  _Guides(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = c
      ..strokeWidth = 1;
    for (var y = 20.0; y < s.height - 20; y += 10) {
      canvas.drawLine(Offset(s.width / 2, y), Offset(s.width / 2, y + 5), p);
    }
    for (var x = 20.0; x < s.width - 20; x += 10) {
      canvas.drawLine(Offset(x, s.height / 2), Offset(x + 5, s.height / 2), p);
    }
  }

  @override
  bool shouldRepaint(_Guides o) => o.c != c;
}

class _PadPainter extends CustomPainter {
  _PadPainter(this.pad, this.t, this.guided, this.pen);
  final PadController pad;
  final Kt t;
  final bool guided;
  final double pen;

  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Path _poly(List<Offset> pts) {
    final p = Path();
    if (pts.isEmpty) return p;
    p.moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 109);
    if (guided) {
      for (final p in pad.shapes) {
        canvas.drawPath(p, _stroke(t.line.withValues(alpha: 0.55), 7));
      }
    }
    for (final pts in pad.done) {
      canvas.drawPath(_poly(pts), _stroke(t.ink, pen));
    }
    final next = pad.accepted < pad.shapes.length ? pad.shapes[pad.accepted] : null;
    if (next != null && (guided || pad.hint)) {
      if (pad.hint) {
        canvas.drawPath(next, _stroke(t.accent, 2.4));
      } else {
        for (final m in next.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 5.2) {
            canvas.drawPath(m.extractPath(d, d + 2.6), _stroke(t.accent, 1.2));
          }
        }
      }
      final start = next.computeMetrics().firstOrNull?.getTangentForOffset(0)?.position;
      if (start != null) {
        canvas.drawCircle(start, 2.5, Paint()..color = t.accent);
        canvas.drawCircle(start, 5.5, _stroke(t.accent.withValues(alpha: 0.5), 0.8));
      }
    }
    if (pad.missStroke != null) canvas.drawPath(_poly(pad.missStroke!), _stroke(t.p.bad.withValues(alpha: 0.6), pen * 0.9));
    if (pad.live.isNotEmpty) canvas.drawPath(_poly(pad.live), _stroke(t.ink, pen));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PadPainter old) => true;
}

/// Çizgi ilerlemesi.
class PadStatus extends StatelessWidget {
  const PadStatus({super.key, required this.pad});
  final PadController pad;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return ListenableBuilder(
      listenable: pad,
      builder: (_, __) => Semantics(
        label: '${pad.total} çizgiden ${pad.accepted} yazıldı',
        child: ExcludeSemantics(
          child: Wrap(spacing: 5, runSpacing: 5, children: [
            for (var i = 0; i < (pad.total == 0 ? 1 : pad.total); i++)
              Container(
                width: pad.total > 12 ? 10 : 22,
                height: 5,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: i < pad.accepted ? t.ink : (i == pad.accepted ? t.accent : t.ink.withValues(alpha: 0.15)),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Yazılış sekmesi. Sıra: bugün öğrenilenler → yazma tekrarı gelenler → hiç yazılmamışlar → sıradaki yeni kanjiler.
class WriteScreen extends StatefulWidget {
  const WriteScreen({super.key, this.chars});
  final List<String>? chars;
  @override
  State<WriteScreen> createState() => _WriteScreenState();
}

class _WriteScreenState extends State<WriteScreen> {
  final pad = PadController();
  List<(String, WriteReason?)> queue = const [];
  int idx = 0;
  WriteMode mode = WriteMode.guided;
  int play = 0;
  final done = <String>{};
  bool _ready = false;
  bool _recorded = false;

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
    _reload();
  }

  @override
  void dispose() {
    pad.removeListener(_onPad);
    pad.dispose();
    super.dispose();
  }

  void _onPad() {
    if (!pad.complete || _recorded || queue.isEmpty) return;
    _recorded = true;
    final c = queue[idx].$1;
    final app = AppScope.read(context);
    app.recordWriting(c, mistakes: pad.mistakes, guided: mode == WriteMode.guided);
    final k = Db.get(c);
    if (app.autoSpeak && k != null) Speech.say(Speech.primaryReading(k), context: context);
    setState(() => done.add(c));
  }

  void _reload() {
    final app = AppScope.read(context);
    queue = widget.chars != null ? [for (final c in widget.chars!) (c, null)] : [for (final (c, r) in app.writingQueue()) (c, r)];
    done.clear();
    _go(0);
  }

  void _go(int i) {
    if (i < 0 || i >= queue.length) return;
    final app = AppScope.read(context);
    final c = queue[i].$1;
    setState(() {
      idx = i;
      _recorded = false;
      mode = app.writing[c]?.state == CardState.review ? WriteMode.free : WriteMode.guided;
    });
    pad.load(c);
  }

  void _next() {
    if (idx + 1 < queue.length) {
      _go(idx + 1);
    } else if (widget.chars != null) {
      Nav.writeChars.value = null;
    } else {
      setState(_reload);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    if (queue.isEmpty) {
      return Screen(title: 'Yazılış', jp: '書', onProfile: () => Nav.profile(context), children: [
        Glass(
          radius: 30,
          padding: const EdgeInsets.all(22),
          child: Text('Şu an yazılacak kanji yok. Bugünkü derste yeni kanji öğrenince burada görünür.', style: S.text(t.ink, 15)),
        ),
      ]);
    }
    final (c, reason) = queue[idx];
    final k = Db.get(c)!;
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 900;
      return wide ? SafeArea(bottom: false, child: _wide(k, reason, t)) : _narrow(k, reason, t);
    });
  }

  Widget _info(Kanji k, WriteReason? reason, Kt t) {
    final words = Db.wordsFor(k.c);
    final w = words.where((x) => x.w != k.c).firstOrNull ?? words.firstOrNull;
    return Glass(
      radius: 30,
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(k.c, style: S.kanji(t.ink, 64).copyWith(height: 1.1)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k.meaning, style: S.title(t.ink, 21)),
              const SizedBox(height: 2),
              Text('N${k.lv} · ${k.st} çizgi', style: S.text(t.muted, 13)),
            ]),
          ),
          if (reason != null) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: t.accent, borderRadius: BorderRadius.circular(999)),
              child: Text(reason.title, style: S.text(Colors.white, 12, weight: FontWeight.w600)),
            ),
          ],
        ]),
        const SizedBox(height: 12),
        Readings(kanji: k, maxKun: 2, maxOn: 2),
        if (w != null) ...[
          const SizedBox(height: 12),
          Divider(height: 1, color: t.ink.withValues(alpha: 0.12)),
          Tap(
            onTap: () => Speech.say(w.r, context: context),
            label: '${w.w}, ${w.r}, ${w.tr}',
            radius: 8,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(children: [
                Text(w.w, style: S.kanji(t.ink, 19)),
                const SizedBox(width: 8),
                Expanded(child: Text('${w.r} · ${w.tr}', style: S.text(t.muted, 13))),
              ]),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _modeBar(Kt t) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Segments<WriteMode>(
          glass: true,
          value: mode,
          onChanged: (m) {
            setState(() {
              mode = m;
              if (m == WriteMode.watch) play++;
            });
            pad.clear();
            _recorded = false;
          },
          options: [for (final m in WriteMode.values) (m, m.label)],
        ),
      );

  Widget _toolbar(Kt t) {
    if (mode == WriteMode.watch) {
      return TintButton('Tekrar oynat', icon: Icons.play_arrow_rounded, onTap: () => setState(() => play++));
    }
    Widget tool(IconData icon, String label, VoidCallback onTap) => Tooltip(
          message: label,
          child: Tap(onTap: onTap, label: label, radius: 999, child: SizedBox(width: 48, height: 48, child: Icon(icon, size: 21, color: t.ink))),
        );
    Widget sep() => Container(width: 1, height: 28, margin: const EdgeInsets.symmetric(horizontal: 6), color: t.ink.withValues(alpha: 0.15));
    return Glass(
      stadium: true,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      child: SizedBox(
        height: 64,
        child: ListenableBuilder(
          listenable: pad,
          builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
            tool(Icons.undo, 'Geri al', pad.undo),
            tool(Icons.delete_outline, 'Temizle', () {
              pad.clear();
              _recorded = false;
            }),
            tool(Icons.lightbulb_outline, 'İpucu', pad.showHint),
            sep(),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 190),
              child: pad.miss != null
                  ? Text(pad.miss!, maxLines: 1, overflow: TextOverflow.ellipsis, style: S.text(t.p.bad, 13, weight: FontWeight.w500))
                  : PadStatus(pad: pad),
            ),
            sep(),
            TintButton(
              pad.complete ? (idx + 1 < queue.length ? 'Sonraki' : 'Bitir') : 'Geç',
              trailing: Icons.chevron_right,
              color: pad.complete ? t.accent : t.muted,
              onTap: _next,
            ),
          ]),
        ),
      ),
    );
  }

  Widget _tile(int i, Kt t) {
    final (c, r) = queue[i];
    final sel = i == idx;
    return Tap(
      onTap: () => _go(i),
      label: '$c${r == null ? '' : ', ${r.title}'}',
      selected: sel,
      radius: 18,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.quick),
        width: 68,
        height: 72,
        decoration: BoxDecoration(
          color: sel ? t.paper : t.sel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: sel ? t.accent : Colors.transparent, width: 2),
        ),
        child: Stack(children: [
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(c, style: S.kanji(t.ink, 27).copyWith(height: 1.15)),
              if (r != null) Text(r.title, maxLines: 1, style: S.text(t.muted, 11, weight: FontWeight.w500)),
            ]),
          ),
          if (done.contains(c)) Positioned(top: 4, right: 4, child: Icon(Icons.check_circle, size: 15, color: t.accent)),
        ]),
      ),
    );
  }

  Widget _wide(Kanji k, WriteReason? reason, Kt t) {
    return Column(children: [
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('Yazılış', style: S.title(t.ink, 20)),
        const SizedBox(width: 12),
        Text('${idx + 1} / ${queue.length}', style: S.mono(t.muted, size: 13)),
        const SizedBox(width: 12),
        SizedBox(width: 330, child: _modeBar(t)),
        const SizedBox(width: 12),
        IconGlassButton(icon: Icons.search, label: 'Dizin: kelime ara', size: 44, onTap: () => Navigator.of(context).push(route(const LookupScreen()))),
      ]),
      const SizedBox(height: 14),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 270, child: SingleChildScrollView(child: _info(k, reason, t))),
            const SizedBox(width: 18),
            Expanded(child: WritingPad(pad: pad, char: k.c, mode: mode, playKey: play, maxSide: 580)),
            const SizedBox(width: 18),
            if (queue.length > 1)
              Glass(
                radius: 30,
                padding: const EdgeInsets.all(12),
                child: SingleChildScrollView(child: Column(children: [for (var i = 0; i < queue.length; i++) Padding(padding: const EdgeInsets.only(bottom: 10), child: _tile(i, t))])),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      _toolbar(t),
      SizedBox(height: 18 + MediaQuery.paddingOf(context).bottom),
    ]);
  }

  Widget _narrow(Kanji k, WriteReason? reason, Kt t) {
    return Screen(
      title: 'Yazılış',
      jp: '書',
      maxWidth: 720,
      onProfile: () => Nav.profile(context),
      children: [
        _modeBar(t),
        Enter(key: ValueKey('info${k.c}'), from: const Offset(28, 0), child: _info(k, reason, t)),
        AspectRatio(aspectRatio: 1, child: WritingPad(pad: pad, char: k.c, mode: mode, playKey: play)),
        Center(child: FittedBox(fit: BoxFit.scaleDown, child: _toolbar(t))),
        if (queue.length > 1)
          Glass(
            radius: 30,
            child: SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(12),
                itemCount: queue.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => _tile(i, t),
              ),
            ),
          ),
      ],
    );
  }
}
