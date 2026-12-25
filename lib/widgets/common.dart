import 'package:flutter/material.dart';

import '../mastery.dart';
import '../screens/lookup_screen.dart';
import '../state.dart';
import '../theme.dart';
import 'avatar.dart';
import 'glass.dart';
import 'motion.dart';

/// Kenar menülü (tablet) düzen için yeterli genişlik.
bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 1000;

PageRoute<T> route<T>(Widget page, {bool fullscreen = false}) => motionRoute<T>(page, fullscreen: fullscreen);

/// 道 logosu, köşesinde vurgu rengi kıvrımı.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 36});
  final double size;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: Container(
          width: size,
          height: size,
          color: t.ink,
          alignment: Alignment.center,
          child: Stack(children: [
            Center(child: Text('道', style: S.mincho(t.paper, size: size * 0.56).copyWith(height: 1.1))),
            Positioned(top: 0, right: 0, child: CustomPaint(size: Size.square(size * 0.3), painter: _Fold(t.accent))),
          ]),
        ),
      ),
    );
  }
}

class _Fold extends CustomPainter {
  _Fold(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size s) => canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(s.width, 0)
        ..lineTo(s.width, s.height)
        ..close(),
      Paint()..color = c);
  @override
  bool shouldRepaint(_Fold o) => o.c != c;
}

String kanjiNumber(int n) {
  const d = ['〇', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
  if (n <= 0) return '初';
  if (n < 10) return d[n];
  if (n < 100) {
    final tens = n ~/ 10, ones = n % 10;
    return '${tens > 1 ? d[tens] : ''}十${ones > 0 ? d[ones] : ''}';
  }
  return '百';
}

/// Mühür biçimli gün serisi.
class Hanko extends StatelessWidget {
  const Hanko(this.days, {super.key});
  final int days;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final chars = '${kanjiNumber(days)}日'.split('').take(3).toList();
    return Semantics(
      label: '$days günlük seri',
      child: ExcludeSemantics(
        child: Transform.rotate(
          angle: -0.07,
          child: Container(
            width: 30,
            height: 40,
            decoration: BoxDecoration(border: Border.all(color: t.accent, width: 2), borderRadius: BorderRadius.circular(5)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final c in chars) Text(c, style: S.mincho(t.accent, size: 12).copyWith(height: 1.05)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Küçük büyük harfli başlık (ör. BUGÜNKÜ DERS 今日の稽古).
class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key, this.jp});
  final String text;
  final String? jp;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(text.replaceAll('i', 'İ').toUpperCase(), style: S.mono(t.accent, size: 12, bold: true).copyWith(letterSpacing: 1)),
      if (jp != null) ...[const SizedBox(width: 8), Text(jp!, style: S.mincho(t.muted, size: 12))],
    ]);
  }
}

/// Ustalık işareti: boş halka → turuncu → yeşil halka → yeşil → yıldız.
class MasteryMark extends StatelessWidget {
  const MasteryMark(this.status, {super.key, this.size = 8});
  final KanjiStatus status;
  final double size;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return switch (status) {
      KanjiStatus.fresh => Dot(t.muted.withValues(alpha: 0.6), hollow: true, size: size),
      KanjiStatus.learning => Dot(t.p.warn, size: size),
      KanjiStatus.firm => Dot(t.p.ok, hollow: true, size: size),
      KanjiStatus.known => Dot(t.p.ok, size: size),
      KanjiStatus.master => Icon(Icons.star_rounded, size: size + 6, color: t.accent),
    };
  }
}

/// İki katmanlı ilerleme: dolu kısım bilinenler, soluk kısım öğrenilmekte olanlar.
class MasteryBar extends StatelessWidget {
  const MasteryBar({super.key, required this.known, required this.learning, required this.total, this.height = 6});
  final int known, learning, total;
  final double height;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    double f(int n) => total == 0 ? 0 : (n / total).clamp(0.0, 1.0).toDouble();
    Widget part(double w, Color c) => TweenAnimationBuilder<double>(tween: Tween(end: w), duration: Motion.of(context), curve: Motion.curve, builder: (_, v, __) => FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: v, heightFactor: 1, child: DecoratedBox(decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(height)))));
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2 + 1),
      child: SizedBox(
        height: height,
        child: Stack(fit: StackFit.expand, children: [
          ColoredBox(color: t.soft),
          part(f(known + learning), t.accent.withValues(alpha: 0.35)),
          part(f(known), t.accent),
        ]),
      ),
    );
  }
}

class Dot extends StatelessWidget {
  const Dot(this.color, {super.key, this.hollow = false, this.size = 8});
  final Color color;
  final bool hollow;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: hollow ? null : color, border: Border.all(color: color, width: 1.4)),
      );
}

/// Sayfa iskeleti: başlık + seri mührü/profil kapsülü + kaydırılan içerik.
/// Arka plan (manzara) kabukta çizilir; sayfa saydamdır.
class Screen extends StatelessWidget {
  const Screen({super.key, required this.title, this.jp, this.subtitle, this.maxWidth = 900, required this.children, this.onProfile, this.bottomPad = 28, this.tail});
  final String title;
  /// Uzun listeler için sona eklenen tembel (sliver) içerik, ör. seviye ızgarası.
  final Widget? tail;
  final String? jp, subtitle;
  final double maxWidth;
  final List<Widget> children;
  final VoidCallback? onProfile;
  final double bottomPad;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final wide = isWide(context);
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(builder: (context, c) {
        final hpad = wide ? 28.0 : 16.0;
        final side = c.maxWidth > maxWidth + hpad * 2 ? (c.maxWidth - maxWidth) / 2 : hpad;
        final bottom = bottomPad + MediaQuery.paddingOf(context).bottom;
        return CustomScrollView(slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, wide ? 24 : 8, side, tail == null ? bottom : 12),
            // Kart yer değiştirince bulanık arka planı da yeniden çizilsin diye ayrı katman yok.
            sliver: SliverList.list(addRepaintBoundaries: false, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (subtitle != null) ...[Text(subtitle!, style: S.text(t.muted, 14, weight: FontWeight.w500)), const SizedBox(height: 4)],
                  // Başlık hep tek satır: sığmazsa Japoncasıyla birlikte küçülür.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      Semantics(header: true, child: Text(title, maxLines: 1, style: S.title(t.ink, wide ? 34 : 28))),
                      if (jp != null) ...[const SizedBox(width: 10), Text(jp!, style: S.mincho(t.muted, size: 15))],
                    ]),
                  ),
                ]),
              ),
              const SizedBox(width: 12),
              Glass(
                stadium: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(
                    height: 52,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Tap(
                        onTap: () => Navigator.of(context).push(route(const LookupScreen())),
                        label: 'Dizin: kelime ara',
                        radius: 999,
                        child: SizedBox(width: 40, height: 44, child: Icon(Icons.search, size: 23, color: t.ink)),
                      ),
                      const SizedBox(width: 6),
                      Hanko(app.streak),
                      const SizedBox(width: 10),
                      Tap(
                        onTap: onProfile,
                        label: 'Profil ve ayarlar',
                        radius: 999,
                        child: SizedBox(width: 44, height: 44, child: Center(child: AvatarView(avatar: app.avatar, size: 36))),
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 18),
            for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 16), children[i]],
            ]),
          ),
          if (tail != null) SliverPadding(padding: EdgeInsets.fromLTRB(side, 0, side, bottom), sliver: tail),
        ]);
      }),
    );
  }
}

/// Sayfa içi tam ekran rota iskeleti: manzaralı arka plan + başlık çubuğu.
class SheetPage extends StatelessWidget {
  const SheetPage({super.key, required this.title, required this.child, this.actions = const [], this.maxWidth = 760, this.closeLabel = 'Kapat'});
  final String title;
  final Widget child;
  final List<Widget> actions;
  final double maxWidth;
  final String closeLabel;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Scaffold(
      backgroundColor: t.p.bg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(children: [
              IconGlassButton(icon: Icons.close, label: closeLabel, onTap: () => Navigator.of(context).maybePop()),
              const SizedBox(width: 12),
              Expanded(child: Semantics(header: true, child: Text(title, textAlign: TextAlign.center, style: S.title(t.ink, 17)))),
              const SizedBox(width: 12),
              if (actions.isEmpty) const SizedBox(width: 48) else ...actions,
            ]),
          ),
          Expanded(
            child: LayoutBuilder(builder: (context, c) {
              final side = c.maxWidth > maxWidth + 40 ? (c.maxWidth - maxWidth) / 2 : 20.0;
              return ListView(padding: EdgeInsets.fromLTRB(side, 10, side, 28), children: [child]);
            }),
          ),
        ]),
      ),
    );
  }
}
