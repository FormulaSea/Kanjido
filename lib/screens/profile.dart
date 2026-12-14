import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../update.dart';
import 'avatar_picker.dart';
import 'update_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _rename(BuildContext context, AppState app) async {
    final ctrl = TextEditingController(text: app.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adın'),
        content: TextField(controller: ctrl, autofocus: true, textCapitalization: TextCapitalization.words, maxLength: 24),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Kaydet')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) app.update((s) => s.name = name);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final learned = levels.fold<int>(0, (a, l) => a + app.learnedIn(l.lv));
    final active = app.days.keys.length;

    return KPage(
      header: const SubHeader(title: 'Profil'),
      children: [
        Row(children: [
          Semantics(
            button: true,
            label: 'Profil resmini değiştir',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).push(route(const AvatarPickerScreen())),
              child: Stack(children: [
                AvatarView(avatar: app.avatar, size: 76),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(color: t.p.ink, shape: BoxShape.circle, border: Border.all(color: t.p.bg, width: 2)),
                    child: Icon(Icons.edit, size: 13, color: t.p.onPrimary),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                button: true,
                label: 'Adını değiştir: ${app.name}',
                child: InkWell(
                  onTap: () => _rename(context, app),
                  child: ExcludeSemantics(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Flexible(child: Text(app.name, overflow: TextOverflow.ellipsis, style: S.big(t.p.ink))),
                      const SizedBox(width: 6),
                      Icon(Icons.edit_outlined, size: 18, color: t.p.muted),
                    ]),
                  ),
                ),
              ),
              Text('N${app.level} · ${levels.firstWhere((l) => l.lv == app.level).name}', style: S.meta(t.p.muted)),
            ]),
          ),
          Hanko(app.streak),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          _Stat(n: '$learned', label: 'öğrenilen kanji'),
          _Stat(n: '${app.cards.length}', label: 'destedeki kart'),
          _Stat(n: '$active', label: 'çalışılan gün'),
        ]),
        const SizedBox(height: 14),
        _Heatmap(days: app.days),
        const SectionHeader(title: 'Tema', jp: '色'),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: isWide(context) ? 8 : 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 0.82,
          children: [
            for (final p in themes)
              Semantics(
                selected: p.id == app.themeId,
                button: true,
                label: '${p.name} teması',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => app.update((s) => s.themeId = p.id),
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.id == app.themeId ? t.p.ink : t.p.line, width: p.id == app.themeId ? 2 : 1),
                    ),
                    child: ExcludeSemantics(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(p.kanji, style: S.kanji(p.ink, 28).copyWith(height: 1.2)),
                        const SizedBox(height: 4),
                        Container(width: 18, height: 3, color: p.fixedAccent ?? p.accents[p.id == app.themeId ? app.accent.clamp(0, p.accents.length - 1).toInt() : 0].$2),
                        const SizedBox(height: 6),
                        Text(p.name, style: S.nav(p.ink, p.id == app.themeId)),
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (t.p.accents.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Vurgu rengi', style: S.label(t.p.muted)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (var i = 0; i < t.p.accents.length; i++)
              Semantics(
                selected: i == app.accent,
                button: true,
                label: t.p.accents[i].$1,
                child: InkResponse(
                  radius: 24,
                  onTap: () => app.update((s) => s.accent = i),
                  child: Container(
                    width: 40,
                    height: 40,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: i == app.accent ? t.p.ink : Colors.transparent, width: 2)),
                    child: DecoratedBox(decoration: BoxDecoration(color: t.p.accents[i].$2, shape: BoxShape.circle)),
                  ),
                ),
              ),
          ]),
        ] else ...[
          const SizedBox(height: 12),
          Text('Vurgu: ${t.p.accentName ?? ''}', style: S.label(t.p.muted)),
        ],
        const SectionHeader(title: 'Çalışma', jp: '稽古'),
        const SizedBox(height: 12),
        Text('Günlük yeni kanji', style: S.label(t.p.muted)),
        const SizedBox(height: 6),
        Segmented<int>(
          value: app.dailyNew,
          onChanged: (v) => app.update((s) => s.dailyNew = v),
          options: const [(3, '3'), (5, '5'), (10, '10')],
        ),
        const SizedBox(height: 14),
        Text('Çalışılan seviye', style: S.label(t.p.muted)),
        const SizedBox(height: 6),
        Segmented<int>(
          mono: true,
          value: app.level,
          onChanged: (v) => app.update((s) => s.level = v),
          options: [for (final l in levels) (l.lv, 'N${l.lv}')],
        ),
        const SizedBox(height: 6),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: app.furigana,
          onChanged: (v) => app.update((s) => s.furigana = v),
          activeThumbColor: t.p.onPrimary,
          activeTrackColor: t.p.ink,
          title: Text('Furigana', style: S.strong(t.p.ink)),
          subtitle: Text('ふりがな', style: S.jp(t.p.muted, size: 12)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: app.autoSpeak,
          onChanged: (v) => app.update((s) => s.autoSpeak = v),
          activeThumbColor: t.p.onPrimary,
          activeTrackColor: t.p.ink,
          title: Text('Okunuşu otomatik seslendir', style: S.strong(t.p.ink)),
          subtitle: Text('音読', style: S.jp(t.p.muted, size: 12)),
        ),
        const SectionHeader(title: 'Hakkında', jp: '出典'),
        const SizedBox(height: 10),
        Text(
          'Kanji listesi ve okunuşlar: KANJIDIC (EDRDG, CC BY-SA 4.0), kanji-data (MIT). '
          'JLPT seviyeleri: Jonathan Waller (CC BY). Yazılış sırası: KanjiVG, Ulrich Apel (CC BY-SA 3.0). '
          'Türkçe anlamlar, kelimeler ve örnek cümleler: Kanjidō. '
          'Yazı tipleri: Klee One, BIZ UDPGothic, Noto Serif JP, Inter, JetBrains Mono, Source Serif 4 (SIL OFL 1.1).',
          style: S.label(t.p.muted),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text('Kanjidō 漢字道 · yapı ${Updater.build} · ${Db.kanji.length} kanji', style: S.mono(t.p.sl, size: 11))),
          if (Updater.supported)
            Btn('Güncellemeleri denetle', kind: BtnKind.link, onTap: () async {
            final info = await Updater.check();
            if (!context.mounted) return;
            if (info != null) {
              await UpdateScreen.open(context, info);
            } else {
              ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('En güncel sürümü kullanıyorsun.')));
            }
          }),
        ]),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.n, required this.label});
  final String n, label;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.only(top: 10),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: t.p.ink))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(n, style: S.big(t.p.ink).copyWith(fontSize: 24)),
          Text(label, style: S.label(t.p.muted)),
        ]),
      ),
    );
  }
}

/// Son 15 haftanın çalışma ısı haritası.
class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.days});
  final Map<String, int> days;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    const weeks = 15;
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day).subtract(Duration(days: (weeks - 1) * 7 + today.weekday - 1));
    Color cell(int n) {
      if (n <= 0) return t.p.surface2;
      final f = n >= 30 ? 1.0 : (n >= 15 ? 0.75 : (n >= 5 ? 0.5 : 0.28));
      return Color.lerp(t.p.heat1, t.accent, f)!;
    }

    return Semantics(
      label: 'Çalışma takvimi, son $weeks hafta',
      child: ExcludeSemantics(
        child: LayoutBuilder(builder: (context, c) {
          final size = ((c.maxWidth - (weeks - 1) * 3) / weeks).clamp(6.0, 18.0).toDouble();
          return Row(children: [
            for (var w = 0; w < weeks; w++) ...[
              if (w > 0) const SizedBox(width: 3),
              Column(children: [
                for (var d = 0; d < 7; d++) ...[
                  if (d > 0) const SizedBox(height: 3),
                  Builder(builder: (_) {
                    final day = start.add(Duration(days: w * 7 + d));
                    final future = day.isAfter(today);
                    return Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        color: future ? Colors.transparent : cell(days[dayKey(day)] ?? 0),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    );
                  }),
                ],
              ]),
            ],
          ]);
        }),
      ),
    );
  }
}
