import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../update.dart';
import '../widgets/common.dart';
import 'levels.dart';
import 'practice.dart';
import 'review.dart';
import 'today.dart';
import 'update_screen.dart';

/// Ana kabuk: telefonda alt sekme çubuğu, tablette sol kenar menüsü.
class Shell extends StatefulWidget {
  const Shell({super.key});
  static final tab = ValueNotifier<int>(0);

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  static const _tabs = [
    (Icons.home_outlined, 'Bugün', '今日'),
    (Icons.layers_outlined, 'Seviyeler', '級'),
    (Icons.repeat_rounded, 'Tekrar', '復'),
    (Icons.edit_outlined, 'Yazılış', '書'),
  ];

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
    final t = AppScope.of(context).t;
    final wide = isWide(context);
    return ValueListenableBuilder<int>(
      valueListenable: Shell.tab,
      builder: (context, index, _) {
        // Sekmeler her açılışta yeniden kurulur: tekrar kuyruğu gibi veriler hep güncel olur.
        final body = KeyedSubtree(
          key: ValueKey(index),
          child: switch (index) {
            1 => const LevelsScreen(),
            2 => const ReviewScreen(),
            3 => const PracticeScreen(),
            _ => const TodayScreen(),
          },
        );
        if (wide) {
          return Scaffold(
            backgroundColor: t.p.bg,
            body: Row(children: [
              Container(
                width: 96,
                decoration: BoxDecoration(border: Border(right: BorderSide(color: t.p.line))),
                child: SafeArea(
                  right: false,
                  child: Column(children: [
                    const SizedBox(height: 18),
                    const Logo(),
                    const SizedBox(height: 28),
                    for (var i = 0; i < _tabs.length; i++) _railItem(t, i, index),
                  ]),
                ),
              ),
              Expanded(child: body),
            ]),
          );
        }
        return Scaffold(
          backgroundColor: t.p.bg,
          body: body,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(color: t.p.bg, border: Border(top: BorderSide(color: t.p.line))),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Row(children: [for (var i = 0; i < _tabs.length; i++) Expanded(child: _navItem(t, i, index))]),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _navItem(Kt t, int i, int index) => Semantics(
        selected: i == index,
        button: true,
        label: _tabs[i].$2,
        child: InkWell(
          onTap: () => Shell.tab.value = i,
          child: ExcludeSemantics(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 52,
                height: 28,
                decoration: BoxDecoration(color: i == index ? t.p.surface2 : null, borderRadius: BorderRadius.circular(10)),
                child: Icon(_tabs[i].$1, size: 21, color: i == index ? t.p.ink : t.p.sl),
              ),
              const SizedBox(height: 4),
              Text(_tabs[i].$2, style: S.nav(i == index ? t.p.ink : t.p.sl, i == index)),
            ]),
          ),
        ),
      );

  Widget _railItem(Kt t, int i, int index) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Semantics(
          selected: i == index,
          button: true,
          label: _tabs[i].$2,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Shell.tab.value = i,
            child: ExcludeSemantics(
              child: SizedBox(
                width: 80,
                child: Column(children: [
                  Container(
                    width: 56,
                    height: 34,
                    decoration: BoxDecoration(color: i == index ? t.p.surface2 : null, borderRadius: BorderRadius.circular(12)),
                    child: Icon(_tabs[i].$1, size: 22, color: i == index ? t.p.ink : t.p.sl),
                  ),
                  const SizedBox(height: 4),
                  Text(_tabs[i].$2, style: S.nav(i == index ? t.p.ink : t.p.sl, i == index)),
                  Text(_tabs[i].$3, style: S.mincho(i == index ? t.accent : t.p.line2, size: 10)),
                ]),
              ),
            ),
          ),
        ),
      );
}
