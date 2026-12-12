import 'dart:math';
import 'dart:ui';

/// SVG `d` yolunu Flutter `Path`'e çevirir (M L H V C S Q T Z; büyük/küçük harf).
Path parseSvgPath(String d) {
  final tokens = RegExp(r'[a-zA-Z]|-?\d*\.?\d+(?:e-?\d+)?').allMatches(d).map((m) => m.group(0)!).toList();
  final path = Path();
  var i = 0;
  var cmd = '';
  var cx = 0.0, cy = 0.0, sx = 0.0, sy = 0.0;
  double? lcx, lcy; // son kontrol noktası (S/T için)
  var lastWasCubic = false, lastWasQuad = false;
  double n() => double.parse(tokens[i++]);
  bool isCmd(String t) => RegExp(r'^[a-zA-Z]$').hasMatch(t);

  while (i < tokens.length) {
    if (isCmd(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    final ox = rel ? cx : 0.0, oy = rel ? cy : 0.0;
    switch (cmd.toLowerCase()) {
      case 'm':
        cx = ox + n();
        cy = oy + n();
        sx = cx;
        sy = cy;
        path.moveTo(cx, cy);
        cmd = rel ? 'l' : 'L';
        lastWasCubic = lastWasQuad = false;
      case 'l':
        cx = ox + n();
        cy = oy + n();
        path.lineTo(cx, cy);
        lastWasCubic = lastWasQuad = false;
      case 'h':
        cx = (rel ? cx : 0.0) + n();
        path.lineTo(cx, cy);
        lastWasCubic = lastWasQuad = false;
      case 'v':
        cy = (rel ? cy : 0.0) + n();
        path.lineTo(cx, cy);
        lastWasCubic = lastWasQuad = false;
      case 'c':
        final x1 = ox + n(), y1 = oy + n(), x2 = ox + n(), y2 = oy + n(), x = ox + n(), y = oy + n();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lcx = x2;
        lcy = y2;
        cx = x;
        cy = y;
        lastWasCubic = true;
        lastWasQuad = false;
      case 's':
        final x1 = lastWasCubic ? 2 * cx - lcx! : cx;
        final y1 = lastWasCubic ? 2 * cy - lcy! : cy;
        final x2 = ox + n(), y2 = oy + n(), x = ox + n(), y = oy + n();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lcx = x2;
        lcy = y2;
        cx = x;
        cy = y;
        lastWasCubic = true;
        lastWasQuad = false;
      case 'q':
        final x1 = ox + n(), y1 = oy + n(), x = ox + n(), y = oy + n();
        path.quadraticBezierTo(x1, y1, x, y);
        lcx = x1;
        lcy = y1;
        cx = x;
        cy = y;
        lastWasQuad = true;
        lastWasCubic = false;
      case 't':
        final x1 = lastWasQuad ? 2 * cx - lcx! : cx;
        final y1 = lastWasQuad ? 2 * cy - lcy! : cy;
        final x = ox + n(), y = oy + n();
        path.quadraticBezierTo(x1, y1, x, y);
        lcx = x1;
        lcy = y1;
        cx = x;
        cy = y;
        lastWasQuad = true;
        lastWasCubic = false;
      case 'z':
        path.close();
        cx = sx;
        cy = sy;
        lastWasCubic = lastWasQuad = false;
      default:
        i++;
    }
  }
  return path;
}

/// Yolu yay uzunluğuna göre eşit aralıklı `count` noktaya örnekler.
List<Offset> samplePathPoints(Path path, [int count = 24]) {
  final metrics = path.computeMetrics().toList();
  if (metrics.isEmpty) return List.filled(count, Offset.zero);
  final total = metrics.fold<double>(0, (a, m) => a + m.length);
  final out = <Offset>[];
  for (var k = 0; k < count; k++) {
    var target = total * k / (count - 1);
    for (final m in metrics) {
      if (target <= m.length || identical(m, metrics.last)) {
        final t = m.getTangentForOffset(min(target, m.length));
        out.add(t?.position ?? Offset.zero);
        break;
      }
      target -= m.length;
    }
  }
  return out;
}

/// Serbest çizilmiş noktaları eşit aralıklı yeniden örnekler.
List<Offset> resamplePoints(List<Offset> pts, [int count = 24]) {
  if (pts.length < 2) return List.filled(count, pts.isEmpty ? Offset.zero : pts.first);
  final p = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (final o in pts.skip(1)) {
    p.lineTo(o.dx, o.dy);
  }
  return samplePathPoints(p, count);
}

enum StrokeIssue { none, direction, position, shape }

/// Kullanıcının çizgisini beklenen KanjiVG çizgisiyle karşılaştırır (109×109 koordinatında).
StrokeIssue judgeStroke(List<Offset> user, Path expected) {
  if (user.length < 2) return StrokeIssue.shape;
  final exp = samplePathPoints(expected);
  final got = resamplePoints(user);
  double d(Offset a, Offset b) => (a - b).distance;
  final startOk = d(got.first, exp.first) < 26;
  final endOk = d(got.last, exp.last) < 26;
  final reversed = d(got.first, exp.last) < 20 && d(got.last, exp.first) < 20;
  if (reversed && !(startOk && endOk)) return StrokeIssue.direction;
  if (!startOk || !endOk) return StrokeIssue.position;
  var mean = 0.0;
  for (var k = 0; k < exp.length; k++) {
    mean += d(got[k], exp[k]);
  }
  mean /= exp.length;
  return mean > 17 ? StrokeIssue.shape : StrokeIssue.none;
}
