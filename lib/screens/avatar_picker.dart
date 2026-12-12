import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';

const _favKanji = ['道', '心', '夢', '空', '花', '山', '月', '火', '水', '力', '愛', '風'];

class AvatarPickerScreen extends StatefulWidget {
  const AvatarPickerScreen({super.key});
  @override
  State<AvatarPickerScreen> createState() => _AvatarPickerScreenState();
}

class _AvatarPickerScreenState extends State<AvatarPickerScreen> {
  late Avatar _a = AppScope.read(context).avatar;
  late String _kanji = _a.kanji;
  late String _tint = _a.tint;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final learned = app.cards.keys.where((c) => !_favKanji.contains(c)).take(12).toList();

    Widget tile(String kind) {
      final info = avatarInfo[kind]!;
      final sel = _a.kind == kind;
      return Semantics(
        selected: sel,
        button: true,
        label: info.name,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() => _a = Avatar(kind, _kanji, _tint)),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: sel ? t.p.ink : Colors.transparent, width: 2)),
              child: AvatarView(avatar: Avatar(kind, _kanji, _tint), size: 62),
            ),
            const SizedBox(height: 4),
            Text(info.short, style: S.nav(sel ? t.p.ink : t.p.muted, sel)),
          ]),
        ),
      );
    }

    return KPage(
      header: const SubHeader(title: 'Profil resmi', close: true),
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Btn('Kaydet', big: true, expand: true, onTap: () {
          app.update((s) => s.avatar = _a);
          Navigator.of(context).maybePop();
        }),
      ),
      children: [
        Center(child: AvatarView(avatar: _a, size: 116)),
        const SizedBox(height: 8),
        Center(
          child: Text(
            _a.kind == 'kanji' ? '「$_kanji」' : (avatarInfo[_a.kind]?.sub ?? ''),
            style: S.jp(t.p.muted, size: 13),
          ),
        ),
        const SectionHeader(title: 'Manzaralar', jp: '風景'),
        const SizedBox(height: 12),
        _grid([for (final k in ['fuji', 'kyoto', 'miyajima', 'hokkaido', 'okinawa', 'tokyo']) tile(k)]),
        const SectionHeader(title: 'Kültür', jp: '文化'),
        const SizedBox(height: 12),
        _grid([for (final k in ['tsuru', 'koi', 'daruma', 'chochin', 'sakura', 'seigaiha']) tile(k)]),
        const SectionHeader(title: 'Sevdiğin kanji', jp: '好きな字'),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in [..._favKanji, ...learned])
            Semantics(
              selected: _a.kind == 'kanji' && _kanji == c,
              button: true,
              label: c,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() {
                  _kanji = c;
                  _a = Avatar('kanji', c, _tint);
                }),
                child: Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.p.paper,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _a.kind == 'kanji' && _kanji == c ? t.p.ink : t.p.line, width: _a.kind == 'kanji' && _kanji == c ? 2 : 1),
                  ),
                  child: Text(c, style: S.kanji(t.p.ink, 24).copyWith(height: 1.2)),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 14),
        Text('Mühür rengi', style: S.label(t.p.muted)),
        const SizedBox(height: 8),
        Wrap(spacing: 10, children: [
          for (final e in tints.entries)
            Semantics(
              selected: _tint == e.key,
              button: true,
              label: e.value.name,
              child: InkResponse(
                radius: 24,
                onTap: () => setState(() {
                  _tint = e.key;
                  _a = Avatar('kanji', _kanji, e.key);
                }),
                child: Container(
                  width: 40,
                  height: 40,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _tint == e.key ? t.p.ink : Colors.transparent, width: 2)),
                  child: DecoratedBox(decoration: BoxDecoration(color: e.value.bg, shape: BoxShape.circle, border: Border.all(color: e.value.ring))),
                ),
              ),
            ),
        ]),
      ],
    );
  }

  Widget _grid(List<Widget> children) => GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 8,
        childAspectRatio: 0.95,
        children: children,
      );
}
