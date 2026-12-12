import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import 'levels.dart';
import 'practice.dart';
import 'review.dart';
import 'today.dart';

/// Alt sekme çubuğu olan ana kabuk: Bugün · Seviyeler · Tekrar · Yazılış.
class Shell extends StatefulWidget {
  const Shell({super.key});
  static final tab = ValueNotifier<int>(0);

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  static const _tabs = [
    (Icons.home_outlined, 'Bugün'),
    (Icons.layers_outlined, 'Seviyeler'),
    (Icons.repeat_rounded, 'Tekrar'),
    (Icons.edit_outlined, 'Yazılış'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    return ValueListenableBuilder<int>(
      valueListenable: Shell.tab,
      builder: (context, index, _) {
        // Sekmeler her açılışta yeniden kurulur: tekrar kuyruğu gibi veriler hep güncel olur.
        final body = switch (index) {
          1 => const LevelsScreen(),
          2 => const ReviewScreen(),
          3 => const PracticeScreen(),
          _ => const TodayScreen(),
        };
        return Scaffold(
          backgroundColor: t.p.bg,
          body: KeyedSubtree(key: ValueKey(index), child: body),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(color: t.p.bg, border: Border(top: BorderSide(color: t.p.line))),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Row(children: [
                  for (var i = 0; i < _tabs.length; i++)
                    Expanded(
                      child: Semantics(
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
                      ),
                    ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}
