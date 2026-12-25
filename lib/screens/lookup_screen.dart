import 'package:flutter/material.dart';

import '../data.dart';
import '../lookup.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/ruby.dart';
import 'kanji_detail.dart';

/// Dizin: kelime ve kanji arama; boşken bütün kelimeler あかさたな sırasıyla.
class LookupScreen extends StatefulWidget {
  const LookupScreen({super.key});
  @override
  State<LookupScreen> createState() => _LookupScreenState();
}

class _LookupScreenState extends State<LookupScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  String _row = '';
  int? _open;

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _reset(VoidCallback change) {
    setState(() {
      change();
      _open = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final searching = _text.text.trim().isNotEmpty;
    // Liste tembel çizilir: başlık (String), kelime ya da kanji.
    final items = <Object>[];
    if (searching) {
      final r = Lookup.search(_text.text);
      if (r.words.isNotEmpty) items.addAll(['Kelimeler', ...r.words]);
      if (r.kanji.isNotEmpty) items.addAll(['Kanjiler', ...r.kanji]);
    } else {
      var last = '';
      for (final w in Lookup.all) {
        final row = Lookup.rowOf(w.r);
        if (_row.isNotEmpty && row != _row) continue;
        if (row != last) items.add(last = row);
        items.add(w);
      }
    }
    return Scaffold(
      backgroundColor: t.p.bg,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(children: [
                  IconGlassButton(icon: Icons.close, label: 'Kapat', onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      onChanged: (_) => _reset(() {}),
                      textInputAction: TextInputAction.search,
                      autocorrect: false,
                      style: S.text(t.ink, 16),
                      decoration: InputDecoration(
                        hintText: 'su, みず, mizu, 水',
                        hintStyle: S.text(t.muted, 16),
                        prefixIcon: Icon(Icons.search, color: t.muted),
                        suffixIcon: _text.text.isEmpty ? null : IconButton(tooltip: 'Temizle', icon: Icon(Icons.close, color: t.muted), onPressed: () => _reset(_text.clear)),
                        filled: true,
                        fillColor: t.paper,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: t.line)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: t.line)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: t.accent, width: 1.5)),
                      ),
                    ),
                  ),
                ]),
              ),
              if (!searching)
                SizedBox(
                  height: 44,
                  child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                    for (final r in ['', ...Lookup.rows])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Pill(r.isEmpty ? 'Tümü' : r, selected: _row == r, onTap: () => _reset(() => _row = r)),
                      ),
                  ]),
                ),
              Expanded(
                child: items.isEmpty
                    ? Padding(padding: const EdgeInsets.all(32), child: Text('"${_text.text.trim()}" için sonuç yok.', textAlign: TextAlign.center, style: S.text(t.muted, 15)))
                    : ListView.builder(
                        controller: _scroll,
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + MediaQuery.paddingOf(context).bottom),
                        itemCount: items.length,
                        itemBuilder: (context, i) => switch (items[i]) {
                          final Word w => _WordRow(word: w, open: _open == w.id, onTap: () => setState(() => _open = _open == w.id ? null : w.id)),
                          final Kanji k => _KanjiRow(kanji: k),
                          final other => Padding(padding: const EdgeInsets.only(top: 16, bottom: 4), child: Text('$other', style: S.title(t.accent, 17))),
                        },
                      ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _WordRow extends StatelessWidget {
  const _WordRow({required this.word, required this.open, required this.onTap});
  final Word word;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final w = word;
    final example = open ? Lookup.exampleFor(w) : null;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.line))),
      child: Grow(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Tap(
              onTap: onTap,
              label: '${w.w}, ${w.r}, ${w.tr}',
              selected: open,
              radius: 8,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  Flexible(
                    flex: 5,
                    fit: FlexFit.tight,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(w.w, style: S.kanji(t.ink, 21)),
                      Text('${w.r} · ${Lookup.romaji(w.r)}', style: S.jp(t.muted, size: 12)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Flexible(flex: 4, fit: FlexFit.tight, child: Text(w.tr, textAlign: TextAlign.right, style: S.text(t.ink, 15))),
                ]),
              ),
            ),
          ),
          IconButton(tooltip: '${w.r}, dinle', icon: Icon(Icons.volume_up_outlined, size: 20, color: t.muted), onPressed: () => Speech.say(w.r, context: context)),
        ]),
        if (open)
          Enter(from: const Offset(0, 6), child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (example != null) ...[
                Ruby(segments: example.s, size: 19, furigana: app.furigana),
                const SizedBox(height: 2),
                Text(example.tr, style: S.serifItalic(t.muted)),
                const SizedBox(height: 10),
              ],
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in w.k)
                  if (Db.get(c) case final k?) Pill('$c  ${k.shortMeaning}', selected: false, onTap: () => Navigator.of(context).push(route(KanjiDetailScreen(char: c)))),
              ]),
            ]),
          )),
      ])),
    );
  }
}

class _KanjiRow extends StatelessWidget {
  const _KanjiRow({required this.kanji});
  final Kanji kanji;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final k = kanji;
    final (kana, latin) = Lookup.readingOf(k);
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.line))),
      child: Tap(
        onTap: () => Navigator.of(context).push(route(KanjiDetailScreen(char: k.c))),
        label: '${k.c}, ${k.meaning}',
        radius: 8,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            SizedBox(width: 48, child: Text(k.c, style: S.kanji(t.ink, 28))),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(k.meaning, maxLines: 2, overflow: TextOverflow.ellipsis, style: S.text(t.ink, 15)),
                Text('$kana · $latin', style: S.jp(t.muted, size: 12)),
              ]),
            ),
            const SizedBox(width: 10),
            Text('N${k.lv}', style: S.mono(t.muted)),
            const SizedBox(width: 8),
            MasteryMark(app.status(k.c)),
          ]),
        ),
      ),
    );
  }
}
