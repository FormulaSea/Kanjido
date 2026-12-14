import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../update.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/scenery.dart';

/// Yeni sürüm gelince açılan tam ekran.
class UpdateScreen extends StatefulWidget {
  const UpdateScreen({super.key, required this.info});
  final UpdateInfo info;

  static Future<void> open(BuildContext context, UpdateInfo info) =>
      Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => UpdateScreen(info: info)));

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {
  double? _progress;
  String? _error;
  String? _path;

  Future<void> _run() async {
    setState(() {
      _error = null;
      _progress = 0;
    });
    try {
      _path ??= await Updater.download(widget.info, (p) {
        if (mounted) setState(() => _progress = p);
      });
      final err = await Updater.install(_path!);
      if (mounted) {
        setState(() {
          _progress = null;
          _error = err == null ? null : 'Kurulum açılamadı: $err';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _progress = null;
          _error = 'İndirilemedi. İnternet bağlantını kontrol edip tekrar dene.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final mb = widget.info.size > 0 ? ' · ${(widget.info.size / 1048576).toStringAsFixed(0)} MB' : '';
    final busy = _progress != null;
    return Scaffold(
      backgroundColor: t.p.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 24), children: [
              Row(children: [
                const LogoMark(),
                const SizedBox(width: 10),
                Text('Kanjidō', style: TextStyle(fontFamily: F.display, fontWeight: FontWeight.w600, fontSize: 18, color: t.p.ink)),
                const Spacer(),
                if (!busy)
                  IconButton(tooltip: 'Sonra', icon: Icon(Icons.close, color: t.p.ink), onPressed: () => Navigator.of(context).maybePop()),
              ]),
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: t.p.paper, border: Border.all(color: t.p.line)),
                  child: SizedBox(height: 230, child: Scenery(t: t, style: app.background, showPath: true, progress: 1, level: app.level)),
                ),
              ),
              const SizedBox(height: 22),
              Text('新しい版', style: S.mincho(t.accent, size: 14)),
              const SizedBox(height: 6),
              Semantics(header: true, child: Text('Yeni sürüm hazır', style: S.page(t.p.ink))),
              const SizedBox(height: 6),
              Text('Yapı ${Updater.build} → ${widget.info.build}$mb', style: S.mono(t.p.muted)),
              if (widget.info.notes.isNotEmpty) ...[
                const SizedBox(height: 16),
                Glass(radius: 20, padding: const EdgeInsets.all(16), child: Text(widget.info.notes, style: S.body(t.p.ink))),
              ],
              const SizedBox(height: 22),
              if (busy) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(value: _progress == 0 ? null : _progress, minHeight: 6, backgroundColor: t.p.line, color: t.accent),
                ),
                const SizedBox(height: 8),
                Text(_progress! >= 1 ? 'Kurulum açılıyor…' : 'İndiriliyor… %${(_progress! * 100).round()}', style: S.meta(t.p.muted)),
              ] else ...[
                if (_error != null) ...[Text(_error!, style: S.meta(t.p.bad)), const SizedBox(height: 10)],
                TintButton(_path == null ? 'Şimdi güncelle' : 'Kurulumu yeniden aç', big: true, expand: true, icon: Icons.system_update_alt, onTap: _run),
                const SizedBox(height: 6),
                Center(child: TextButton(onPressed: () => Navigator.of(context).maybePop(), child: Text('Sonra', style: S.text(t.accent, 15)))),
              ],
              const SizedBox(height: 12),
              Text('İlerlemen korunur.', textAlign: TextAlign.center, style: S.label(t.p.sl)),
            ]),
          ),
        ),
      ),
    );
  }
}
