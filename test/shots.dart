import 'package:kanjido/widgets/glass.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanjido/data.dart';
import 'package:kanjido/fsrs.dart';
import 'package:kanjido/main.dart';
import 'package:kanjido/planner.dart';
import 'package:kanjido/screens/shell.dart';
import 'package:kanjido/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ekran görüntüleri: gerçek yazı tipleriyle çizer, build/shots altına yazar.
/// Yalnızca SHOTS=1 iken çalışır (CI'daki "shots" işi).
void main() {
  if (Platform.environment['SHOTS'] != '1') return;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Db.load();
    final fonts = <String, List<String>>{
      'Inter': ['Inter-Regular', 'Inter-Medium', 'Inter-SemiBold'],
      'InterTight': ['InterTight-Medium', 'InterTight-SemiBold'],
      'JetBrainsMono': ['JetBrainsMono-Medium', 'JetBrainsMono-SemiBold'],
      'SourceSerif4': ['SourceSerif4-Regular', 'SourceSerif4-Italic'],
      'KleeOne': ['KleeOne-Regular', 'KleeOne-SemiBold'],
      'BIZUDPGothic': ['BIZUDPGothic-Regular', 'BIZUDPGothic-Bold'],
      'NotoSerifJP': ['NotoSerifJP-SemiBold'],
    };
    for (final e in fonts.entries) {
      final l = FontLoader(e.key);
      for (final f in e.value) {
        l.addFont(rootBundle.load('assets/fonts/$f.ttf'));
      }
      await l.load();
    }
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  Future<void> shot(WidgetTester tester, String name, {bool settle = true}) async {
    for (var i = 0; settle && i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
      await tester.pump(const Duration(milliseconds: 600));
    }
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final img = await b.toImage(pixelRatio: 1.6);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      final f = File('build/shots/$name.png')..createSync(recursive: true);
      f.writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Future<AppState> boot(WidgetTester tester, Size size, String theme, String bg) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    final now = DateTime.now();
    state.update((s) {
      s.name = 'Kerem';
      s.autoSpeak = false;
      s.themeId = theme;
      s.background = bg;
      s.days[dayKey(now)] = 12;
    });
    final list = Planner.nextNew({}, 5, 23);
    state.introduce(list);
    for (final c in list.take(6)) {
      state.review(c, Mark.good);
    }
    Nav.go(AppTab.today);
    await tester.pumpWidget(RepaintBoundary(key: const ValueKey('shot'), child: AppScope(state: state, child: const KanjidoApp())));
    return state;
  }

  for (final (dev, size) in const [('phone', Size(411, 891)), ('small', Size(360, 740)), ('tablet', Size(1180, 820))]) {
    testWidgets(dev, (tester) async {
      await boot(tester, size, dev == 'small' ? 'ivory' : 'momiji', dev == 'small' ? 'mountain' : 'torii');
      await shot(tester, '$dev-1today');
      Nav.go(AppTab.levels);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      await shot(tester, '$dev-2mid', settle: false);
      await shot(tester, '$dev-2levels');
      Nav.go(AppTab.review);
      await shot(tester, '$dev-3review');
      await tester.tap(find.text('Göster'));
      await shot(tester, '$dev-4revealed');
      Nav.go(AppTab.write);
      await shot(tester, '$dev-5write');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await shot(tester, '$dev-6write2');
      Nav.go(AppTab.today);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byIcon(Icons.search));
      await shot(tester, '$dev-7index');
      await tester.enterText(find.byType(TextField), 'su');
      await shot(tester, '$dev-8search');
      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Başla'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      await shot(tester, '$dev-9mid', settle: false);
      await shot(tester, '$dev-9session');
      // Ders ekranında bulanık kopya gerçekten hazır olmalı.
      for (final e in find.byType(GlassBackdrop, skipOffstage: false).evaluate()) {
        final st = (e as StatefulElement).state as GlassBackdropState;
        // ignore: avoid_print
        print('CAM $dev ${st.image.value}');
      }
    });
  }
}
