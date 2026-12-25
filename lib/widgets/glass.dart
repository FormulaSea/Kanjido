import 'dart:ui' as ui;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../state.dart';
import '../theme.dart';
import 'motion.dart';

/// Cam yüzey, üstte ince parlak kenar (iOS Liquid Glass karşılığı), arkası bulanık.
///
/// Kaydırılan kartlar canlı BackdropFilter kullanmaz (Android'de kaydırırken bozuluyordu).
/// Bunun yerine [GlassBackdrop] arka planın bulanık bir resmini bir kez hazırlar; her kart bu
/// resmin kendi altına düşen parçasını çizer ve kaydırıldıkça yeniden çizer. Sabit duran
/// parçalar ([floating]: sekme çubuğu, kenar menüsü) gerçek bulanıklık kullanır ki altından
/// geçen kartlar da görünsün. Camın içindeki cam bulanıklaştırmaz, yalnızca dolgu çizer.
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = 30, this.padding, this.tint, this.stadium = false, this.shadow = true, this.floating = false, this.blur = true});
  final bool floating, blur;
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final Color? tint;
  final bool stadium;
  final bool shadow;

  static final _filter = ImageFilter.blur(sigmaX: 24, sigmaY: 24);

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final dark = t.p.dark;
    final r = stadium ? BorderRadius.circular(999) : BorderRadius.circular(radius);
    final nested = context.dependOnInheritedWidgetOfExactType<_InGlass>() != null;
    final scope = floating ? null : _BackdropScope.of(context);
    final blurs = blur && !nested && (floating || scope != null);
    final fill = tint ??
        (blurs
            ? (dark ? const Color(0x99202229) : const Color(0xB3FFFFFF)) // okunaklılık: manzara yazının önüne geçmesin
            : nested
                ? (dark ? const Color(0x14FFFFFF) : const Color(0x66FFFFFF))
                : (dark ? const Color(0xC0202229) : const Color(0xC8FFFFFF)));
    Widget surface = DecoratedBox(
      // Not: BoxDecoration'da gradyan rengi örter; dolgu ayrı katmanda.
      decoration: BoxDecoration(borderRadius: r, color: fill),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: r,
          gradient: LinearGradient(
            // Renkli düğmede parlaklık üstten iner; yandan gelince bir ucu soluk görünüyordu.
            begin: tint != null ? Alignment.topCenter : Alignment.topLeft,
            end: tint != null ? Alignment.bottomCenter : Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: tint != null ? 0.12 : (dark ? 0.10 : 0.35)),
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: tint != null ? 0 : (dark ? 0.04 : 0.15)),
            ],
            stops: const [0, 0.35, 0.7, 1],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: tint != null ? 0.20 : (dark ? 0.16 : 0.75)), width: 1),
        ),
        child: _InGlass(child: padding == null ? child : Padding(padding: padding!, child: child)),
      ),
    );
    if (blurs) {
      surface = ClipRRect(
        borderRadius: r,
        child: floating
            ? BackdropFilter(filter: _filter, child: surface)
            : Stack(fit: StackFit.passthrough, children: [Positioned.fill(child: _BackdropSlice(scope: scope!)), surface]),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: shadow && !nested ? [BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.28 : 0.08), blurRadius: 24, offset: const Offset(0, 10))] : null,
      ),
      child: surface,
    );
  }
}

/// Arka planı ([background]) çizer, bulanık kopyasını hazırlar ve içindeki kartlara verir.
/// [signature] değişince (tema, manzara, saydamlık) ya da boyut değişince kopya yenilenir.
class GlassBackdrop extends StatefulWidget {
  const GlassBackdrop({super.key, required this.background, required this.signature, required this.child});
  final Widget background;
  final Object signature;
  final Widget child;
  @override
  State<GlassBackdrop> createState() => GlassBackdropState();
}

class GlassBackdropState extends State<GlassBackdrop> {
  final _boundary = GlobalKey();
  final _stack = GlobalKey();
  final image = ValueNotifier<ui.Image?>(null);
  double scale = 1;
  Object? _sig;
  Size? _size;
  bool _busy = false, _again = false;
  int _failed = 0;

  RenderBox? get stackBox => _stack.currentContext?.findRenderObject() as RenderBox?;

  @override
  void dispose() {
    image.value?.dispose();
    image.dispose();
    super.dispose();
  }

  void _schedule() => WidgetsBinding.instance.addPostFrameCallback((_) => _capture());

  Future<void> _capture() async {
    if (!mounted) return;
    final b = _boundary.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (b == null || !b.hasSize || b.size.isEmpty) return;
    if (_sig == widget.signature && _size == b.size) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    final sig = widget.signature, size = b.size;
    try {
      const k = 0.3; // küçük kopya yeter: zaten bulanıklaşacak
      final small = await b.toImage(pixelRatio: k);
      final rec = ui.PictureRecorder();
      Canvas(rec).drawImage(small, Offset.zero, Paint()..imageFilter = ImageFilter.blur(sigmaX: 24 * k, sigmaY: 24 * k, tileMode: TileMode.mirror));
      final blurred = await rec.endRecording().toImage(small.width, small.height);
      small.dispose();
      if (!mounted) {
        blurred.dispose();
        return;
      }
      final old = image.value;
      scale = blurred.width / size.width;
      _sig = sig;
      _size = size;
      _failed = 0;
      image.value = blurred;
      old?.dispose();
    } catch (e) {
      // Sayfa henüz çizilmemişse (geçişin ilk karesi) sonraki karelerde yeniden denenir;
      // hiç alınamazsa kartlar yalnızca dolgu ile çizilir.
      debugPrint('cam kopyası alınamadı ($_failed): $e');
      if (_failed++ < 30) {
        _again = true;
        WidgetsBinding.instance.scheduleFrame();
      }
    } finally {
      _busy = false;
      if (_again && mounted) {
        _again = false;
        _schedule();
        WidgetsBinding.instance.scheduleFrame();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _schedule();
    return Stack(key: _stack, children: [
      Positioned.fill(child: RepaintBoundary(key: _boundary, child: widget.background)),
      Positioned.fill(child: _BackdropScope(state: this, child: widget.child)),
    ]);
  }
}

class _BackdropScope extends InheritedWidget {
  const _BackdropScope({required this.state, required super.child});
  final GlassBackdropState state;
  static GlassBackdropState? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_BackdropScope>()?.state;
  @override
  bool updateShouldNotify(_BackdropScope oldWidget) => oldWidget.state != state;
}

/// Kartın altına düşen bulanık arka plan parçası; kaydırıldıkça yeniden çizilir.
class _BackdropSlice extends LeafRenderObjectWidget {
  const _BackdropSlice({required this.scope});
  final GlassBackdropState scope;

  static List<Listenable> _positions(BuildContext context) {
    final out = <Listenable>[...MotionScope.of(context)];
    var s = Scrollable.maybeOf(context);
    while (s != null) {
      out.add(s.position);
      s = Scrollable.maybeOf(s.context);
    }
    return out;
  }

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBackdropSlice(scope, _positions(context));

  @override
  void updateRenderObject(BuildContext context, _RenderBackdropSlice renderObject) => renderObject.update(scope, _positions(context));
}

class _RenderBackdropSlice extends RenderBox {
  _RenderBackdropSlice(this._scope, this._positions);
  GlassBackdropState _scope;
  List<Listenable> _positions;

  void update(GlassBackdropState scope, List<Listenable> positions) {
    if (attached) _unlisten();
    _scope = scope;
    _positions = positions;
    if (attached) _listen();
    markNeedsPaint();
  }

  void _listen() {
    _scope.image.addListener(markNeedsPaint);
    for (final p in _positions) {
      p.addListener(markNeedsPaint);
    }
  }

  void _unlisten() {
    _scope.image.removeListener(markNeedsPaint);
    for (final p in _positions) {
      p.removeListener(markNeedsPaint);
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _listen();
  }

  @override
  void detach() {
    _unlisten();
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  bool _under(RenderObject ancestor) {
    RenderObject? o = parent;
    while (o != null) {
      if (identical(o, ancestor)) return true;
      o = o.parent;
    }
    return false;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final img = _scope.image.value;
    final box = _scope.stackBox;
    if (img == null || box == null || !box.attached || !_under(box)) return;
    final o = localToGlobal(Offset.zero, ancestor: box);
    final k = _scope.scale;
    final src = Rect.fromLTWH(o.dx * k, o.dy * k, size.width * k, size.height * k);
    context.canvas.drawImageRect(img, src, offset & size, Paint()..filterQuality = FilterQuality.medium);
  }
}

class _InGlass extends InheritedWidget {
  const _InGlass({required super.child});
  @override
  bool updateShouldNotify(_InGlass oldWidget) => false;
}

/// Dokunma alanının tamamı etkin olan sade düğme.
class Tap extends StatelessWidget {
  const Tap({super.key, required this.child, required this.onTap, this.label, this.selected = false, this.radius = 16});
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final bool selected;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: label == null ? child : ExcludeSemantics(child: child),
        ),
      ),
    );
  }
}

/// Vurgu renkli, belirgin cam düğme.
class TintButton extends StatelessWidget {
  const TintButton(this.label, {super.key, this.icon, this.onTap, this.big = false, this.expand = false, this.color, this.trailing});
  final String label;
  final IconData? icon, trailing;
  final VoidCallback? onTap;
  final bool big, expand;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final c = color ?? t.accent;
    final enabled = onTap != null;
    final content = Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      if (icon != null) ...[Icon(icon, size: big ? 20 : 18, color: Colors.white), const SizedBox(width: 8)],
      Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: S.text(Colors.white, big ? 17 : 15, weight: FontWeight.w600))),
      if (trailing != null) ...[const SizedBox(width: 4), Icon(trailing, size: 18, color: Colors.white)],
    ]);
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: Glass(
          stadium: true,
          tint: c.withValues(alpha: 0.92),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              customBorder: const StadiumBorder(),
              child: ExcludeSemantics(
                child: Container(
                  height: big ? 54 : 46,
                  padding: EdgeInsets.symmetric(horizontal: big ? 28 : 20),
                  child: content,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nötr cam düğme.
class GlassButton extends StatelessWidget {
  const GlassButton(this.label, {super.key, this.icon, this.onTap, this.big = false, this.expand = false});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool big, expand;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Opacity(
      opacity: onTap != null ? 1 : 0.45,
      child: Semantics(
        button: true,
        label: label,
        child: Glass(
          stadium: true,
          shadow: false,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              customBorder: const StadiumBorder(),
              child: ExcludeSemantics(
                child: Container(
                  height: big ? 54 : 46,
                  padding: EdgeInsets.symmetric(horizontal: big ? 24 : 18),
                  child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                    if (icon != null) ...[Icon(icon, size: 18, color: t.ink), const SizedBox(width: 8)],
                    Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: S.text(t.ink, big ? 17 : 15, weight: FontWeight.w500))),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yuvarlak cam simge düğmesi.
class IconGlassButton extends StatelessWidget {
  const IconGlassButton({super.key, required this.icon, required this.label, required this.onTap, this.size = 48});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: Glass(
          stadium: true,
          shadow: false,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox(width: size, height: size, child: Icon(icon, size: size * 0.42, color: t.ink)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kapsül biçimli küçük seçim düğmesi (seçiliyse vurgu renginde).
class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, required this.selected, required this.onTap, this.icon, this.height = 40, this.expand = false});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final fg = selected ? Colors.white : t.ink;
    return Tap(
      onTap: onTap,
      label: label,
      selected: selected,
      radius: 999,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.quick),
        height: height,
        padding: EdgeInsets.symmetric(horizontal: expand ? 4 : 14),
        decoration: BoxDecoration(color: selected ? t.accent : t.soft, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icon != null) ...[Icon(icon, size: 17, color: fg), const SizedBox(width: 6)],
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: S.text(fg, 14, weight: selected ? FontWeight.w600 : FontWeight.w500))),
        ]),
      ),
    );
  }
}

/// Kapsül içinde segmentli seçim (iOS segmented picker karşılığı).
class Segments<T> extends StatelessWidget {
  const Segments({super.key, required this.value, required this.options, required this.onChanged, this.glass = false});
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final index = options.indexWhere((o) => o.$1 == value);
    final n = options.length;
    final row = Stack(children: [
      if (index >= 0)
        Positioned.fill(
          child: AnimatedAlign(
            duration: Motion.of(context),
            curve: Motion.curve,
            alignment: Alignment(n < 2 ? 0 : index * 2 / (n - 1) - 1, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: t.p.dark ? Colors.white.withValues(alpha: 0.16) : t.paper,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: t.p.dark ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 6, offset: const Offset(0, 2))],
                ),
              ),
            ),
          ),
        ),
      Row(children: [
        for (final (v, label) in options)
          Expanded(
            child: Tap(
              onTap: () => onChanged(v),
              label: label,
              selected: v == value,
              radius: 999,
              child: Container(
                height: 36,
                alignment: Alignment.center,
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: S.text(t.ink, 13.5, weight: v == value ? FontWeight.w600 : FontWeight.w400)),
              ),
            ),
          ),
      ]),
    ]);
    final box = Container(padding: EdgeInsets.all(glass ? 4 : 3), decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(999)), child: row);
    // Camın üstüne de koyu zemin: seçili beyaz parça beyaz camda kaybolmasın.
    return glass ? Glass(stadium: true, shadow: false, child: box) : box;
  }
}
