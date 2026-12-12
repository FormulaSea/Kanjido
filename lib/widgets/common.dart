import 'package:flutter/material.dart';

import '../screens/profile.dart';
import '../state.dart';
import '../theme.dart';
import 'avatar.dart';

/// Tablet / geniş ekran.
bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 720;

/// Tek zeminli sayfa iskeleti. Geniş ekranda içerik [maxWidth] ile ortalanır.
class KPage extends StatelessWidget {
  const KPage({super.key, required this.header, required this.children, this.footer, this.scroll = true, this.padding = 16, this.maxWidth = 760});
  final Widget header;
  final List<Widget> children;
  final Widget? footer;
  final bool scroll;
  final double padding, maxWidth;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Scaffold(
      backgroundColor: t.p.bg,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(builder: (context, c) {
          final side = c.maxWidth > maxWidth + 2 * padding ? (c.maxWidth - maxWidth) / 2 : padding;
          final body = scroll
              ? ListView(padding: EdgeInsets.fromLTRB(side, 4, side, 28), children: children)
              : Padding(padding: EdgeInsets.fromLTRB(side, 4, side, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children));
          Widget limit(Widget w) => side > padding ? Padding(padding: EdgeInsets.symmetric(horizontal: side - padding), child: w) : w;
          return Column(children: [limit(header), Expanded(child: body), if (footer != null) limit(footer!)]);
        }),
      ),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key});
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 28,
        height: 28,
        child: Stack(children: [
          Container(color: t.p.ink, alignment: Alignment.center, child: Text('道', style: S.mincho(t.p.onPrimary, size: 16))),
          Positioned(top: 0, right: 0, child: CustomPaint(size: const Size(9, 9), painter: _FoldPainter(t.brandFold))),
        ]),
      ),
    );
  }
}

class _FoldPainter extends CustomPainter {
  _FoldPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FoldPainter old) => old.color != color;
}

/// Uygulama başlığı: logo, Kanjidō, avatar.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 8),
        child: Row(children: [
          const Logo(),
          const SizedBox(width: 10),
          Text('Kanjidō', style: TextStyle(fontFamily: F.display, fontWeight: FontWeight.w600, fontSize: 18, letterSpacing: -0.54, color: t.p.ink)),
          const SizedBox(width: 6),
          Text('漢字道', style: S.mincho(t.p.muted).copyWith(letterSpacing: 1.2)),
          const Spacer(),
          Semantics(
            button: true,
            label: 'Profil',
            child: InkResponse(
              radius: 24,
              onTap: () => Navigator.of(context).push(route(const ProfileScreen())),
              child: SizedBox(width: 44, height: 44, child: Center(child: AvatarView(avatar: app.avatar, size: 30))),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Alt sayfa başlığı: geri/kapat + başlık + sağ öğe.
class SubHeader extends StatelessWidget {
  const SubHeader({super.key, required this.title, this.right, this.close = false, this.onBack});
  final String title;
  final Widget? right;
  final bool close;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.only(left: 4, right: 16),
        child: Row(children: [
          IconButton(
            tooltip: close ? 'Kapat' : 'Geri',
            icon: Icon(close ? Icons.close : Icons.chevron_left, color: t.p.ink, size: close ? 22 : 26),
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 4),
          Expanded(child: Text(title, style: S.sub(t.p.ink))),
          ?right,
        ]),
      ),
    );
  }
}

/// Bölüm başlığı: üstte 1px mürekkep çizgi.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.jp, this.top = 24});
  final String title;
  final String? jp;
  final double top;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Container(
      margin: EdgeInsets.only(top: top),
      padding: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: t.p.ink))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Semantics(header: true, child: Text(title, style: S.section(t.p.ink)))),
        if (jp != null) Text(jp!, style: S.mincho(t.p.muted)),
      ]),
    );
  }
}

/// Dikey (tategaki) süs yazısı.
class VerticalText extends StatelessWidget {
  const VerticalText(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.only(left: 8),
        decoration: BoxDecoration(border: Border(left: BorderSide(color: t.p.line))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [for (final ch in text.split('')) Text(ch, style: S.mincho(t.p.muted).copyWith(height: 1.25))]),
      ),
    );
  }
}

/// Sayfa başlığı (küçük üst satır + büyük başlık + sağ öğeler).
class PageTitle extends StatelessWidget {
  const PageTitle({super.key, this.over, this.kicker, required this.title, this.vertical, this.right});
  final String? over, kicker, vertical;
  final String title;
  final Widget? right;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (over != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(over!, style: S.label(t.p.muted))),
          if (kicker != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(kicker!.toUpperCase(), style: S.kicker(t.accent))),
          Semantics(header: true, child: Text(title, style: S.page(t.p.ink))),
        ]),
      ),
      ?right,
      if (vertical != null) ...[const SizedBox(width: 12), VerticalText(vertical!)],
    ]);
  }
}

enum BtnKind { primary, outline, link }

class Btn extends StatelessWidget {
  const Btn(this.label, {super.key, this.onTap, this.kind = BtnKind.primary, this.icon, this.big = false, this.expand = false});
  final String label;
  final VoidCallback? onTap;
  final BtnKind kind;
  final IconData? icon;
  final bool big, expand;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    if (kind == BtnKind.link) {
      return Semantics(
        link: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              widthFactor: 1,
              child: Text(label, style: S.body(t.p.ink).copyWith(fontWeight: FontWeight.w500, decoration: TextDecoration.underline, decorationColor: t.p.line2)),
            ),
          ),
        ),
      );
    }
    final primary = kind == BtnKind.primary;
    final enabled = onTap != null;
    final child = Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      if (icon != null) ...[Icon(icon, size: 18, color: primary ? t.p.onPrimary : t.p.ink), const SizedBox(width: 8)],
      Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: F.sans, fontWeight: FontWeight.w500, fontSize: big ? 16 : 15, color: primary ? t.p.onPrimary : t.p.ink))),
    ]);
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: primary ? t.p.ink : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(big ? 10 : 8), side: primary ? BorderSide.none : BorderSide(color: t.p.line2)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(big ? 10 : 8),
          child: Container(height: big ? 52 : 44, padding: const EdgeInsets.symmetric(horizontal: 18), alignment: Alignment.center, child: child),
        ),
      ),
    );
  }
}

/// Segmentli seçici (seçili parça mürekkep dolgulu).
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.options, required this.value, required this.onChanged, this.mono = false});
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool mono;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: t.p.surface2, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        for (final (v, label) in options)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(1),
              child: Semantics(
                selected: v == value,
                button: true,
                child: Material(
                  color: v == value ? t.p.ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onChanged(v),
                    child: SizedBox(
                      height: 36,
                      child: Center(
                        child: Text(
                          label,
                          style: mono
                              ? S.mono(v == value ? t.p.onPrimary : t.p.ink2, bold: true)
                              : S.body(v == value ? t.p.onPrimary : t.p.ink2).copyWith(fontWeight: v == value ? FontWeight.w600 : FontWeight.w500),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Seri mührü: hafif eğik, vurgu renginde kare, dikey kanji rakamı + 日.
class Hanko extends StatelessWidget {
  const Hanko(this.days, {super.key});
  final int days;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final chars = '${kanjiNumber(days)}日'.split('');
    final small = chars.length > 3;
    return Semantics(
      label: '$days günlük seri',
      child: ExcludeSemantics(
        child: Transform.rotate(
          angle: -0.07,
          child: Container(
            width: 40,
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(border: Border.all(color: t.accent, width: 2), borderRadius: BorderRadius.circular(5)),
            child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final c in chars) Text(c, style: S.mincho(t.accent, size: small ? 11 : 15).copyWith(height: 1.12)),
            ]),
          ),
        ),
      ),
    );
  }
}

String kanjiNumber(int n) {
  const d = ['〇', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
  if (n <= 0) return '〇';
  if (n < 10) return d[n];
  if (n < 100) {
    final tens = n ~/ 10, ones = n % 10;
    return '${tens > 1 ? d[tens] : ''}十${ones > 0 ? d[ones] : ''}';
  }
  return '$n';
}

class Dot extends StatelessWidget {
  const Dot(this.color, {super.key, this.hollow = false});
  final Color color;
  final bool hollow;
  @override
  Widget build(BuildContext context) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(shape: BoxShape.circle, color: hollow ? null : color, border: hollow ? Border.all(color: color) : null),
      );
}

/// Çalışma malzemesi için kâğıt kart.
class PaperCard extends StatelessWidget {
  const PaperCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 10, this.margin});
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final EdgeInsets? margin;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(color: t.p.paper, border: Border.all(color: t.p.line), borderRadius: BorderRadius.circular(radius)),
      child: child,
    );
  }
}

/// Anlamın altındaki fırça izi.
class BrushStroke extends CustomPainter {
  BrushStroke(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 150, sy = size.height / 20;
    canvas.drawPath(
      Path()
        ..moveTo(2 * sx, 12 * sy)
        ..cubicTo(40 * sx, 5 * sy, 100 * sx, 3 * sy, 148 * sx, 7 * sy)
        ..cubicTo(118 * sx, 11 * sy, 62 * sx, 14 * sy, 6 * sx, 18 * sy)
        ..cubicTo(3 * sx, 17 * sy, 1 * sx, 15 * sy, 2 * sx, 12 * sy)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(BrushStroke old) => old.color != color;
}

/// Sayfa geçişi.
Route<T> route<T>(Widget page) => MaterialPageRoute<T>(builder: (_) => page);
