import 'dart:math';

import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../svg_path.dart';
import '../theme.dart';

/// KanjiVG çizgileriyle kanji; numara, kılavuz, ensō ve yazılış animasyonu destekler.
class KanjiStrokes extends StatefulWidget {
  const KanjiStrokes({
    super.key,
    required this.char,
    required this.size,
    this.numbers = false,
    this.guides = false,
    this.enso = false,
    this.upto,
    this.playKey = 0,
    this.strokeWidth = 4.4,
  });
  final String char;
  final double size;
  final bool numbers, guides, enso;
  final int? upto;
  final int playKey;
  final double strokeWidth;

  @override
  State<KanjiStrokes> createState() => _KanjiStrokesState();
}

class _KanjiStrokesState extends State<KanjiStrokes> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, value: 1);
  List<Path> _paths = const [];
  String? _char;

  void _parse() {
    if (_char == widget.char) return;
    _char = widget.char;
    _paths = (Db.strokes(widget.char)?.paths ?? const []).map(parseSvgPath).toList();
  }

  @override
  void didUpdateWidget(KanjiStrokes old) {
    super.didUpdateWidget(old);
    if (old.playKey != widget.playKey && widget.playKey > 0) _play();
  }

  void _play() {
    _parse();
    _anim.duration = Duration(milliseconds: 650 * max(1, _paths.length));
    _anim.forward(from: 0);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    _parse();
    final data = Db.strokes(widget.char);
    if (data == null) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: Center(child: Text(widget.char, style: S.kanji(t.p.ink, widget.size * 0.7))),
      );
    }
    return Semantics(
      label: '${widget.char}, ${data.paths.length} çizgi',
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, _) => CustomPaint(
          size: Size.square(widget.size),
          painter: _StrokesPainter(
            paths: _paths,
            numbers: widget.numbers ? data.numbers : const [],
            guides: widget.guides,
            enso: widget.enso,
            upto: widget.upto,
            progress: _anim.value,
            strokeWidth: widget.strokeWidth,
            ink: t.p.ink,
            accent: t.accent,
            line: t.p.line,
          ),
        ),
      ),
    );
  }
}

class _StrokesPainter extends CustomPainter {
  _StrokesPainter({
    required this.paths,
    required this.numbers,
    required this.guides,
    required this.enso,
    required this.upto,
    required this.progress,
    required this.strokeWidth,
    required this.ink,
    required this.accent,
    required this.line,
  });
  final List<Path> paths;
  final List<(double, double)> numbers;
  final bool guides, enso;
  final int? upto;
  final double progress, strokeWidth;
  final Color ink, accent, line;

  @override
  void paint(Canvas canvas, Size size) {
    if (guides) {
      final p = Paint()
        ..color = line
        ..strokeWidth = 1;
      for (var y = 0.0; y < size.height; y += 8) {
        canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, y + 4), p);
      }
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, size.height / 2), Offset(x + 4, size.height / 2), p);
      }
    }
    final s = size.width / 109;
    canvas.save();
    canvas.scale(s);
    if (enso) {
      final rect = Rect.fromCircle(center: const Offset(54.5, 57), radius: 39);
      canvas.drawArc(rect, -1.05, 5.9, false, Paint()
        ..color = ink.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round);
      canvas.drawArc(Rect.fromCircle(center: const Offset(54.5, 57), radius: 34), -0.95, 5.7, false, Paint()
        ..color = ink.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4);
    }
    final n = upto ?? paths.length;
    final animating = progress < 1;
    final perStroke = paths.isEmpty ? 1.0 : 1.0 / paths.length;
    for (var i = 0; i < min(n, paths.length); i++) {
      final paint = Paint()
        ..color = (upto != null && i == n - 1) ? accent : ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (!animating) {
        canvas.drawPath(paths[i], paint);
        continue;
      }
      final local = ((progress - i * perStroke) / perStroke).clamp(0.0, 1.0).toDouble();
      if (local <= 0) continue;
      for (final m in paths[i].computeMetrics()) {
        canvas.drawPath(m.extractPath(0, m.length * local), paint);
      }
    }
    if (numbers.isNotEmpty && !animating) {
      for (var i = 0; i < min(n, numbers.length); i++) {
        final tp = TextPainter(
          text: TextSpan(text: '${i + 1}', style: TextStyle(fontFamily: F.mono, fontWeight: FontWeight.w600, fontSize: 8, color: accent)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(numbers[i].$1, numbers[i].$2 - 7.5));
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StrokesPainter old) => true;
}
