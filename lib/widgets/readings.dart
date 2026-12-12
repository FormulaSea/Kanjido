import 'package:flutter/material.dart';

import '../data.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';

/// Kanjinin okunuşları hiragana olarak; her biri dokununca seslendirilir.
class Readings extends StatelessWidget {
  const Readings({super.key, required this.kanji, this.big = false, this.maxKun = 3, this.maxOn = 2});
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
            color: main ? t.accentSoft : t.p.paper,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: main ? t.accent : t.p.line2)),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => Speech.say(r, context: context),
              child: ExcludeSemantics(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: big ? 7 : 5),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (tag.isNotEmpty) ...[Text(tag, style: S.mincho(t.accent, size: 11)), const SizedBox(width: 5)],
                    Text(r, style: S.jp(t.p.ink, size: big ? 18 : 15, bold: main)),
                  ]),
                ),
              ),
            ),
          ),
        );

    return Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
      Semantics(
        button: true,
        label: '${k.c} okunuşunu dinle: $primary',
        child: InkResponse(
          radius: 22,
          onTap: () => Speech.say(primary, context: context),
          child: Container(
            width: big ? 40 : 34,
            height: big ? 40 : 34,
            decoration: BoxDecoration(color: t.p.ink, shape: BoxShape.circle),
            child: Icon(Icons.volume_up_rounded, size: big ? 20 : 17, color: t.p.onPrimary),
          ),
        ),
      ),
      if (!kun.contains(primary) && !on.contains(primary)) chip('', primary, main: true),
      for (final r in kun) chip('訓', r, main: r == primary),
      for (final r in on) chip('音', r, main: r == primary),
    ]);
  }
}
