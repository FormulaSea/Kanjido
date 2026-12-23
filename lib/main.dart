import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data.dart';
import 'screens/shell.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Db.load();
  final state = await AppState.load();
  runApp(AppScope(state: state, child: const KanjidoApp()));
}

String? _themeKey;
ThemeData? _theme;

/// iOS sürümüyle aynı yaylanan kaydırma. Android'in esneme efekti içeriği büyütüp
/// kartların bulanık arka planını kaydırıyordu; yaylanma ise gerçek kaydırma olduğu için
/// kartlar arka planla hizalı kalır.
class _Scroll extends MaterialScrollBehavior {
  const _Scroll();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics();
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}

class KanjidoApp extends StatelessWidget {
  const KanjidoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    // Tema yalnızca tema ya da vurgu değişince yeniden kurulur; her kayıtta değil
    // (yoksa her dokunuşta tüm uygulama tema geçişi animasyonuna girer).
    final key = '${app.themeId}/${app.accent}';
    if (key != _themeKey) {
      _themeKey = key;
      final scheme = ColorScheme.fromSeed(
        seedColor: t.accent,
        brightness: t.p.dark ? Brightness.dark : Brightness.light,
        surface: t.p.bg,
        primary: t.accent,
        onPrimary: Colors.white,
      );
      _theme = ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: t.p.bg,
        fontFamily: F.sans,
        splashFactory: InkRipple.splashFactory,
        textSelectionTheme: TextSelectionThemeData(cursorColor: t.accent),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: t.p.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: MaterialApp(
        title: 'Kanjidō',
        debugShowCheckedModeBanner: false,
        theme: _theme,
        scrollBehavior: const _Scroll(),
        home: const RootView(),
      ),
    );
  }
}
