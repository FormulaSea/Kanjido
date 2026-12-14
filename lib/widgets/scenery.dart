import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Arka plan seçenekleri (iOS ile aynı).
class BackdropInfo {
  const BackdropInfo(this.id, this.name, this.jp);
  final String id, name, jp;
}

const backdrops = [
  BackdropInfo('mountain', 'Fuji', '富士'),
  BackdropInfo('sea', 'Deniz', '海'),
  BackdropInfo('bamboo', 'Bambu', '竹林'),
  BackdropInfo('sakura', 'Sakura', '桜'),
  BackdropInfo('torii', 'Torii', '鳥居'),
  BackdropInfo('plain', 'Sade', '無地'),
];

/// Gökyüzü, dağlar, Kanji Yolu ya da seçilen diğer arka plan.
class Scenery extends StatelessWidget {
  const Scenery({super.key, required this.t, this.style = 'mountain', this.showPath = false, this.progress = 0, this.level = 5});
  final Kt t;
  final String style;
  final bool showPath;
  final double progress;
  final int level;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(painter: _SceneryPainter(t.p, t.accent, style, showPath, progress, level), size: Size.infinite),
        ),
      );
}

/// Tekrarlanabilir sözde rastgele sayılar.
class _Rng {
  _Rng(this.s);
  int s;
  double next() {
    s = (s * 1103515245 + 12345) & 0x7fffffff;
    return (s % 10000) / 10000;
  }

  double range(double a, double b) => a + (b - a) * next();
}

class _SceneryPainter extends CustomPainter {
  _SceneryPainter(this.p, this.accent, this.style, this.showPath, this.progress, this.level);
  final Palette p;
  final Color accent;
  final String style;
  final bool showPath;
  final double progress;
  final int level;

  Scene get c => p.sc;
  static const _pink = Color(0xFFF2B5C4);
  static const _pinkDeep = Color(0xFFE38AA2);

  Paint _fill(Color color) => Paint()..color = color;

  void _sky(Canvas canvas, Size size, double until) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.sky1, c.sky2]).createShader(Rect.fromLTWH(0, 0, size.width, size.height * until)),
    );
  }

  void _sun(Canvas canvas, Offset o, double r) {
    final g = r * 3;
    canvas.drawCircle(o, g, Paint()..shader = RadialGradient(colors: [c.sun.withValues(alpha: 0.5), c.sun.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: g)));
    canvas.drawCircle(o, r, _fill(c.sun));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.clipRect(Offset.zero & size);
    switch (style) {
      case 'sea':
        _sea(canvas, size);
      case 'bamboo':
        _bamboo(canvas, size);
      case 'sakura':
        _sakura(canvas, size);
      case 'torii':
        _torii(canvas, size);
      case 'plain':
        _plain(canvas, size);
      default:
        _mountain(canvas, size);
    }
  }

  // ---------- Fuji ve Kanji Yolu ----------
  void _mountain(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final base = h * 0.68;
    final rise = min(h * 0.38, 330.0);
    final top = base - rise;
    final fx = w * 0.66;
    _sky(canvas, size, 0.75);
    final sc = Offset(w * 0.86, top + 30);
    canvas.drawCircle(sc, 170, Paint()..shader = RadialGradient(colors: [c.sun.withValues(alpha: 0.5), c.sun.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: sc, radius: 170)));
    canvas.drawCircle(sc, 54, _fill(c.sun));

    void hills(double y, double amp, Color color, int phase) {
      final path = Path()..moveTo(0, y);
      const n = 6;
      for (var i = 0; i < n; i++) {
        final x0 = w * i / n, x1 = w * (i + 1) / n;
        final dir = (i + phase) % 2 == 0 ? -1.0 : 1.0;
        path.quadraticBezierTo((x0 + x1) / 2, y + dir * amp, x1, y + dir * amp * 0.25);
      }
      path
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(path, _fill(color));
    }

    hills(base - 30, 46, c.m1, 0);
    final fuji = Path()
      ..moveTo(fx - rise * 1.15, base + 70)
      ..lineTo(fx - rise * 0.2, top + 10)
      ..quadraticBezierTo(fx, top - 14, fx + rise * 0.2, top + 10)
      ..lineTo(fx + rise * 1.25, base + 70)
      ..close();
    canvas.drawPath(fuji, _fill(c.m2));
    final r = rise * 0.2;
    final snow = Path()
      ..moveTo(fx - r, top + 10)
      ..quadraticBezierTo(fx, top - 14, fx + r, top + 10)
      ..lineTo(fx + r * 1.5, top + 52)
      ..lineTo(fx + r * 0.95, top + 40)
      ..lineTo(fx + r * 0.5, top + 62)
      ..lineTo(fx, top + 42)
      ..lineTo(fx - r * 0.45, top + 64)
      ..lineTo(fx - r * 0.9, top + 44)
      ..lineTo(fx - r * 1.5, top + 54)
      ..close();
    canvas.drawPath(snow, _fill(c.snow));
    canvas.drawRect(
      Rect.fromLTWH(0, base - 40, w, 120),
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.sky2.withValues(alpha: 0), c.sky2.withValues(alpha: 0.85)]).createShader(Rect.fromLTWH(0, base - 40, w, 120)),
    );
    hills(base + 80, 34, c.m3.withValues(alpha: 0.55), 1);
    hills(base + 160, 30, c.m3, 0);

    if (!showPath) return;
    final stations = [
      Offset(fx - rise * 0.5, base + 95),
      Offset(fx - rise * 0.13, base + 20),
      Offset(fx + rise * 0.06, base - rise * 0.32),
      Offset(fx + 8, top + 44),
      Offset(fx, top + 6),
    ];
    final road = Path();
    var prev = Offset(fx - rise * 0.85, h - 20);
    road.moveTo(prev.dx, prev.dy);
    for (final s in stations) {
      road.quadraticBezierTo(prev.dx + (s.dx - prev.dx) * 0.15, s.dy + (prev.dy - s.dy) * 0.2, s.dx, s.dy);
      prev = s;
    }
    final metric = road.computeMetrics().first;
    for (var d = 0.0; d < metric.length; d += 11) {
      canvas.drawPath(metric.extractPath(d, d + 2), Paint()
        ..color = c.snow.withValues(alpha: 0.9)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke);
    }
    final reached = 5 - level;
    final frac = min(1.0, (0.22 + 0.78 * (reached + progress) / 5) * 0.999);
    canvas.drawPath(metric.extractPath(0, metric.length * frac), Paint()
      ..color = accent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke);
    for (var i = 0; i < stations.length; i++) {
      final s = stations[i];
      final here = i == reached;
      final rr = here ? 9.0 : 6.0;
      canvas.drawCircle(s, rr, _fill(i <= reached ? accent : c.snow));
      if (here) {
        canvas.drawCircle(s, 16, Paint()
          ..color = accent.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
      } else if (i > reached) {
        canvas.drawCircle(s, rr, Paint()
          ..color = c.m3
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
      }
    }
  }

  // ---------- Deniz: ufukta güneş, seigaiha dalgaları ----------
  void _sea(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final horizon = h * 0.56;
    _sky(canvas, size, 0.56);
    _sun(canvas, Offset(w * 0.28, horizon - 40), 58);
    final isl = Path()
      ..moveTo(w * 0.55, horizon)
      ..quadraticBezierTo(w * 0.64, horizon - 70, w * 0.78, horizon)
      ..quadraticBezierTo(w * 0.86, horizon - 36, w * 0.95, horizon)
      ..close();
    canvas.drawPath(isl, _fill(c.m2.withValues(alpha: 0.8)));
    final seaRect = Rect.fromLTWH(0, horizon, w, h - horizon);
    canvas.drawRect(seaRect, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.m1, c.m3]).createShader(seaRect));
    final rng = _Rng(7);
    for (var i = 0; i < 9; i++) {
      final y = horizon + 10 + i * 14;
      final half = 60 - i * 5 + rng.range(-8, 8);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.28 - half, y, half * 2, 4), const Radius.circular(2)), _fill(c.sun.withValues(alpha: max(0.0, 0.45 - i * 0.04))));
    }
    final r = max(34.0, w / 22);
    final startY = horizon + (h - horizon) * 0.42;
    var row = 0;
    var y = startY;
    while (y < h + r) {
      final off = row.isEven ? 0.0 : r;
      final depth = min(1.0, (y - startY) / max(h - startY, 1));
      for (var x = -r + off; x < w + r; x += r * 2) {
        for (var k = 0; k < 4; k++) {
          final rr = r * (1 - k * 0.22);
          final rect = Rect.fromCircle(center: Offset(x, y), radius: rr);
          if (k == 0) canvas.drawArc(rect, pi, pi, true, _fill(c.m3.withValues(alpha: 0.55 + 0.45 * depth)));
          canvas.drawArc(rect, pi, pi, false, Paint()
            ..color = c.snow.withValues(alpha: 0.35 + 0.25 * depth)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
        }
      }
      y += r * 0.55;
      row++;
    }
  }

  // ---------- Bambu ormanı ----------
  void _bamboo(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    _sky(canvas, size, 1);
    for (var i = 0; i < 3; i++) {
      final x = w * (0.35 + i * 0.18);
      final beam = Path()
        ..moveTo(x, 0)
        ..lineTo(x + 60, 0)
        ..lineTo(x - 120, h)
        ..lineTo(x - 260, h)
        ..close();
      canvas.drawPath(beam, _fill(c.snow.withValues(alpha: 0.10)));
    }
    final rng = _Rng(42);
    final layers = [(c.m1, 12.0, 12), (c.m2, 22.0, 9), (c.m3, 36.0, 6)];
    for (var li = 0; li < layers.length; li++) {
      final (color, width, count) = layers[li];
      for (var n = 0; n < count; n++) {
        final x = rng.range(-20, w + 20);
        final sw = width * rng.range(0.8, 1.25);
        final lean = rng.range(-30, 30);
        canvas.drawLine(Offset(x, h + 10), Offset(x + lean, -10), Paint()
          ..color = color
          ..strokeWidth = sw);
        var ny = h - rng.range(40, 120);
        while (ny > 0) {
          final tt = 1 - (ny + 10) / (h + 20);
          final nx = x + lean * tt;
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(nx - sw * 0.62, ny - 2, sw * 1.24, 4), const Radius.circular(2)), _fill(c.m3.withValues(alpha: li == 2 ? 1 : 0.55)));
          canvas.drawRect(Rect.fromLTWH(nx - sw * 0.5, ny + 2, sw, 2), _fill(c.snow.withValues(alpha: 0.18)));
          ny -= rng.range(110, 170);
        }
        final leaves = li == 2 ? 7 : 4;
        for (var k = 0; k < leaves; k++) {
          final ly = rng.range(h * 0.02, h * 0.45);
          final tt = 1 - (ly + 10) / (h + 20);
          canvas.save();
          canvas.translate(x + lean * tt, ly);
          canvas.rotate(rng.range(-160, -20) * pi / 180);
          final len = width * rng.range(1.6, 2.6);
          canvas.drawOval(Rect.fromLTWH(0, -len * 0.14, len, len * 0.28), _fill(color.withValues(alpha: 0.9)));
          canvas.restore();
        }
      }
      final mist = Rect.fromLTWH(0, h * 0.55, w, h * 0.45);
      canvas.drawRect(mist, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.sky2.withValues(alpha: 0), c.sky2.withValues(alpha: li == 2 ? 0.15 : 0.45)]).createShader(mist));
    }
  }

  // ---------- Sakura dalları ----------
  void _sakura(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    _sky(canvas, size, 0.75);
    _sun(canvas, Offset(w * 0.78, h * 0.3), 50);
    final hill = Path()
      ..moveTo(0, h * 0.82)
      ..quadraticBezierTo(w * 0.25, h * 0.7, w * 0.5, h * 0.8)
      ..quadraticBezierTo(w * 0.78, h * 0.88, w, h * 0.78)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill, _fill(c.m1));
    final hill2 = Path()
      ..moveTo(0, h * 0.92)
      ..quadraticBezierTo(w * 0.6, h * 0.82, w, h * 0.9)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill2, _fill(c.m3));

    final rng = _Rng(11);
    final tips = <Offset>[];
    void branch(Offset from, double angle, double len, double width, int depth) {
      final a = angle * pi / 180;
      final to = Offset(from.dx + cos(a) * len, from.dy + sin(a) * len);
      final b = Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo((from.dx + to.dx) / 2 + rng.range(-30, 30), (from.dy + to.dy) / 2 + rng.range(-30, 30), to.dx, to.dy);
      canvas.drawPath(b, Paint()
        ..color = c.m3
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round);
      tips.add(to);
      if (depth > 0) {
        branch(to, angle + rng.range(-40, -12), len * 0.68, width * 0.62, depth - 1);
        branch(to, angle + rng.range(12, 40), len * 0.62, width * 0.6, depth - 1);
      }
    }

    final scale = min(w, h);
    branch(Offset(-20, h * 0.05), 22, scale * 0.42, 22, 3);
    branch(Offset(w + 20, h * 0.12), 160, scale * 0.3, 16, 2);
    void blossom(Offset o, double r) {
      for (var k = 0; k < 5; k++) {
        final a = k * 72 * pi / 180;
        canvas.drawCircle(Offset(o.dx + cos(a) * r * 0.55, o.dy + sin(a) * r * 0.55), r * 0.5, _fill(_pink.withValues(alpha: 0.95)));
      }
      canvas.drawCircle(o, r * 0.25, _fill(_pinkDeep));
    }

    for (final tip in tips) {
      for (var k = 0; k < 5; k++) {
        blossom(Offset(tip.dx + rng.range(-34, 34), tip.dy + rng.range(-26, 26)), rng.range(9, 16));
      }
    }
    for (var k = 0; k < 38; k++) {
      canvas.save();
      canvas.translate(rng.range(0, w), rng.range(h * 0.1, h * 0.9));
      canvas.rotate(rng.range(0, 360) * pi / 180);
      final s = rng.range(6, 11);
      canvas.drawOval(Rect.fromLTWH(0, 0, s, s * 0.6), _fill(_pink.withValues(alpha: 0.8)));
      canvas.restore();
    }
  }

  // ---------- Torii (Miyajima) ----------
  void _torii(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final water = h * 0.64;
    _sky(canvas, size, 0.64);
    _sun(canvas, Offset(w * 0.66, water - h * 0.2), 70);
    final m = Path()
      ..moveTo(0, water)
      ..quadraticBezierTo(w * 0.18, water - 110, w * 0.4, water)
      ..quadraticBezierTo(w * 0.75, water - 60, w, water)
      ..close();
    canvas.drawPath(m, _fill(c.m2.withValues(alpha: 0.75)));
    final waterRect = Rect.fromLTWH(0, water, w, h - water);
    canvas.drawRect(waterRect, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.m1, c.m3]).createShader(waterRect));

    final cx = w * 0.66;
    final tw = min(w * 0.42, 460.0);
    final th = tw * 0.86;
    const dark = Color(0xFF2A2522);
    void gate(Paint Function(Color) paintFor) {
      final top = water - th;
      final kasagi = Path()
        ..moveTo(cx - tw * 0.62, top - tw * 0.05)
        ..quadraticBezierTo(cx, top + tw * 0.04, cx + tw * 0.62, top - tw * 0.05)
        ..lineTo(cx + tw * 0.55, top + tw * 0.06)
        ..quadraticBezierTo(cx, top + tw * 0.12, cx - tw * 0.55, top + tw * 0.06)
        ..close();
      canvas.drawPath(kasagi, paintFor(dark));
      canvas.drawRect(Rect.fromLTWH(cx - tw * 0.52, top + tw * 0.06, tw * 1.04, tw * 0.05), paintFor(accent));
      canvas.drawRect(Rect.fromLTWH(cx - tw * 0.5, top + tw * 0.2, tw, tw * 0.05), paintFor(accent));
      canvas.drawRect(Rect.fromLTWH(cx - tw * 0.03, top + tw * 0.11, tw * 0.06, tw * 0.09), paintFor(accent));
      for (final sx in [-1.0, 1.0]) {
        final x = cx + sx * tw * 0.33;
        final pillar = Path()
          ..moveTo(x - tw * 0.035, top + tw * 0.1)
          ..lineTo(x + tw * 0.035, top + tw * 0.1)
          ..lineTo(x + tw * 0.045 * sx + tw * 0.04, water)
          ..lineTo(x + tw * 0.045 * sx - tw * 0.04, water)
          ..close();
        canvas.drawPath(pillar, paintFor(accent));
        canvas.drawRect(Rect.fromLTWH(x + tw * 0.045 * sx - tw * 0.05, water - tw * 0.05, tw * 0.1, tw * 0.05), paintFor(dark));
      }
    }

    gate((col) => _fill(col));
    // yansıma
    canvas.save();
    canvas.clipRect(waterRect);
    canvas.translate(0, water * 2);
    canvas.scale(1, -1);
    gate((col) => _fill(col.withValues(alpha: 0.28)));
    canvas.restore();
    final rng = _Rng(3);
    for (var i = 0; i < 26; i++) {
      final y = water + 8 + i * (h - water) / 26;
      final x = rng.range(-40, w);
      final len = rng.range(40, 180);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, len, 2.5), const Radius.circular(1.25)), _fill(c.snow.withValues(alpha: 0.35)));
    }
  }

  // ---------- Sade ----------
  void _plain(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.bg, c.sky2]).createShader(Offset.zero & size));
    final r = min(w, h) * 0.34;
    final o = Offset(w * 0.82, h * 0.78);
    canvas.drawArc(Rect.fromCircle(center: o, radius: r), -70 * pi / 180, 320 * pi / 180, false, Paint()
      ..color = accent.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.16
      ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_SceneryPainter o) =>
      o.p != p || o.accent != accent || o.style != style || o.showPath != showPath || o.progress != progress || o.level != level;
}
