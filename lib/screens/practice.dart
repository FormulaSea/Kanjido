import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../svg_path.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kanji_strokes.dart';

enum WriteMode { watch, guided, free }

/// Parmakla yazma alanı. Her çizgi sırası, yönü ve biçimiyle KanjiVG'ye göre kontrol edilir.
class WritingPad extends StatefulWidget {
  const WritingPad({super.key, required this.char, this.mode = WriteMode.guided, this.onComplete, this.size});
  final String char;
  final WriteMode mode;
  final ValueChanged<int>? onComplete; // hata sayısı
  final double? size;

  @override
  State<WritingPad> createState() => WritingPadState();
}

class WritingPadState extends State<WritingPad> {
  final _done = <List<Offset>>[];
  List<Offset> _live = [];
  List<Offset>? _miss;
  String? _missReason;
  bool _hint = false;
  int _mistakes = 0;
  List<Path> _paths = const [];

  bool get complete => _paths.isNotEmpty && _done.length >= _paths.length;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(WritingPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.char != widget.char) {
      _load();
      _clear();
    }
  }

  void _load() => _paths = (Db.strokes(widget.char)?.paths ?? const []).map(parseSvgPath).toList();

  void _clear() {
    _done.clear();
    _live = [];
    _miss = null;
    _hint = false;
    _mistakes = 0;
  }

  void reset() => setState(_clear);

  void undo() => setState(() {
        if (_done.isNotEmpty) _done.removeLast();
        _miss = null;
      });

  void showHint() => setState(() => _hint = true);

  void _end() {
    final pts = _live;
    setState(() => _live = []);
    if (complete || pts.length < 2) return;
    final issue = judgeStroke(pts, _paths[_done.length]);
    if (issue == StrokeIssue.none) {
      setState(() {
        _done.add(pts);
        _miss = null;
        _hint = false;
      });
      if (complete) widget.onComplete?.call(_mistakes);
    } else {
      setState(() {
        _mistakes++;
        _miss = pts;
        _missReason = switch (issue) {
          StrokeIssue.direction => 'Yön ters',
          StrokeIssue.position => 'Başlangıç ya da bitiş yeri farklı',
          _ => 'Biçim farklı',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final double size = widget.size ?? (MediaQuery.of(context).size.width - 60).clamp(200.0, 380.0).toDouble();
    final scale = 109 / size;
    final total = _paths.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: t.p.paper, border: Border.all(color: t.p.line2), borderRadius: BorderRadius.circular(10)),
          clipBehavior: Clip.antiAlias,
          child: widget.mode == WriteMode.watch
              ? const SizedBox()
              : Semantics(
                  label: 'Yazma alanı. $total çizgiden ${_done.length} yazıldı',
                  child: RawGestureDetector(
                    // Kaydırılabilir sayfanın içinde bile çizgiyi hemen yakala.
                    gestures: {
                      _ImmediatePan: GestureRecognizerFactoryWithHandlers<_ImmediatePan>(
                        () => _ImmediatePan(),
                        (r) => r
                          ..dragStartBehavior = DragStartBehavior.down
                          ..onStart = (d) {
                            setState(() => _live = [d.localPosition * scale]);
                          }
                          ..onUpdate = (d) {
                            setState(() => _live = [..._live, d.localPosition * scale]);
                          }
                          ..onEnd = (_) {
                            _end();
                          },
                      ),
                    },
                    child: CustomPaint(
                      size: Size.square(size),
                      painter: _PadPainter(
                        paths: _paths,
                        done: _done,
                        live: _live,
                        miss: _miss,
                        guided: widget.mode == WriteMode.guided,
                        hint: _hint,
                        t: t,
                      ),
                    ),
                  ),
                ),
        ),
      ),
      const SizedBox(height: 14),
      Row(children: [
        Flexible(
          child: Wrap(spacing: 4, runSpacing: 4, children: [
            for (var i = 0; i < total; i++)
              Container(
                width: total > 12 ? 10 : 18,
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: i < _done.length ? t.p.ink : (i == _done.length ? t.accent : t.p.line),
                ),
              ),
          ]),
        ),
        const SizedBox(width: 10),
        if (_miss != null) Text(_missReason ?? '', style: S.meta(t.p.bad)) else if (complete) Text('Tamam', style: S.meta(t.p.ok)),
      ]),
    ]);
  }
}

class _ImmediatePan extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _PadPainter extends CustomPainter {
  _PadPainter({required this.paths, required this.done, required this.live, required this.miss, required this.guided, required this.hint, required this.t});
  final List<Path> paths;
  final List<List<Offset>> done;
  final List<Offset> live;
  final List<Offset>? miss;
  final bool guided, hint;
  final Kt t;

  Path _poly(List<Offset> pts) {
    final p = Path();
    if (pts.isEmpty) return p;
    p.moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    return p;
  }

  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final guide = Paint()
      ..color = t.p.line
      ..strokeWidth = 1;
    for (var y = 0.0; y < size.height; y += 8) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, y + 4), guide);
    }
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, size.height / 2), Offset(x + 4, size.height / 2), guide);
    }
    canvas.save();
    canvas.scale(size.width / 109);
    if (guided) {
      for (final p in paths) {
        canvas.drawPath(p, _stroke(t.p.surface2, 6));
      }
    }
    for (final pts in done) {
      canvas.drawPath(_poly(pts), _stroke(t.p.ink, 4.6));
    }
    final next = done.length < paths.length ? paths[done.length] : null;
    if (next != null && (guided || hint)) {
      if (hint) {
        canvas.drawPath(next, _stroke(t.accent, 2.2));
      } else {
        for (final m in next.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 5) {
            canvas.drawPath(m.extractPath(d, d + 2.5), _stroke(t.accent, 1));
          }
        }
      }
      final start = next.computeMetrics().firstOrNull?.getTangentForOffset(0)?.position;
      if (start != null) canvas.drawCircle(start, 2.4, Paint()..color = t.accent);
    }
    if (miss != null) canvas.drawPath(_poly(miss!), _stroke(t.p.bad.withValues(alpha: 0.6), 4));
    if (live.isNotEmpty) canvas.drawPath(_poly(live), _stroke(t.p.ink, 4.6));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PadPainter old) => true;
}

/// Yazılış sekmesi / tek kanji yazma sayfası.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key, this.chars, this.standalone = false});
  final List<String>? chars;
  final bool standalone;
  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final _pad = GlobalKey<WritingPadState>();
  WriteMode _mode = WriteMode.guided;
  int _idx = 0;
  int _play = 0;
  bool _complete = false;
  List<String> _queue = const [];
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final app = AppScope.read(context);
    final today = dayKey(DateTime.now());
    final s = app.session;
    _queue = widget.chars ??
        ((s != null && s.date == today && s.kanji.isNotEmpty)
            ? s.kanji
            : Db.ofLevel(app.level).where((k) => app.status(k.c) != KanjiStatus.learned && Db.strokes(k.c) != null).take(6).map((k) => k.c).toList());
    if (_queue.isEmpty) _queue = ['日'];
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final char = _queue[_idx.clamp(0, _queue.length - 1).toInt()];
    final k = Db.get(char);
    final last = _idx >= _queue.length - 1;
    return KPage(
      header: widget.standalone ? const SubHeader(title: 'Yazılış') : const AppHeader(),
      children: [
        PageTitle(
          over: _queue.length > 1 ? 'Bu set · ${_idx + 1} / ${_queue.length}' : null,
          title: 'Yazılış',
          right: Text.rich(TextSpan(children: [
            TextSpan(text: char, style: S.kanji(t.p.ink, 18)),
            if (k != null) TextSpan(text: ' · ${k.shortMeaning} · ${k.st} çizgi', style: S.mono(t.p.muted)),
          ])),
        ),
        const SizedBox(height: 14),
        Segmented<WriteMode>(
          value: _mode,
          onChanged: (m) => setState(() {
            _mode = m;
            _complete = false;
            if (m == WriteMode.watch) _play++;
          }),
          options: const [(WriteMode.watch, 'İzle'), (WriteMode.guided, 'Kılavuzlu'), (WriteMode.free, 'Serbest')],
        ),
        const SizedBox(height: 14),
        if (_mode == WriteMode.watch)
          Center(
            child: Container(
              decoration: BoxDecoration(color: t.p.paper, border: Border.all(color: t.p.line2), borderRadius: BorderRadius.circular(10)),
              child: KanjiStrokes(char: char, size: (MediaQuery.of(context).size.width - 62).clamp(200.0, 378.0).toDouble(), guides: true, numbers: true, playKey: _play, strokeWidth: 5),
            ),
          )
        else
          WritingPad(
            key: _pad,
            char: char,
            mode: _mode,
            onComplete: (_) {
              app.touchDay();
              setState(() => _complete = true);
            },
          ),
        const SizedBox(height: 14),
        if (_mode == WriteMode.watch)
          Btn('Tekrar oynat', icon: Icons.play_arrow_rounded, onTap: () => setState(() => _play++))
        else
          Row(children: [
            Btn('Geri al', kind: BtnKind.outline, icon: Icons.undo, onTap: () => _pad.currentState?.undo()),
            const SizedBox(width: 8),
            Btn('Temizle', kind: BtnKind.outline, onTap: () {
              _pad.currentState?.reset();
              setState(() => _complete = false);
            }),
            const SizedBox(width: 8),
            Expanded(
              child: Btn(
                _complete ? (last ? 'Bitir' : 'Sonraki kanji') : 'İpucu',
                expand: true,
                onTap: _complete
                    ? () {
                        if (last) {
                          if (widget.standalone) Navigator.of(context).maybePop();
                          setState(() {
                            _idx = 0;
                            _complete = false;
                          });
                        } else {
                          setState(() {
                            _idx++;
                            _complete = false;
                          });
                        }
                      }
                    : () => _pad.currentState?.showHint(),
              ),
            ),
          ]),
        if (_queue.length > 1)
          Container(
            margin: const EdgeInsets.only(top: 18),
            padding: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: t.p.line))),
            child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text('Set', style: S.label(t.p.muted)),
              for (var i = 0; i < _queue.length; i++)
                InkWell(
                  onTap: () => setState(() {
                    _idx = i;
                    _complete = false;
                  }),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.p.paper,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: i == _idx ? t.p.ink : t.p.line, width: i == _idx ? 1.5 : 1),
                    ),
                    child: Text(_queue[i], style: S.kanji(t.p.ink, 22).copyWith(height: 1.2)),
                  ),
                ),
            ]),
          ),
      ],
    );
  }
}
