import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanjido/data.dart';
import 'package:kanjido/main.dart';
import 'package:kanjido/mastery.dart';
import 'package:kanjido/planner.dart';
import 'package:kanjido/screens/shell.dart';
import 'package:kanjido/screens/update_screen.dart';
import 'package:kanjido/state.dart';
import 'package:kanjido/update.dart';
import 'package:kanjido/widgets/avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Arayüz testleri: iOS ile aynı akış ve metinler.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Db.load();
  });

  setUp(() => Nav.go(AppTab.today));

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<AppState> boot(WidgetTester tester, Size size, double dpr, {bool onboarded = true}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    if (onboarded) {
      state.update((s) {
        s.name = 'Deniz';
        s.autoSpeak = false;
      });
    }
    await tester.pumpWidget(AppScope(state: state, child: const KanjidoApp()));
    await tester.pumpAndSettle();
    return state;
  }

  testWidgets('günlük ders sonuna kadar ilerler ve kaldığı yerden sürer', (tester) async {
    final state = await boot(tester, const Size(1080, 2400), 2.75, onboarded: false);

    // İlk açılış: ad sorulur
    expect(find.text('Kanji yoluna hoş geldin'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Deniz');
    await tester.pump();
    await tap(tester, find.text('Başla'));
    expect(state.name, 'Deniz');
    expect(find.text('Hoş geldin, Deniz'), findsOneWidget);
    state.update((s) => s.autoSpeak = false);
    await tester.pumpAndSettle();

    await tap(tester, find.text('Başla'));
    expect(find.text('Öğren'), findsWidgets);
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
    expect(state.session!.step, SessionStep.review);
    expect(state.writingQueue().first.$2, WriteReason.today); // yazılmayanlar Yazılış sekmesinde

    // Yarıda bırak ve geri dön: aynı adımdan devam etmeli
    await tap(tester, find.byTooltip('Dersi kapat'));
    expect(find.text('Devam et'), findsOneWidget);
    await tap(tester, find.text('Devam et'));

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
    expect(find.text('Bugünlük tamam'), findsOneWidget); // ana sayfadaki ders kartı
    expect(state.streak, 1);
  });

  testWidgets('sekmeler, profil, arka plan ve tema', (tester) async {
    final state = await boot(tester, const Size(1080, 2400), 2.75);
    for (final tab in ['Seviyeler', 'Tekrar', 'Yazılış', 'Bugün']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }
    await tap(tester, find.byType(AvatarView).first);
    expect(find.text('Tema'), findsOneWidget);
    await tap(tester, find.byIcon(Icons.edit_outlined).first);
    await tester.enterText(find.byType(TextField), 'Kerem');
    await tap(tester, find.text('Kaydet'));
    expect(state.name, 'Kerem');
    await tap(tester, find.text('Bambu'));
    expect(state.background, 'bamboo');
    await tap(tester, find.text('Sakura').last);
    expect(state.themeId, 'sakura');
    await tap(tester, find.text('20'));
    expect(state.dailyNew, 20);
    await tap(tester, find.text('Kalın'));
    expect(state.penSize, 2);
    await tap(tester, find.text('Çok yavaş'));
    expect(state.speechRate, 0);
  });

  testWidgets('seviyeler: öğrenilenleri gizle ve kare boyutu', (tester) async {
    final state = await boot(tester, const Size(1080, 2400), 2.75);
    await tester.tap(find.text('Seviyeler').last);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Bilinenleri gizle'));
    expect(state.hideLearned, isTrue);
    await tap(tester, find.text('Bildiklerimi seç'));
    await tap(tester, find.text('日'));
    expect(state.status('日'), KanjiStatus.known);
    await tap(tester, find.text('日'));
    expect(state.status('日'), KanjiStatus.fresh);
    await tester.drag(find.byType(CustomScrollView).last, const Offset(0, 3000)); // başa dön
    await tester.pumpAndSettle();
    await tap(tester, find.text('Tümünü biliyorum'));
    await tap(tester, find.text('İşaretle'));
    expect(state.knownIn(5), 79);
    await tap(tester, find.text('Seçimi bitir'));
    final before = state.gridTile;
    await tap(tester, find.byIcon(Icons.add));
    expect(state.gridTile, greaterThan(before));
    await tap(tester, find.byIcon(Icons.remove));
    expect(state.gridTile, before);
  });

  for (final (name, size) in [('tablet dikey', const Size(1600, 2560)), ('tablet yatay', const Size(2560, 1600))]) {
    testWidgets('$name düzeni taşmadan açılır', (tester) async {
      await boot(tester, size, 2);
      for (final tab in ['Seviyeler', 'Tekrar', 'Yazılış', 'Bugün']) {
        await tester.tap(find.text(tab).first);
        await tester.pumpAndSettle();
      }
      await tap(tester, find.text('Başla'));
      await tap(tester, find.text('Sonraki kanji'));
      await tap(tester, find.byTooltip('Dersi kapat'));
      await tester.tap(find.text('Yazılış').first);
      await tester.pumpAndSettle();
      await tap(tester, find.text('İzle'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('güncelleme ekranı', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    state.update((s) => s.name = 'Deniz');
    await tester.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(home: UpdateScreen(info: const UpdateInfo(build: 9, url: 'https://example.com/a.apk', notes: 'Yenilikler', size: 23068672))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Yeni sürüm hazır'), findsOneWidget);
    expect(find.text('Şimdi güncelle'), findsOneWidget);
    expect(find.textContaining('22 MB'), findsOneWidget);
  });

  testWidgets('dizin: arama, satır filtresi, kelimeden kanjiye', (tester) async {
    await boot(tester, const Size(720, 1520), 2);
    await tap(tester, find.byIcon(Icons.search));
    await tap(tester, find.text('か'));
    expect(find.textContaining('あう ·'), findsNothing);
    await tester.enterText(find.byType(TextField), 'sirket');
    await tester.pumpAndSettle();
    await tap(tester, find.text('会社'));
    await tap(tester, find.textContaining('会  '));
    expect(find.text('Kanji detayı'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hareket azaltılmışsa geçişler anında biter', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await boot(tester, const Size(720, 1520), 2);
    Nav.go(AppTab.levels);
    await tester.pump();
    final fade = tester.widget<FadeTransition>(find.ancestor(of: find.text('Seviyeler').first, matching: find.byType(FadeTransition)).first);
    expect(fade.opacity.value, 1);
  });
}
