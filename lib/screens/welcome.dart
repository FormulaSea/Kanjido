import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/mountain_map.dart';

/// İlk açılış: ad, başlangıç seviyesi, günlük yeni kanji.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _name = TextEditingController();
  int _level = 5;
  int _daily = 5;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _start() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    AppScope.read(context).update((s) {
      s.name = name;
      s.level = _level;
      s.dailyNew = _daily;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final ready = _name.text.trim().isNotEmpty;
    return Scaffold(
      backgroundColor: t.p.bg,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 28), children: [
          Row(children: [
            const Logo(),
            const SizedBox(width: 10),
            Text('Kanjidō', style: TextStyle(fontFamily: F.display, fontWeight: FontWeight.w600, fontSize: 18, color: t.p.ink)),
            const SizedBox(width: 6),
            Text('漢字道', style: S.mincho(t.p.muted)),
          ]),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: DecoratedBox(
              decoration: BoxDecoration(color: t.p.paper, border: Border.all(color: t.p.line)),
              child: const MountainMap(level: 5, progress: 0),
            ),
          ),
          const SizedBox(height: 20),
          Text('ようこそ', style: S.mincho(t.accent, size: 14)),
          const SizedBox(height: 6),
          Semantics(header: true, child: Text('Kanji yoluna hoş geldin', style: S.page(t.p.ink))),
          const SizedBox(height: 22),
          Text('Adın', style: S.label(t.p.muted)),
          const SizedBox(height: 6),
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 24,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _start(),
            style: S.sub(t.p.ink),
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: t.p.paper,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: t.p.line2)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: t.p.ink, width: 1.5)),
            ),
          ),
          const SizedBox(height: 18),
          Text('Nereden başlıyorsun?', style: S.label(t.p.muted)),
          const SizedBox(height: 6),
          Segmented<int>(
            mono: true,
            value: _level,
            onChanged: (v) => setState(() => _level = v),
            options: [for (final l in levels) (l.lv, 'N${l.lv}')],
          ),
          const SizedBox(height: 4),
          Text(levels.firstWhere((l) => l.lv == _level).name, style: S.meta(t.p.muted)),
          const SizedBox(height: 16),
          Text('Günde kaç yeni kanji?', style: S.label(t.p.muted)),
          const SizedBox(height: 6),
          Segmented<int>(
            value: _daily,
            onChanged: (v) => setState(() => _daily = v),
            options: const [(3, '3 · rahat'), (5, '5 · dengeli'), (10, '10 · yoğun')],
          ),
          const SizedBox(height: 26),
          Btn('Başla', big: true, expand: true, onTap: ready ? _start : null),
        ]),
      ),
    );
  }
}
