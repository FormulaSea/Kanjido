import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../update.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/scenery.dart';
import 'levels.dart';
import 'profile.dart';
import 'review.dart';
import 'today.dart';
import 'update_screen.dart';
import 'welcome.dart';
import 'write.dart';

enum AppTab { today, levels, review, write }

extension AppTabInfo on AppTab {
  String get title => const ['Bugün', 'Seviyeler', 'Tekrar', 'Yazılış'][index];
  String get jp => const ['今日', '級', '復', '書'][index];
  IconData get icon => const [Icons.home_outlined, Icons.layers_outlined, Icons.repeat_rounded, Icons.edit_outlined][index];
}

/// Gezinme: sekme ve Yazılış'a gönderilen kanjiler.
class Nav {
  static final tab = ValueNotifier<AppTab>(AppTab.today);
  static final writeChars = ValueNotifier<List<String>?>(null);

  static void go(AppTab t, {List<String>? write}) {
    writeChars.value = write;
    tab.value = t;
  }

  static void profile(BuildContext context) => Navigator.of(context).push(route(const ProfileScreen()));
}

/// Kök: manzaralı arka plan; ilk açılışta hoş geldin, sonra sekmeli kabuk.
class RootView extends StatelessWidget {
  const RootView({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    return ValueListenableBuilder<AppTab>(
      valueListenable: Nav.tab,
      builder: (context, tab, _) {
        final list = Db.ofLevel(app.level);
        final progress = list.isEmpty ? 0.0 : app.knownIn(app.level) / list.length;
        final onToday = tab == AppTab.today || !app.onboarded;
        return Scaffold(
          backgroundColor: t.p.bg,
          body: GlassBackdrop(
            signature: Object.hash(t.p, app.background, onToday, tab == AppTab.today && app.onboarded, progress, app.level),
            background: ColoredBox(
              color: t.p.bg,
              child: Opacity(
                opacity: onToday ? 1 : 0.55,
                child: Scenery(t: t, style: app.background, showPath: tab == AppTab.today && app.onboarded, progress: progress, level: app.level),
              ),
            ),
            child: app.onboarded ? const Shell() : const WelcomeScreen(),
          ),
        );
      },
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  AppTab _last = Nav.tab.value;
  double _dir = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdate());
  }

  Future<void> _checkUpdate() async {
    if (Updater.shownThisLaunch) return;
    final info = await Updater.check();
    if (info == null || !mounted) return;
    Updater.shownThisLaunch = true;
    await UpdateScreen.open(context, info);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppTab>(
      valueListenable: Nav.tab,
      builder: (context, tab, _) {
        // Sekme, çubuktaki yönüne göre sağdan ya da soldan gelir.
        if (tab != _last) {
          _dir = tab.index > _last.index ? 1 : -1;
          _last = tab;
        }
        final body = Enter(
          key: ValueKey(tab),
          from: Offset(28 * _dir, 0),
          child: switch (tab) {
            AppTab.levels => const LevelsScreen(),
            AppTab.review => const ReviewScreen(),
            AppTab.write => ValueListenableBuilder<List<String>?>(
                valueListenable: Nav.writeChars,
                builder: (_, chars, __) => WriteScreen(key: ValueKey(chars?.join() ?? ''), chars: chars),
              ),
            AppTab.today => const TodayScreen(),
          },
        );
        if (isWide(context)) {
          return Row(children: [
            SafeArea(right: false, child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 0, 16), child: Sidebar(tab: tab))),
            Expanded(child: body),
          ]);
        }
        // İçerik çubuğun altından akar; çubuk yüzer. Kaydırılan sayfalar son öğeyi
        // çubuğun üstünde bırakmak için alt boşluğu MediaQuery'den alır.
        final mq = MediaQuery.of(context);
        final safe = mq.padding.bottom;
        return Stack(children: [
          Positioned.fill(
            child: MediaQuery(
              data: mq.copyWith(padding: mq.padding.copyWith(bottom: safe + TabBarGlass.height + 6 + 10)),
              child: body,
            ),
          ),
          Positioned(left: 16, right: 16, bottom: safe + 6, child: TabBarGlass(tab: tab)),
        ]);
      },
    );
  }
}

/// Tablet: yüzen cam kenar menüsü.
class Sidebar extends StatelessWidget {
  const Sidebar({super.key, required this.tab});
  final AppTab tab;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    return SizedBox(
      width: 240,
      child: Glass(
        radius: 32,
        floating: true,
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Row(children: [
              const LogoMark(),
              const SizedBox(width: 10),
              Flexible(child: Text('Kanjidō', maxLines: 1, overflow: TextOverflow.ellipsis, style: S.title(t.ink, 19))),
              const SizedBox(width: 6),
              Text('漢字道', style: S.mincho(t.muted, size: 12)),
            ]),
          ),
          for (final item in AppTab.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Tap(
                onTap: () => Nav.go(item),
                label: item.title,
                selected: tab == item,
                child: AnimatedContainer(
                  duration: Motion.of(context, Motion.quick),
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(color: tab == item ? t.sel : t.sel.withValues(alpha: 0), borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    SizedBox(width: 24, child: Icon(item.icon, size: 20, color: tab == item ? t.accent : t.muted)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: S.text(t.ink, 16, weight: tab == item ? FontWeight.w600 : FontWeight.w400))),
                    Text(item.jp, style: S.mincho(t.muted, size: 12)),
                  ]),
                ),
              ),
            ),
          const Spacer(),
          Tap(
            onTap: () => Nav.profile(context),
            label: 'Profil ve ayarlar',
            radius: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: t.sel.withValues(alpha: t.p.dark ? 0.08 : 0.4), borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                AvatarView(avatar: app.avatar, size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: S.text(t.ink, 15, weight: FontWeight.w600)),
                    Text('N${app.level} · ${levels.firstWhere((l) => l.lv == app.level).name}', style: S.text(t.muted, 12)),
                  ]),
                ),
                Icon(Icons.settings_outlined, size: 20, color: t.muted),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Telefon: yüzen cam sekme çubuğu.
class TabBarGlass extends StatelessWidget {
  const TabBarGlass({super.key, required this.tab});
  final AppTab tab;
  static const height = 64.0;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return Glass(
      stadium: true,
      floating: true,
      padding: const EdgeInsets.all(6),
      child: Stack(children: [
        // Seçim kapsülü yeni sekmeye kayar.
        Positioned.fill(
          child: AnimatedAlign(
            duration: Motion.of(context),
            curve: Motion.curve,
            alignment: Alignment(tab.index * 2 / (AppTab.values.length - 1) - 1, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / AppTab.values.length,
              heightFactor: 1,
              child: DecoratedBox(decoration: BoxDecoration(color: t.sel, borderRadius: BorderRadius.circular(999))),
            ),
          ),
        ),
        Row(children: [
        for (final item in AppTab.values)
          Expanded(
            child: Tap(
              onTap: () => Nav.go(item),
              label: item.title,
              selected: tab == item,
              radius: 999,
              child: SizedBox(
                height: 52,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(item.icon, size: 20, color: tab == item ? t.accent : t.ink),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(item.title, maxLines: 1, style: S.text(tab == item ? t.accent : t.ink, 11, weight: tab == item ? FontWeight.w600 : FontWeight.w400)),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}
