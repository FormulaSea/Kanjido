import 'package:flutter/material.dart';

/// Uygulamanın tek hareket dili (iOS'taki Motion.swift ile aynı süreler).
/// Sistemde "animasyonları kaldır" açıksa hiçbir şey hareket etmez.
class Motion {
  Motion._();
  static const quick = Duration(milliseconds: 200);
  static const normal = Duration(milliseconds: 280);
  static const curve = Curves.easeOutCubic;

  static bool off(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  static Duration of(BuildContext context, [Duration d = normal]) => off(context) ? Duration.zero : d;
}

/// İçeriği belirirken hafifçe kaydırarak getirir. Yeni içerikte [key] değişmeli.
/// Yalnızca giriş canlandırılır: eski içerik üstte kalıp dokunuşları tutmaz.
class Enter extends StatefulWidget {
  const Enter({super.key, required this.child, this.from = const Offset(0, 14), this.duration = Motion.normal});
  final Widget child;
  final Offset from;
  final Duration duration;
  @override
  State<Enter> createState() => _EnterState();
}

class _EnterState extends State<Enter> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.duration);
  late final _a = CurvedAnimation(parent: _c, curve: Motion.curve);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    Motion.off(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _a.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outer = MotionScope.of(context);
    return MotionScope(
      moving: [...outer, _a],
      child: FadeTransition(
        opacity: _a,
        child: AnimatedBuilder(
          animation: _a,
          builder: (_, child) => Transform.translate(offset: widget.from * (1 - _a.value), child: child),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Üstteki hareketleri cam kartlara duyurur; kart kayarken bulanık arka planı hizalı kalır.
class MotionScope extends InheritedWidget {
  const MotionScope({super.key, required this.moving, required super.child});
  final List<Listenable> moving;
  static List<Listenable> of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<MotionScope>()?.moving ?? const [];
  @override
  bool updateShouldNotify(MotionScope oldWidget) => false;
}

/// Boyu değişen bölüm (açılan satır, gösterilen cevap) yumuşakça uzar.
class Grow extends StatelessWidget {
  const Grow({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      Motion.off(context) ? child : AnimatedSize(duration: Motion.normal, curve: Motion.curve, alignment: Alignment.topCenter, child: child);
}

/// Değeri değişince akarak ilerleyen ince çubuk.
class SmoothProgress extends StatelessWidget {
  const SmoothProgress({super.key, required this.value, required this.color, required this.background, this.height = 6});
  final double value, height;
  final Color color, background;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value),
        duration: Motion.of(context),
        curve: Motion.curve,
        builder: (_, v, __) => ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: LinearProgressIndicator(value: v, minHeight: height, borderRadius: BorderRadius.circular(height), backgroundColor: background, color: color),
        ),
      );
}

/// Sayfa geçişi: içerik hafifçe yükselerek belirir; tam ekran ders ve test alttan gelir.
PageRoute<T> motionRoute<T>(Widget page, {bool fullscreen = false}) => PageRouteBuilder<T>(
      fullscreenDialog: fullscreen,
      transitionDuration: Duration(milliseconds: fullscreen ? 380 : 280),
      reverseTransitionDuration: Duration(milliseconds: fullscreen ? 280 : 200),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (context, a, _, child) {
        if (Motion.off(context)) return child;
        final c = a.drive(CurveTween(curve: Motion.curve));
        // Tam ekranda soldurma yok: canlı bulanıklık yarı saydam katmanda bozuluyor.
        if (fullscreen) return SlideTransition(position: c.drive(Tween(begin: const Offset(0, 1), end: Offset.zero)), child: child);
        return FadeTransition(opacity: c, child: SlideTransition(position: c.drive(Tween(begin: const Offset(0, 0.04), end: Offset.zero)), child: child));
      },
    );
