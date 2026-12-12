import 'package:flutter/material.dart';

import '../state.dart';
import '../svg_path.dart';
import '../theme.dart';

/// Ana ekrandaki "Kanji yolu": dağa tırmanan patika, N5 eteğinde N1 zirvede.
class MountainMap extends StatelessWidget {
  const MountainMap({super.key, required this.level, required this.progress});
  final int level;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Semantics(
      label: 'Seviye haritası: şu an N$level durağındasın',
      child: AspectRatio(aspectRatio: 358 / 230, child: CustomPaint(painter: _MapPainter(t, level, progress))),
    );
  }
}

const _stations = [
  (5, 64.0, 198.0, 72.0, 205.0),
  (4, 118.0, 166.0, 88.0, 152.0),
  (3, 150.0, 128.0, 120.0, 113.0),
  (2, 174.0, 92.0, 144.0, 77.0),
  (1, 190.0, 48.0, 198.0, 30.0),
];
const _segments = [
  'M64 198 C92 190 108 180 118 166',
  'M118 166 C128 152 158 146 150 128',
  'M150 128 C142 112 168 106 174 92',
  'M174 92 C180 78 186 62 190 48',
];

class _MapPainter extends CustomPainter {
  _MapPainter(this.t, this.level, this.progress);
  final Kt t;
  final int level;
  final double progress;

  Paint fill(Color c, [double a = 1]) => Paint()..color = c.withValues(alpha: a);
  Paint stroke(Color c, double w, [double a = 1]) => Paint()
    ..color = c.withValues(alpha: a)
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final p = t.p;
    canvas.save();
    canvas.scale(size.width / 358, size.height / 230);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 358, 230), fill(p.paper));
    for (final d in ['M12 22 C40 18 58 30 92 24', 'M118 12 C140 16 150 8 178 14', 'M226 30 C238 26 250 34 262 28', 'M30 70 C44 66 52 74 70 70']) {
      canvas.drawPath(parseSvgPath(d), stroke(p.line, 0.8));
    }
    canvas.drawCircle(const Offset(292, 56), 26, fill(t.accent, 0.88));
    canvas.drawPath(parseSvgPath('M236 80 q5 -5 10 0 q5 -5 10 0'), stroke(p.ink2, 1.3));
    canvas.drawPath(parseSvgPath('M258 94 q4 -4 8 0 q4 -4 8 0'), stroke(p.ink2, 1.3));
    canvas.drawPath(parseSvgPath('M0 150 L30 132 L58 142 L92 120 L126 138 L150 128 L150 230 L0 230 Z'), fill(p.surface2));
    canvas.drawPath(parseSvgPath('M230 140 L262 122 L296 136 L330 118 L358 130 L358 230 L230 230 Z'), fill(p.surface2));
    final fuji = parseSvgPath('M28 222 C96 176 150 78 182 44 L198 44 C230 78 284 176 352 222 Z');
    canvas.drawPath(
      fuji,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.sl, p.heat1, p.line], stops: const [0, 0.55, 1])
            .createShader(const Rect.fromLTWH(0, 44, 358, 178)),
    );
    canvas.drawPath(parseSvgPath('M182 44 L198 44 C205 52 212 60 220 70 L212 66 L205 74 L197 64 L189 74 L181 66 L170 72 C175 62 178 54 182 44 Z'), fill(p.paper));
    for (final r in [const Rect.fromLTWH(-10, 146, 150, 12), const Rect.fromLTWH(214, 118, 160, 11), const Rect.fromLTWH(250, 176, 120, 10)]) {
      canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.height / 2)), fill(p.paper, 0.86));
    }
    canvas.drawPath(parseSvgPath('M0 230 L0 202 C60 188 120 198 180 212 C240 226 300 220 358 206 L358 230 Z'), fill(p.ink2));
    // torii
    final torii = fill(t.accent);
    canvas.drawPath(parseSvgPath('M24 186 Q35 182 48 186 L48 189 L24 189 Z'), torii);
    canvas.drawRect(const Rect.fromLTWH(27, 191, 18, 2), torii);
    canvas.drawRect(const Rect.fromLTWH(29, 188, 2.6, 15), torii);
    canvas.drawRect(const Rect.fromLTWH(40.4, 188, 2.6, 15), torii);
    // patika
    final full = parseSvgPath('M64 198 C92 190 108 180 118 166 C128 152 158 146 150 128 C142 112 168 106 174 92 C180 78 186 62 190 48');
    for (final m in full.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 3), stroke(p.paper, 1.6));
      }
    }
    final idx = _stations.indexWhere((s) => s.$1 == level);
    for (var i = 0; i < _segments.length; i++) {
      final amount = i < idx ? 1.0 : (i == idx ? progress : 0.0);
      if (amount <= 0) continue;
      for (final m in parseSvgPath(_segments[i]).computeMetrics()) {
        canvas.drawPath(m.extractPath(0, m.length * amount), stroke(t.accent, 2.4));
      }
    }
    // duraklar
    for (var i = 0; i < _stations.length; i++) {
      final (lv, x, y, lx, ly) = _stations[i];
      final current = i == idx, passed = i < idx;
      if (current) {
        canvas.drawCircle(Offset(x, y), 11, fill(t.accent, 0.25));
        canvas.drawCircle(Offset(x, y), 6.5, fill(t.accent));
      } else {
        canvas.drawCircle(Offset(x, y), 5, fill(passed ? t.accent : p.paper));
        canvas.drawCircle(Offset(x, y), 5, stroke(passed ? t.accent : p.ink, 1.4));
      }
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(lx, ly, 24, 14), const Radius.circular(3)), fill(p.paper));
      final tp = TextPainter(
        text: TextSpan(text: 'N$lv', style: TextStyle(fontFamily: F.mono, fontWeight: FontWeight.w600, fontSize: 9, color: current ? t.accent : p.ink)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lx + 12 - tp.width / 2, ly + 7 - tp.height / 2));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.t.accent != t.accent || old.t.p != t.p || old.level != level || old.progress != progress;
}
