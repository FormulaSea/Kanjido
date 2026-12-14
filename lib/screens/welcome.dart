import 'package:flutter/material.dart';

import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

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
      s.name = name.length > 24 ? name.substring(0, 24) : name;
      s.level = _level;
      s.dailyNew = _daily;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).t;
    final ready = _name.text.trim().isNotEmpty;
    Widget label(String s) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(s, style: S.text(t.muted, 13, weight: FontWeight.w500)));
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Glass(
              radius: 36,
              padding: const EdgeInsets.all(28),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  const LogoMark(),
                  const SizedBox(width: 10),
                  Text('Kanjidō', style: S.title(t.ink, 20)),
                  const SizedBox(width: 6),
                  Text('漢字道', style: S.mincho(t.muted, size: 13)),
                ]),
                const SizedBox(height: 18),
                Text('ようこそ', style: S.mincho(t.accent, size: 14)),
                const SizedBox(height: 6),
                Semantics(header: true, child: Text('Kanji yoluna hoş geldin', style: S.title(t.ink, 30))),
                const SizedBox(height: 22),
                label('Adın'),
                TextField(
                  controller: _name,
                  autofocus: true,
                  maxLength: 24,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _start(),
                  style: S.text(t.ink, 18),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'Adın',
                    filled: true,
                    fillColor: t.paper,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: t.accent, width: 1.5)),
                  ),
                ),
                const SizedBox(height: 18),
                label('Nereden başlıyorsun?'),
                Segments<int>(value: _level, onChanged: (v) => setState(() => _level = v), options: [for (final l in levels) (l.lv, 'N${l.lv}')]),
                const SizedBox(height: 4),
                Text(levels.firstWhere((l) => l.lv == _level).name, style: S.text(t.muted, 13)),
                const SizedBox(height: 18),
                label('Günde kaç yeni kanji?'),
                Segments<int>(value: _daily, onChanged: (v) => setState(() => _daily = v), options: const [(3, '3 · rahat'), (5, '5 · dengeli'), (10, '10 · yoğun'), (20, '20')]),
                const SizedBox(height: 24),
                TintButton('Başla', big: true, expand: true, onTap: ready ? _start : null),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
