import 'package:flutter/material.dart';

import '../data.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kanji_strokes.dart';
import 'practice.dart';
import 'sentences.dart';

class KanjiDetailScreen extends StatelessWidget {
  const KanjiDetailScreen({super.key, required this.char});
  final String char;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final k = Db.get(char);
    if (k == null) return KPage(header: const SubHeader(title: 'Kanji'), children: const [Text('Bulunamadı.')]);
    final list = Db.ofLevel(k.lv);
    final pos = list.indexWhere((x) => x.c == k.c) + 1;
    return KPage(
      header: SubHeader(
        title: 'Kanji detayı',
        right: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('N${k.lv} · $pos / ${list.length}', style: S.mono(t.p.muted, size: 11)),
          IconButton(
            tooltip: 'Okunuşu dinle',
            icon: Icon(Icons.volume_up_outlined, color: t.p.ink, size: 21),
            onPressed: () => Speech.say(k.kun.isNotEmpty ? k.kun.first.replaceAll('-', '') : (k.on.isNotEmpty ? k.on.first : k.c)),
          ),
        ]),
      ),
      children: [KanjiLesson(kanji: k)],
    );
  }
}

/// Kanji dersi: yazılış (animasyon + adım adım), anlam, okunuşlar, kelimeler.
/// Hem kanji detay sayfasında hem günlük derste kullanılır.
class KanjiLesson extends StatefulWidget {
  const KanjiLesson({super.key, required this.kanji, this.autoplay = false, this.compact = false});
  final Kanji kanji;
  final bool autoplay, compact;
  @override
  State<KanjiLesson> createState() => _KanjiLessonState();
}

class _KanjiLessonState extends State<KanjiLesson> {
  int _play = 0;

  @override
  void initState() {
    super.initState();
    if (widget.autoplay) WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _play++);
    });
  }

  @override
  void didUpdateWidget(KanjiLesson old) {
    super.didUpdateWidget(old);
    if (old.kanji.c != widget.kanji.c && widget.autoplay) WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _play++);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final k = widget.kanji;
    final strokes = Db.strokes(k.c);
    final words = Db.wordsFor(k.c).take(widget.compact ? 3 : 6).toList();
    final sentenceCount = Db.sentencesFor(k.c).length;

    Widget readingRow(String label, List<String> values) => Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 30, child: Text(label, style: S.mono(t.p.muted, size: 11))),
            Expanded(child: Text(values.isEmpty ? '—' : values.join('・'), style: S.jp(t.p.ink))),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(color: t.p.paper, border: Border.all(color: t.p.line2), borderRadius: BorderRadius.circular(10)),
          child: KanjiStrokes(char: k.c, size: 148, numbers: true, guides: true, playKey: _play, strokeWidth: 4.6),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('N${k.lv} · ${k.st} ÇİZGİ', style: S.kicker(t.accent)),
            const SizedBox(height: 8),
            Semantics(header: true, child: Text(k.meaning, style: S.big(t.p.ink))),
            const SizedBox(height: 8),
            readingRow('On', k.on),
            readingRow('Kun', k.kun.take(4).toList()),
          ]),
        ),
      ]),
      if (strokes != null) ...[
        const SizedBox(height: 18),
        Semantics(
          label: '${k.c} yazılış sırası, adım adım',
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < strokes.paths.length; i++)
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: t.p.paper, border: Border.all(color: t.p.line), borderRadius: BorderRadius.circular(8)),
                child: KanjiStrokes(char: k.c, size: 54, upto: i + 1, strokeWidth: 6.5),
              ),
          ]),
        ),
      ],
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: Btn('Animasyonu oynat', icon: Icons.play_arrow_rounded, expand: true, onTap: () => setState(() => _play++))),
        if (!widget.compact) ...[
          const SizedBox(width: 8),
          Btn('Kendin yaz', kind: BtnKind.outline, onTap: () => Navigator.of(context).push(route(PracticeScreen(chars: [k.c], standalone: true)))),
        ],
      ]),
      if (words.isNotEmpty) ...[
        const SectionHeader(title: 'Kelimeler', jp: '言葉'),
        const SizedBox(height: 4),
        for (var i = 0; i < words.length; i++)
          InkWell(
            onTap: () => Speech.say(words[i].r),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(border: Border(top: i == 0 ? BorderSide.none : BorderSide(color: t.p.line))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text.rich(TextSpan(children: [
                      for (final ch in words[i].w.split('')) TextSpan(text: ch, style: S.kanji(ch == k.c ? t.accent : t.p.ink, 20)),
                    ])),
                    Text(words[i].r, style: S.jp(t.p.muted, size: 12)),
                  ]),
                ),
                Flexible(child: Text(words[i].tr, textAlign: TextAlign.right, style: S.body(t.p.ink))),
              ]),
            ),
          ),
      ],
      if (sentenceCount > 0 && !widget.compact)
        InkWell(
          onTap: () => Navigator.of(context).push(route(SentencesScreen(char: k.c))),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: t.p.line))),
            child: Row(children: [
              Expanded(child: Text('Örnek cümleler', style: S.strong(t.p.ink))),
              Text('$sentenceCount', style: S.mono(t.p.muted)),
              Icon(Icons.chevron_right, size: 18, color: t.p.muted),
            ]),
          ),
        ),
    ]);
  }
}
