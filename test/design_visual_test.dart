import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salah_path/screens/azkar_categories_screen.dart';
import 'package:salah_path/screens/azkar_reader_screen.dart';
import 'package:salah_path/services/azkar_service.dart';
import 'package:salah_path/theme/app_theme.dart';

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Widget _app(Widget home, {ThemeMode mode = ThemeMode.light}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: home,
    );

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  setUpAll(() async {
    await _loadFont('Cairo', [
      'assets/google_fonts/Cairo-Regular.ttf',
      'assets/google_fonts/Cairo-Medium.ttf',
      'assets/google_fonts/Cairo-SemiBold.ttf',
      'assets/google_fonts/Cairo-Bold.ttf',
    ]);
    await _loadFont('Amiri', ['assets/fonts/Amiri-Regular.ttf']);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      await _loadFont('MaterialIcons', [
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
    }
  });

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }

  testWidgets('dataset matches the index', (tester) async {
    await tester.runAsync(() async {
      final cats = await AzkarService.categories();
      expect(cats.length, 27);
      var total = 0;
      for (final c in cats) {
        final entries = await AzkarService.entries(c);
        expect(entries.length, c.count, reason: c.title);
        total += entries.length;
      }
      expect(total, 320);
    });
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('azkar categories ${mode.name}', (tester) async {
      phone(tester);
      await tester.pumpWidget(_app(
        const Scaffold(
            body: SafeArea(bottom: false, child: AzkarCategoriesScreen())),
        mode: mode,
      ));
      await _settle(tester);
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/azkar_categories_${mode.name}.png'));
    });
  }

  testWidgets('azkar reader', (tester) async {
    phone(tester);
    final first =
        (await tester.runAsync(AzkarService.categories))!.first;
    await tester.pumpWidget(_app(AzkarReaderScreen(category: first)));
    await _settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/azkar_reader.png'));
  });
}
