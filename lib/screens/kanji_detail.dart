import 'package:flutter/material.dart';

import '../data.dart';
import '../mastery.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/kanji_strokes.dart';
import '../widgets/readings.dart';
import '../widgets/ruby.dart';
import 'shell.dart';

/// Kanji dersi: yazılış (animasyon + adım adım), anlam, okunuşlar, kelimeler, cümleler.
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
    _start();
  }

  @override
  void didUpdateWidget(KanjiLesson oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kanji.c != widget.kanji.c) _start();
  }

  void _start() {
    if (!widget.autoplay) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _play++);
      if (AppScope.read(context).autoSpeak) Speech.say(Speech.primaryReading(widget.kanji));
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final k = widget.kanji;
    final strokes = Db.strokes(k.c);
    final words = Db.wordsFor(k.c).take(widget.compact ? 3 : 6).toList();
    final sentences = Db.sentencesFor(k.c).take(widget.compact ? 1 : 6).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(builder: (context, c) {
        final stroke = Tap(
          onTap: () => setState(() => _play++),
          label: '${k.c} yazılış animasyonunu oynat',
          radius: 22,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(color: t.paper, borderRadius: BorderRadius.circular(22), border: Border.all(color: t.line)),
            child: KanjiStrokes(char: k.c, size: 178, numbers: true, guides: true, playKey: _play, strokeWidth: 4.6),
          ),
        );
        final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Kicker('N${k.lv} · ${k.st} çizgi'),
          const SizedBox(height: 8),
          Semantics(header: true, child: Text(k.meaning, style: S.title(t.ink, 28))),
          const SizedBox(height: 10),
          Readings(kanji: k, big: true),
        ]);
        if (c.maxWidth < 430) return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [stroke, const SizedBox(height: 16), info]);
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [stroke, const SizedBox(width: 20), Expanded(child: info)]);
      }),
      if (strokes != null) ...[
        const SizedBox(height: 18),
        Semantics(
          label: '${k.c} yazılış sırası, ${strokes.paths.length} adım',
          child: ExcludeSemantics(
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < strokes.paths.length; i++)
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: t.paper, borderRadius: BorderRadius.circular(12)),
                  child: KanjiStrokes(char: k.c, size: 52, upto: i + 1, strokeWidth: 6.5),
                ),
            ]),
          ),
        ),
      ],
      if (words.isNotEmpty) ...[
        const SizedBox(height: 18),
        const Kicker('Kelimeler', jp: '言葉'),
        const SizedBox(height: 6),
        for (var i = 0; i < words.length; i++) ...[
          if (i > 0) Divider(height: 1, color: t.ink.withValues(alpha: 0.12)),
          Tap(
            onTap: () => Speech.say(words[i].r, context: context),
            label: '${words[i].w}, ${words[i].r}, ${words[i].tr}',
            radius: 8,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(children: [
                Text(words[i].w, style: S.kanji(t.ink, 22)),
                const SizedBox(width: 12),
                Text(words[i].r, style: S.jp(t.muted, size: 13)),
                const SizedBox(width: 12),
                Expanded(child: Text(words[i].tr, textAlign: TextAlign.right, style: S.text(t.ink, 15))),
                const SizedBox(width: 8),
                Icon(Icons.volume_up_outlined, size: 16, color: t.muted),
              ]),
            ),
          ),
        ],
      ],
      if (sentences.isNotEmpty) ...[
        const SizedBox(height: 18),
        const Kicker('Örnek cümleler', jp: '例文'),
        const SizedBox(height: 8),
        for (final s in sentences)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Ruby(segments: s.s, size: 21, highlight: k.c, furigana: app.furigana),
                  const SizedBox(height: 3),
                  Text(s.tr, style: S.serifItalic(t.muted).copyWith(fontSize: 14)),
                ]),
              ),
              IconButton(tooltip: 'Cümleyi dinle', icon: Icon(Icons.volume_up_outlined, color: t.muted), onPressed: () => Speech.say(s.plain, context: context)),
            ]),
          ),
      ],
    ]);
  }
}

/// Kanjinin hangi ustalık aşamasında olduğu, sıradaki aşama ve "biliyorum" düğmesi.
class MasteryPanel extends StatelessWidget {
  const MasteryPanel({super.key, required this.char});
  final String char;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final st = app.status(char);
    final card = app.cards[char];
    final marked = card?.marked != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        MasteryMark(st, size: 10),
        const SizedBox(width: 8),
        Text(st.label, style: S.text(t.ink, 16, weight: FontWeight.w600)),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        for (var i = 1; i < KanjiStatus.values.length; i++) ...[
          if (i > 1) const SizedBox(width: 4),
          Expanded(
            child: Container(height: 5, decoration: BoxDecoration(color: i <= st.index ? (st.isKnown ? t.p.ok : t.p.warn) : t.soft, borderRadius: BorderRadius.circular(3))),
          ),
        ],
      ]),
      const SizedBox(height: 8),
      Text(Mastery.hint(card, app.writing[char]), style: S.text(t.muted, 14)),
      if (marked || !st.isKnown) ...[
        const SizedBox(height: 12),
        GlassButton(marked ? 'Biliyorum işaretini kaldır' : 'Bunu biliyorum', expand: true, onTap: () => app.setKnown([char], !marked)),
      ],
    ]);
  }
}

class KanjiDetailScreen extends StatelessWidget {
  const KanjiDetailScreen({super.key, required this.char});
  final String char;

  @override
  Widget build(BuildContext context) {
    final k = Db.get(char);
    return SheetPage(
      title: 'Kanji detayı',
      child: k == null
          ? const Text('Bulunamadı.')
          : Glass(
              radius: 32,
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                KanjiLesson(kanji: k, autoplay: true),
                const SizedBox(height: 20),
                MasteryPanel(char: char),
                if (Db.strokes(char) != null) ...[
                  const SizedBox(height: 20),
                  TintButton('Kendin yaz', icon: Icons.edit_outlined, big: true, expand: true, onTap: () {
                    Nav.go(AppTab.write, write: [char]);
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  }),
                ],
              ]),
            ),
    );
  }
}
