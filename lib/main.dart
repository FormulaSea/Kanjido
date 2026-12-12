import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data.dart';
import 'screens/shell.dart';
import 'screens/welcome.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Db.load();
  final state = await AppState.load();
  runApp(AppScope(state: state, child: const KanjidoApp()));
}

class KanjidoApp extends StatelessWidget {
  const KanjidoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = app.t;
    final scheme = ColorScheme.fromSeed(
      seedColor: t.accent,
      brightness: t.p.dark ? Brightness.dark : Brightness.light,
      surface: t.p.bg,
      primary: t.p.ink,
      onPrimary: t.p.onPrimary,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: t.p.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: MaterialApp(
        title: 'Kanjidō',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: scheme,
          scaffoldBackgroundColor: t.p.bg,
          fontFamily: F.sans,
          splashFactory: InkRipple.splashFactory,
          textSelectionTheme: TextSelectionThemeData(cursorColor: t.accent),
        ),
        home: app.onboarded ? const Shell() : const WelcomeScreen(),
      ),
    );
  }
}
