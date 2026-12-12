import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../theme.dart';

/// Furiganalı cümle. Her segment üstte okunuş, altta yazı; satırlar karakter karakter sarılır.
class Ruby extends StatelessWidget {
  const Ruby({
    super.key,
    required this.segments,
    this.size = 19,
    this.furigana = true,
    this.highlight,
    this.underline,
    this.blank,
    this.blankFill,
    this.blankColor,
  });
  final List<Segment> segments;
  final double size;
  final bool furigana;
  final String? highlight;
  final int? underline, blank;
  final String? blankFill;
  final Color? blankColor;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final rt = (size * 0.52).roundToDouble();
    final base = S.kanji(t.p.ink, size).copyWith(height: 1.35);
    final rtStyle = S.jp(t.p.muted, size: rt).copyWith(height: 1.3);
    // Furigana kapalıyken bile henüz öğrenilmemiş kanjilerin okunuşu gösterilir.
    bool needs(int i) {
      final seg = segments[i];
      if (seg.r == null || i == underline) return false;
      if (furigana || i == blank) return true;
      return seg.t.split('').any((ch) => isKanjiChar(ch) && !app.cards.containsKey(ch));
    }

    final rtOn = [for (var i = 0; i < segments.length; i++) needs(i)];
    final showRt = rtOn.contains(true) || blank != null;
    final children = <Widget>[];
    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      if (seg.r == null) {
        for (final ch in seg.t.split('')) {
          children.add(Column(mainAxisSize: MainAxisSize.min, children: [
            if (showRt) Text(' ', style: rtStyle),
            Text(ch, style: base),
          ]));
        }
        continue;
      }
      final isBlank = blank == i;
      final under = underline == i || isBlank;
      children.add(Column(mainAxisSize: MainAxisSize.min, children: [
        if (showRt) Text(rtOn[i] ? seg.r! : ' ', style: isBlank ? rtStyle.copyWith(color: t.accent) : rtStyle),
        Container(
          constraints: BoxConstraints(minWidth: isBlank ? size * 1.2 : 0),
          decoration: under ? BoxDecoration(border: Border(bottom: BorderSide(color: t.accent, width: 2))) : null,
          child: isBlank
              ? Text(blankFill ?? '　', textAlign: TextAlign.center, style: base.copyWith(color: blankColor ?? t.p.ink))
              : Text.rich(TextSpan(children: [
                  for (final ch in seg.t.split('')) TextSpan(text: ch, style: ch == highlight ? base.copyWith(color: t.accent) : base),
                ])),
        ),
      ]));
    }
    return Semantics(
      label: segments.map((s) => s.t).join(),
      child: ExcludeSemantics(child: Wrap(crossAxisAlignment: WrapCrossAlignment.end, children: children)),
    );
  }
}
