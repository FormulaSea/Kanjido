import 'package:flutter/material.dart';

import '../data.dart';
import '../speech.dart';
import '../state.dart';
import '../theme.dart';
import '../update.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/scenery.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) => ctrl.dispose()); // diyalog kapanış animasyonundan sonra
    if (name != null && name.isNotEmpty) app.update((s) => s.name = name);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final learned = levels.fold<int>(0, (a, l) => a + app.learnedIn(l.lv));

    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.only(left: 6, bottom: 8), child: Text(title, style: S.text(t.muted, 14, weight: FontWeight.w500))),
            Glass(
              radius: 24,
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 12), children[i]],
              ]),
            ),
          ]),
        );

    Widget stat(String n, String label) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n, style: S.title(t.ink, 22)),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(label, style: S.text(t.muted, 12))),
          ]),
        );

    Widget switchRow(String label, bool v, ValueChanged<bool> onChanged) => Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: v,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: t.accent,
            title: Text(label, style: S.text(t.ink, 16)),
          ),
        );

    return SheetPage(
      title: 'Profil ve ayarlar',
      closeLabel: 'Bitti',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Glass(
          radius: 24,
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Tap(
                onTap: () => Navigator.of(context).push(route(const AvatarPickerScreen())),
                label: 'Profil resmini değiştir',
                radius: 999,
                child: Stack(children: [
                  AvatarView(avatar: app.avatar, size: 84),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(color: t.ink, shape: BoxShape.circle, border: Border.all(color: t.p.bg, width: 2)),
                      child: Icon(Icons.edit, size: 13, color: t.paper),
                    ),
                  ),
                ]),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Tap(
                    onTap: () => _rename(context, app),
                    label: 'Adını değiştir: ${app.name}',
                    radius: 8,
                    child: Row(children: [
                      Flexible(child: Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: S.title(t.ink, 24))),
                      const SizedBox(width: 6),
                      Icon(Icons.edit_outlined, size: 16, color: t.muted),
                    ]),
                  ),
                  Text('N${app.level} · ${levels.firstWhere((l) => l.lv == app.level).name}', style: S.text(t.muted, 14)),
                ]),
              ),
              Hanko(app.streak),
            ]),
            const SizedBox(height: 14),
            Divider(height: 1, color: t.ink.withValues(alpha: 0.12)),
            const SizedBox(height: 12),
            Row(children: [
              stat('$learned', 'öğrenilen kanji'),
              stat('${app.cards.length}', 'destedeki kart'),
              stat('${app.writing.length}', 'yazılan kanji'),
              stat('${app.days.length}', 'çalışılan gün'),
            ]),
            const SizedBox(height: 14),
            Heatmap(days: app.days),
          ]),
        ),
        section('Arka plan', [
          LayoutBuilder(builder: (context, c) {
            final cols = (c.maxWidth / 114).floor().clamp(2, 6).toInt();
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.15,
              children: [
                for (final b in backdrops)
                  Tap(
                    onTap: () => app.update((s) => s.background = b.id),
                    label: '${b.name} arka planı',
                    selected: app.background == b.id,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: app.background == b.id ? t.accent : t.line, width: app.background == b.id ? 3 : 1),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(children: [
                        Positioned.fill(child: Scenery(t: t, style: b.id)),
                        Positioned(
                          left: 7,
                          bottom: 7,
                          child: Container(
                            height: 26,
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            decoration: BoxDecoration(color: t.paper.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(999)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Text(b.name, style: S.text(t.ink, 13, weight: FontWeight.w600)),
                              const SizedBox(width: 5),
                              Opacity(opacity: 0.75, child: Text(b.jp, style: S.mincho(t.ink, size: 11))),
                            ]),
                          ),
                        ),
                      ]),
                    ),
                  ),
              ],
            );
          }),
        ]),
        section('Tema', [
          LayoutBuilder(builder: (context, c) {
            final cols = (c.maxWidth / 88).floor().clamp(3, 8).toInt();
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.95,
              children: [
                for (final p in themes)
                  Tap(
                    onTap: () => app.update((s) => s.themeId = p.id),
                    label: '${p.name} teması',
                    selected: p.id == app.themeId,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.sc.sky1, p.sc.sky2]),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.id == app.themeId ? t.accent : p.line2, width: p.id == app.themeId ? 2.5 : 1),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(p.kanji, style: S.kanji(p.ink, 28).copyWith(height: 1.15)),
                        const SizedBox(height: 4),
                        Container(width: 22, height: 4, decoration: BoxDecoration(color: p.fixedAccent ?? p.accents.first.$2, borderRadius: BorderRadius.circular(2))),
                        const SizedBox(height: 4),
                        Text(p.name, style: S.text(p.ink, 12, weight: p.id == app.themeId ? FontWeight.w600 : FontWeight.w400)),
                      ]),
                    ),
                  ),
              ],
            );
          }),
          if (t.p.accents.isNotEmpty)
            Row(children: [
              Text('Vurgu', style: S.text(t.ink, 16)),
              const Spacer(),
              Flexible(
                flex: 6,
                child: Wrap(alignment: WrapAlignment.end, spacing: 6, runSpacing: 6, children: [
                  for (var i = 0; i < t.p.accents.length; i++)
                    Tap(
                      onTap: () => app.update((s) => s.accent = i),
                      label: t.p.accents[i].$1,
                      selected: i == app.accent,
                      radius: 999,
                      child: Container(
                        width: 38,
                        height: 38,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: i == app.accent ? t.ink : Colors.transparent, width: 2)),
                        child: DecoratedBox(decoration: BoxDecoration(color: t.p.accents[i].$2, shape: BoxShape.circle)),
                      ),
                    ),
                ]),
              ),
            ]),
        ]),
        section('Çalışma', [
          Row(children: [
            Expanded(child: Text('Günlük yeni kanji', style: S.text(t.ink, 16))),
            Text('${app.dailyNew}', style: S.title(t.accent, 18)),
            const SizedBox(width: 10),
            _Stepper(
              onMinus: app.dailyNew > 1 ? () => app.update((s) => s.dailyNew--) : null,
              onPlus: app.dailyNew < 50 ? () => app.update((s) => s.dailyNew++) : null,
            ),
          ]),
          Row(children: [
            for (final n in const [3, 5, 10, 15, 20, 30]) ...[
              if (n != 3) const SizedBox(width: 8),
              Expanded(child: Pill('$n', height: 36, expand: true, selected: app.dailyNew == n, onTap: () => app.update((s) => s.dailyNew = n))),
            ],
          ]),
          if (app.dailyNew > 10)
            Text(
              'Günde ${app.dailyNew} yeni kanji, birkaç hafta içinde her gün yüzlerce tekrar demek. Tekrar birikirse uygulama yeni kanji sayısını kendiliğinden azaltır.',
              style: S.text(t.muted, 13),
            ),
          Text('Çalışılan seviye', style: S.text(t.ink, 16)),
          Segments<int>(value: app.level, onChanged: (v) => app.update((s) => s.level = v), options: [for (final l in levels) (l.lv, 'N${l.lv}')]),
          switchRow('Furigana (ふりがな)', app.furigana, (v) => app.update((s) => s.furigana = v)),
        ]),
        section('Kalem', [
          Segments<int>(value: app.penSize, onChanged: (v) => app.update((s) => s.penSize = v), options: const [(0, 'İnce'), (1, 'Orta'), (2, 'Kalın')]),
        ]),
        section('Ses', [
          Segments<int>(
            value: app.speechRate,
            onChanged: (v) {
              app.update((s) => s.speechRate = v);
              Speech.say('日本語を勉強します。', context: context);
            },
            options: [for (var i = 0; i < Speech.rateNames.length; i++) (i, Speech.rateNames[i])],
          ),
          switchRow('Okunuşu otomatik seslendir', app.autoSpeak, (v) => app.update((s) => s.autoSpeak = v)),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: () => Speech.say('日本語を勉強します。', context: context), child: Text('Dinle: 日本語を勉強します。', style: S.text(t.accent, 15))),
          ),
        ]),
        section('Hakkında', [
          Text(
            'Kanji listesi ve okunuşlar: KANJIDIC (EDRDG, CC BY-SA 4.0), kanji-data (MIT). JLPT seviyeleri: Jonathan Waller (CC BY). '
            'Yazılış sırası: KanjiVG, Ulrich Apel (CC BY-SA 3.0). Yazı tipleri: Klee One, BIZ UDPGothic, Noto Serif JP, Inter, JetBrains Mono, Source Serif 4 (SIL OFL 1.1).',
            style: S.text(t.muted, 13),
          ),
          Row(children: [
            Expanded(child: Text('Kanjidō 漢字道 · yapı ${Updater.build}', style: S.mono(t.muted, size: 12))),
            if (Updater.supported)
              TextButton(
                onPressed: () async {
                  final info = await Updater.check();
                  if (!context.mounted) return;
                  if (info != null) {
                    await UpdateScreen.open(context, info);
                  } else {
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('En güncel sürümü kullanıyorsun.')));
                  }
                },
                child: Text('Güncellemeleri denetle', style: S.text(t.accent, 14)),
              ),
          ]),
        ]),
      ]),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.onMinus, required this.onPlus});
  final VoidCallback? onMinus, onPlus;
  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    Widget b(IconData i, String l, VoidCallback? f) => Opacity(
          opacity: f == null ? 0.35 : 1,
          child: Tap(onTap: f, label: l, radius: 8, child: SizedBox(width: 46, height: 36, child: Icon(i, size: 20, color: t.ink))),
        );
    return Container(
      decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(9)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        b(Icons.remove, 'Azalt', onMinus),
        Container(width: 1, height: 20, color: t.ink.withValues(alpha: 0.15)),
        b(Icons.add, 'Artır', onPlus),
      ]),
    );
  }
}

/// Son haftaların çalışma ısı haritası.
class Heatmap extends StatelessWidget {
  const Heatmap({super.key, required this.days, this.weeks = 20});
  final Map<String, int> days;
  final int weeks;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: (weeks - 1) * 7 + today.weekday - 1));
    Color color(int n) {
      if (n <= 0) return t.ink.withValues(alpha: 0.08);
      final f = n >= 30 ? 1.0 : (n >= 15 ? 0.75 : (n >= 5 ? 0.5 : 0.28));
      return t.accent.withValues(alpha: 0.2 + 0.8 * f);
    }

    return Semantics(
      label: 'Çalışma takvimi: son $weeks haftada ${days.length} gün çalışıldı',
      child: ExcludeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          LayoutBuilder(builder: (context, c) {
            const gap = 3.0;
            final cell = ((c.maxWidth - gap * (weeks - 1)) / weeks).clamp(6.0, 16.0).toDouble();
            return Row(children: [
              for (var w = 0; w < weeks; w++) ...[
                if (w > 0) const SizedBox(width: gap),
                Column(children: [
                  for (var d = 0; d < 7; d++) ...[
                    if (d > 0) const SizedBox(height: gap),
                    Builder(builder: (_) {
                      final day = start.add(Duration(days: w * 7 + d));
                      return Container(
                        width: cell,
                        height: cell,
                        decoration: BoxDecoration(color: day.isAfter(today) ? Colors.transparent : color(days[dayKey(day)] ?? 0), borderRadius: BorderRadius.circular(3)),
                      );
                    }),
                  ],
                ]),
              ],
            ]);
          }),
          const SizedBox(height: 6),
          Row(children: [
            Text('Son $weeks hafta', style: S.text(t.muted, 12)),
            const Spacer(),
            Text('Az', style: S.text(t.muted, 11)),
            for (final n in const [0, 3, 10, 20, 40]) Container(width: 10, height: 10, margin: const EdgeInsets.only(left: 4), decoration: BoxDecoration(color: color(n), borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 4),
            Text('Çok', style: S.text(t.muted, 11)),
          ]),
        ]),
      ),
    );
  }
}

/// Profil resmi seçici: manzaralar, kültür ögeleri, sevilen kanji mührü.
class AvatarPickerScreen extends StatefulWidget {
  const AvatarPickerScreen({super.key});
  @override
  State<AvatarPickerScreen> createState() => _AvatarPickerScreenState();
}

class _AvatarPickerScreenState extends State<AvatarPickerScreen> {
  static const _fav = ['道', '心', '夢', '空', '花', '山', '月', '火', '水', '力', '愛', '風'];
  static const _landscapes = ['fuji', 'kyoto', 'miyajima', 'hokkaido', 'okinawa', 'tokyo'];
  static const _culture = ['tsuru', 'koi', 'daruma', 'chochin', 'sakura', 'seigaiha'];
  late Avatar _a = AppScope.read(context).avatar;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final learned = (app.cards.keys.toList()..sort()).where((c) => !_fav.contains(c)).take(24).toList();

    Widget grid(List<String> ids) => Wrap(spacing: 12, runSpacing: 14, children: [
          for (final id in ids)
            Tap(
              onTap: () => setState(() => _a = Avatar(id, _a.kanji, _a.tint)),
              label: avatarInfo[id]!.name,
              selected: _a.kind == id,
              radius: 16,
              child: SizedBox(
                width: 92,
                child: Column(children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _a.kind == id ? t.accent : Colors.transparent, width: 2.5)),
                    child: AvatarView(avatar: Avatar(id, _a.kanji, _a.tint), size: 70),
                  ),
                  const SizedBox(height: 5),
                  Text(avatarInfo[id]!.short, style: S.text(_a.kind == id ? t.ink : t.muted, 12, weight: _a.kind == id ? FontWeight.w600 : FontWeight.w400)),
                ]),
              ),
            ),
        ]);

    return SheetPage(
      title: 'Profil resmi',
      closeLabel: 'Vazgeç',
      maxWidth: 640,
      actions: [
        TintButton('Kaydet', onTap: () {
          app.update((s) => s.avatar = _a);
          Navigator.of(context).maybePop();
        }),
      ],
      child: Glass(
        radius: 30,
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: AvatarView(avatar: _a, size: 124)),
          const SizedBox(height: 8),
          Center(child: Text(_a.kind == 'kanji' ? '「${_a.kanji}」' : (avatarInfo[_a.kind]?.sub ?? ''), style: S.jp(t.muted, size: 14))),
          const SizedBox(height: 18),
          const Kicker('Manzaralar', jp: '風景'),
          const SizedBox(height: 12),
          grid(_landscapes),
          const SizedBox(height: 18),
          const Kicker('Kültür', jp: '文化'),
          const SizedBox(height: 12),
          grid(_culture),
          const SizedBox(height: 18),
          const Kicker('Sevdiğin kanji', jp: '好きな字'),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in [..._fav, ...learned])
              Tap(
                onTap: () => setState(() => _a = Avatar('kanji', c, _a.tint)),
                label: c,
                selected: _a.kind == 'kanji' && _a.kanji == c,
                radius: 12,
                child: Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.paper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _a.kind == 'kanji' && _a.kanji == c ? t.accent : t.line, width: _a.kind == 'kanji' && _a.kanji == c ? 2.5 : 1),
                  ),
                  child: Text(c, style: S.kanji(t.ink, 26).copyWith(height: 1.15)),
                ),
              ),
          ]),
          const SizedBox(height: 16),
          Text('Mühür rengi', style: S.text(t.muted, 13, weight: FontWeight.w500)),
          const SizedBox(height: 8),
          Wrap(spacing: 12, children: [
            for (final e in tints.entries)
              Tap(
                onTap: () => setState(() => _a = Avatar('kanji', _a.kanji, e.key)),
                label: e.value.name,
                selected: _a.tint == e.key,
                radius: 999,
                child: Container(
                  width: 42,
                  height: 42,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _a.tint == e.key ? t.ink : Colors.transparent, width: 2)),
                  child: DecoratedBox(decoration: BoxDecoration(color: e.value.bg, shape: BoxShape.circle, border: Border.all(color: e.value.ring))),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}
