import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanjido/data.dart';
import 'package:kanjido/main.dart';
import 'package:kanjido/planner.dart';
import 'package:kanjido/state.dart';
import 'package:kanjido/widgets/avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Günlük dersin baştan sona çalıştığını doğrular: Öğren → Yaz → Tekrar → Test → Bitti.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Db.load();
  });

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  testWidgets('günlük ders sonuna kadar ilerler ve kaldığı yerden sürer', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    await tester.pumpWidget(AppScope(state: state, child: const KanjidoApp()));
    await tester.pumpAndSettle();

    // İlk açılış: ad sorulur
    expect(find.text('Kanji yoluna hoş geldin'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Deniz');
    await tester.pump();
    await tap(tester, find.text('Başla'));
    expect(state.name, 'Deniz');
    expect(find.text('Hoş geldin, Deniz'), findsOneWidget);
    state.update((s) => s.autoSpeak = false);
    await tester.pumpAndSettle();

    await tap(tester, find.text('Bugünkü çalışmaya başla'));
    expect(find.text('Bugünkü ders'), findsOneWidget);
    final kanji = state.session!.kanji;
    expect(kanji.length, state.dailyNew);

    // Öğren
    for (var i = 0; i < kanji.length - 1; i++) {
      await tap(tester, find.text('Sonraki kanji'));
    }
    await tap(tester, find.text('Yazmaya geç'));
    expect(state.session!.step, SessionStep.write);
    expect(state.cards.keys, containsAll(kanji));

    // Yaz (geç)
    for (var i = 0; i < kanji.length; i++) {
      await tap(tester, find.text('Geç'));
    }
    expect(state.writingQueue().first.$2, WriteReason.today); // yazılmayanlar Yazılış sekmesinde
    expect(state.session!.step, SessionStep.review);

    // Yarıda bırak ve geri dön: aynı adımdan devam etmeli
    await tap(tester, find.byTooltip('Kapat'));
    expect(find.text('Bugünkü çalışmaya devam et'), findsOneWidget);
    await tap(tester, find.text('Bugünkü çalışmaya devam et'));

    // Tekrar: bugünün kanjileri destede
    var seen = 0;
    while (find.text('Göster').evaluate().isNotEmpty) {
      await tap(tester, find.text('Göster'));
      await tap(tester, find.text('Bildim'));
      seen++;
      expect(seen, lessThan(100));
    }
    expect(seen, greaterThanOrEqualTo(kanji.length));
    await tap(tester, find.text('Devam'));
    expect(state.session!.step, SessionStep.quiz);

    // Test
    var q = 0;
    while (find.text('Dersi bitir').evaluate().isEmpty) {
      final opt = find.descendant(of: find.byType(GridView), matching: find.byType(InkWell)).first;
      await tap(tester, opt);
      final next = find.text('Sonraki').evaluate().isNotEmpty ? find.text('Sonraki') : find.text('Sonucu gör');
      await tap(tester, next);
      q++;
      expect(q, lessThan(20));
    }
    expect(q, greaterThan(0));
    await tap(tester, find.text('Dersi bitir'));
    expect(state.session!.step, SessionStep.done);
    expect(find.text('Bugünlük tamam'), findsOneWidget);

    await tap(tester, find.text('Ana sayfaya dön'));
    expect(find.text('Bugünlük tamam'), findsOneWidget); // ana sayfadaki düğme
    expect(state.streak, 1);
  });

  testWidgets('sekmeler ve profil açılır', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    state.update((s) {
      s.name = 'Deniz';
      s.autoSpeak = false;
    });
    await tester.pumpWidget(AppScope(state: state, child: const KanjidoApp()));
    await tester.pumpAndSettle();

    for (final tab in ['Seviyeler', 'Tekrar', 'Yazılış', 'Bugün']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byType(AvatarView).first);
    await tester.pumpAndSettle();
    expect(find.text('Tema'), findsOneWidget);
    await tap(tester, find.byIcon(Icons.edit_outlined));
    await tester.enterText(find.byType(TextField), 'Kerem');
    await tap(tester, find.text('Kaydet'));
    expect(state.name, 'Kerem');
    await tap(tester, find.text('Sakura'));
    expect(state.themeId, 'sakura');
  });
}
