import 'dart:ui';

import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';

/// Cam yüzey, üstte ince parlak kenar (iOS Liquid Glass karşılığı), arkası bulanık.
///
/// Kaydırılan kartlar [BackdropFilter.grouped] kullanır: sayfadaki bütün kartlar arka planın
/// tek bir kopyasını paylaşır, böylece her kart her karede ayrı ayrı okuma yapmaz (titreme ve
/// takılmanın kaynağı buydu). Sabit duran parçalar ([floating]: sekme çubuğu, kenar menüsü,
/// ders adımı) kendi bulanıklığını yapar ki altından geçen kartları da bulanık göstersin.
/// Camın içindeki cam bulanıklaştırmaz, yalnızca dolgu çizer.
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
    final grouped = !floating && BackdropGroup.of(context) != null;
    final blurs = blur && !nested && (floating || grouped);
    final fill = tint ??
        (blurs
            ? (dark ? const Color(0x7A202229) : const Color(0x8CFFFFFF))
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
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: tint != null ? 0.18 : (dark ? 0.10 : 0.35)),
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: tint != null ? 0.06 : (dark ? 0.04 : 0.15)),
            ],
            stops: const [0, 0.35, 0.7, 1],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: tint != null ? 0.30 : (dark ? 0.16 : 0.75)), width: 1),
        ),
        child: _InGlass(child: padding == null ? child : Padding(padding: padding!, child: child)),
      ),
    );
    if (blurs) {
      surface = ClipRRect(
        borderRadius: r,
        child: grouped ? BackdropFilter.grouped(filter: _filter, child: surface) : BackdropFilter(filter: _filter, child: surface),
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

/// Bir sayfanın kartlarının paylaştığı bulanık arka plan grubu (anahtarı sabit kalır).
class GlassGroup extends StatefulWidget {
  const GlassGroup({super.key, required this.child});
  final Widget child;
  @override
  State<GlassGroup> createState() => _GlassGroupState();
}

class _GlassGroupState extends State<GlassGroup> {
  final _key = BackdropKey();
  @override
  Widget build(BuildContext context) => BackdropGroup(backdropKey: _key, child: widget.child);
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
                  alignment: Alignment.center,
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
                  alignment: Alignment.center,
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
      child: Container(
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
    final row = Row(children: [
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
              decoration: BoxDecoration(
                color: v == value ? (t.p.dark ? Colors.white.withValues(alpha: 0.16) : t.paper) : null,
                borderRadius: BorderRadius.circular(999),
                boxShadow: v == value && !t.p.dark ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 6, offset: const Offset(0, 2))] : null,
              ),
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: S.text(t.ink, 13.5, weight: v == value ? FontWeight.w600 : FontWeight.w400)),
            ),
          ),
        ),
    ]);
    if (glass) return Glass(stadium: true, shadow: false, padding: const EdgeInsets.all(4), child: row);
    return Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(999)), child: row);
  }
}
