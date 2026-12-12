import 'package:flutter/material.dart';

import '../data.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ruby.dart';

class SentencesScreen extends StatelessWidget {
  const SentencesScreen({super.key, required this.char});
  final String char;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final list = Db.sentencesFor(char);
    return KPage(
      header: SubHeader(
        title: 'Örnek cümleler',
        right: Semantics(
          toggled: app.furigana,
          label: 'Furigana',
          child: Material(
            color: app.furigana ? t.p.ink : Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: app.furigana ? BorderSide.none : BorderSide(color: t.p.line2)),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => app.update((s) => s.furigana = !s.furigana),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Text('ふりがな', style: S.jp(app.furigana ? t.p.onPrimary : t.p.ink, size: 13, bold: true)),
              ),
            ),
          ),
        ),
      ),
      children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: t.p.paper, border: Border.all(color: t.p.line2), borderRadius: BorderRadius.circular(8)),
            child: Text(char, style: S.kanji(t.p.ink, 26).copyWith(height: 1.2)),
          ),
          const SizedBox(width: 12),
          Text('$char geçen ${list.length} cümle', style: S.strong(t.p.ink)),
        ]),
        const SizedBox(height: 12),
        for (final s in list)
          PaperCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Ruby(segments: s.s, highlight: char, furigana: app.furigana),
                  Text(s.tr, style: S.serifItalic(t.p.ink)),
                  const SizedBox(height: 2),
                  Text(s.k.join(' · '), style: S.jp(t.p.muted, size: 12)),
                ]),
              ),
              IconButton(tooltip: 'Cümleyi dinle', icon: Icon(Icons.volume_up_outlined, color: t.p.sl, size: 20), onPressed: () => Speech.say(s.plain, context: context)),
            ]),
          ),
      ],
    );
  }
}
