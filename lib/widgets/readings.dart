import 'package:flutter/material.dart';

import '../data.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';

/// Kanjinin okunuşları hiragana olarak; her biri dokununca seslendirilir.
class Readings extends StatelessWidget {
  const Readings({super.key, required this.kanji, this.big = false, this.maxKun = 3, this.maxOn = 2, this.center = false});
  final bool center;
  final Kanji kanji;
  final bool big;
  final int maxKun, maxOn;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final k = kanji;
    final primary = Speech.primaryReading(k);
    final kun = k.kun.map(Speech.clean).where((r) => r.isNotEmpty).toSet().take(maxKun).toList();
    final on = k.on.map(toHiragana).toSet().take(maxOn).toList();

    Widget chip(String tag, String r, {bool main = false}) => Semantics(
          button: true,
          label: '$r, dinle',
          child: Material(
            color: main ? t.accent : t.sel,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => Speech.say(r, context: context),
              child: ExcludeSemantics(
                child: Container(
                  height: big ? 44 : 40,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (tag.isNotEmpty) ...[Opacity(opacity: 0.8, child: Text(tag, style: S.mincho(main ? Colors.white : t.ink, size: 11))), const SizedBox(width: 5)],
                    Text(r, style: S.jp(main ? Colors.white : t.ink, size: big ? 18 : 15, bold: true)),
                  ]),
                ),
              ),
            ),
          ),
        );

    return Wrap(alignment: center ? WrapAlignment.center : WrapAlignment.start, spacing: 7, runSpacing: 7, crossAxisAlignment: WrapCrossAlignment.center, children: [
      Semantics(
        button: true,
        label: '${k.c} okunuşunu dinle: $primary',
        child: Material(
          color: t.accent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Speech.say(primary, context: context),
            child: SizedBox(
              width: big ? 44 : 40,
              height: big ? 44 : 40,
              child: Icon(Icons.volume_up_rounded, size: big ? 20 : 18, color: Colors.white),
            ),
          ),
        ),
      ),
      if (!kun.contains(primary) && !on.contains(primary)) chip('', primary, main: true),
      for (final r in kun) chip('訓', r, main: r == primary),
      for (final r in on) chip('音', r, main: r == primary),
    ]);
  }
}
