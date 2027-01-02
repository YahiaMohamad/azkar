import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salah_path/screens/done_screen.dart';
import 'package:salah_path/services/insider.dart';
import 'package:salah_path/screens/feedback_screen.dart';
import 'package:salah_path/services/catalog.dart';
import 'package:salah_path/services/account.dart';
import 'package:salah_path/screens/signin_screen.dart';
import 'package:salah_path/screens/publisher_screen.dart';
import 'package:salah_path/screens/apps_screen.dart';
import 'package:salah_path/screens/settings_screen.dart';
import 'package:salah_path/screens/search_screen.dart';
import 'package:salah_path/screens/home_screen.dart';
import 'package:salah_path/screens/onboarding_screen.dart';
import 'package:salah_path/screens/opening_screen.dart';
import 'package:salah_path/screens/reader_screen.dart';
import 'package:salah_path/services/display.dart';
import 'package:salah_path/services/library.dart';
import 'package:salah_path/services/platform.dart';
import 'package:salah_path/services/store.dart';
import 'package:salah_path/services/updater.dart';
import 'package:salah_path/theme/app_theme.dart';
import 'package:salah_path/widgets/brand.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screenshots are only compared on the machine that made them: set SHOTS=1.
final _shots = Platform.environment['SHOTS'] == '1';

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

late Map<int, CategoryInfo> _library;

Widget _app(Widget home, {ThemeMode mode = ThemeMode.light}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: mode,
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  builder: (context, child) =>
      Directionality(textDirection: TextDirection.rtl, child: child!),
  home: home,
);

Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await tester.pumpAndSettle();
  if (_shots) {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('shots/$name.png'),
    );
  }
}

Future<void> _prefs([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues({
    // A saved catalogue, so tests don't wait on the asset bundle.
    'catalog': File('assets/catalog/apps.json').readAsStringSync(),
    ...values,
  });
  await Store.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('Plex', [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
        'assets/fonts/IBMPlexSansArabic-$w.ttf',
    ]);
    await _loadFont('Scheherazade', [
      for (final w in ['Regular', 'Medium', 'Bold'])
        'assets/fonts/ScheherazadeNew-$w.ttf',
    ]);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      await _loadFont('MaterialIcons', [
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Native.channel, (call) async => null);
    _library = await loadLibrary();
    clock = () => DateTime(2026, 12, 26, 7, 9);
  });

  group('data', () {
    test('matches the index', () {
      expect(_library.length, 27);
      var total = 0;
      for (final info in _library.values) {
        expect(info.count, info.category.count, reason: info.title);
        total += info.count;
      }
      expect(total, 320);
    });

    test('every entry is clean on screen', () {
      final latin = RegExp('[A-Za-z]');
      final western = RegExp('[0-9]');
      final glued = RegExp('حِيمِ[\u0621-\u064A\u0671]');
      for (final info in _library.values) {
        for (final e in info.entries) {
          final t = displayText(e.text);
          expect(glued.hasMatch(t.body), isFalse, reason: 'basmala ${e.id}');
          expect(
            western.hasMatch('${t.body}${t.reference}'),
            isFalse,
            reason: 'digits ${e.id}',
          );
          if (e.fadl == null) continue;
          final f = parseFadl(e.fadl!);
          final all = '${f.body} ${f.sources.join(' ')}';
          expect(all.contains('فتح الموقع'), isFalse, reason: '${e.id}');
          expect(latin.hasMatch(all), isFalse, reason: 'latin ${e.id}: $all');
          expect(western.hasMatch(all), isFalse, reason: 'digits ${e.id}');
          expect(f.body, isNotEmpty, reason: 'body ${e.id}');
          expect(f.sources, isNotEmpty, reason: 'sources ${e.id}');
        }
      }
    });

    test('plurals', () {
      expect(adhkar(1), 'ذكر واحد');
      expect(adhkar(2), 'ذكرين');
      expect(adhkar(3), '٣ أذكار');
      expect(adhkar(31), '٣١ ذكر');
    });

    test('the hour picks the set', () {
      expect(categoryForNow(DateTime(2026, 1, 1, 7)), 1);
      expect(categoryForNow(DateTime(2026, 1, 1, 17)), 2);
      expect(categoryForNow(DateTime(2026, 1, 1, 23)), 11);
      expect(categoryForNow(DateTime(2026, 1, 1, 2)), 11);
    });

    test('progress lasts for the day only', () async {
      await _prefs();
      await Store.instance.saveProgress(1, Progress(counts: {5: 2}, index: 3));
      expect(Store.instance.progress(1).counts[5], 2);
      clock = () => DateTime(2026, 12, 27, 7, 9);
      expect(Store.instance.progress(1).started, isFalse);
      clock = () => DateTime(2026, 12, 26, 7, 9);
    });

    test('updates only come from this repository', () {
      String j(String url) =>
          '{"versionCode":3001,"versionName":"2.0.1","apkUrl":"$url","sha256":"a"}';
      expect(
        Release.parse(
          j(
            'https://github.com/YahiaMohamad/azkar/releases/download/build-1/tumaanina.apk',
          ),
        ),
        isNotNull,
      );
      expect(Release.parse(j('https://example.com/x.apk')), isNull);
      expect(Release.parse('not json'), isNull);
    });
  });

  testWidgets('a tap counts, is saved, and moves on by itself', (tester) async {
    await _prefs();
    await _phone(tester);
    await tester.pumpWidget(
      _app(ReaderScreen(library: _library, categoryId: 1, startAt: 0)),
    );
    await tester.pumpAndSettle();
    final first = _library[1]!.entries.first;
    for (var i = 0; i < first.count; i++) {
      await tester.tap(find.byType(CounterButton));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(Store.instance.progress(1).counts[first.id], first.count);
    expect(Store.instance.progress(1).index, 1);
    expect(find.text('٢ من ${ar(_library[1]!.count)}'), findsOneWidget);
  });

  testWidgets('long press takes one back', (tester) async {
    await _prefs();
    await _phone(tester);
    final info = _library[1]!;
    final at = info.entries.indexWhere((e) => e.count >= 3);
    await tester.pumpWidget(
      _app(ReaderScreen(library: _library, categoryId: 1, startAt: at)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CounterButton));
    await tester.tap(find.byType(CounterButton));
    await tester.longPress(find.byType(CounterButton));
    await tester.pumpAndSettle();
    expect(Store.instance.progress(1).counts[info.entries[at].id], 1);
  });

  testWidgets('finishing the set shows the done screen and offers a reminder', (
    tester,
  ) async {
    await _prefs();
    await _phone(tester);
    final info = _library[1]!;
    final last = info.count - 1;
    await Store.instance.saveProgress(
      1,
      Progress(
        index: last,
        counts: {for (final e in info.entries.take(last)) e.id: e.count},
      ),
    );
    await tester.pumpWidget(
      _app(ReaderScreen(library: _library, categoryId: 1)),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < info.entries[last].count; i++) {
      await tester.tap(find.byType(CounterButton));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byType(DoneScreen), findsOneWidget);
    expect(find.text('نفكّرك بأذكار المساء؟'), findsOneWidget);
    expect(Store.instance.progress(1).done, isTrue);
    await _shot(tester, 'done_reminder');
  });

  testWidgets('home shows the set as finished after coming back', (
    tester,
  ) async {
    await _prefs();
    await _phone(tester);
    final info = _library[1]!;
    final last = info.count - 1;
    await Store.instance.saveProgress(
      1,
      Progress(
        index: last,
        counts: {for (final e in info.entries.take(last)) e.id: e.count},
      ),
    );
    await tester.pumpWidget(_app(HomeScreen(library: _library)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('كمّل'));
    await tester.pumpAndSettle();
    for (var i = 0; i < info.entries[last].count; i++) {
      await tester.tap(find.byType(CounterButton));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('مش دلوقتي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ارجع للرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('خلصتها النهارده ✓'), findsOneWidget);
  });

  testWidgets('screens: home', (tester) async {
    await _prefs();
    await _phone(tester);
    await tester.pumpWidget(_app(HomeScreen(library: _library)));
    await _shot(tester, 'home');
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await _shot(tester, 'home_bottom');
  });

  testWidgets('a new version opens a sheet by itself', (tester) async {
    await _prefs();
    await _phone(tester);
    await tester.pumpWidget(_app(HomeScreen(library: _library)));
    await tester.pumpAndSettle();
    Updater.instance.debugSet(
      UpdatePhase.available,
      const Release(3050, '2.1.0', '', '', 'خط أوضح', 20000000),
    );
    await _shot(tester, 'update_offer');
    expect(find.text('حدّث دلوقتي · ٢٠ م.ب'), findsOneWidget);
    await tester.tap(find.text('بعدين'));
    await tester.pumpAndSettle();
    // The banner stays.
    expect(find.text('فيه نسخة جديدة'), findsOneWidget);
    Updater.instance.debugSet(UpdatePhase.none);
  });

  testWidgets('an update replaces the app quietly, else asks Android', (
    tester,
  ) async {
    await _prefs();
    final calls = <String>[];
    var quiet = true;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(Native.channel, (call) async {
      calls.add(call.method);
      if (call.method == 'download') return '/tmp/new.apk';
      if (call.method == 'installSelf') return quiet;
      return true;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        Native.channel,
        (call) async => null,
      ),
    );
    final updater = Updater.instance;
    const release = Release(3050, '9.0.0', 'u', 'h', '', 1000);

    updater.debugSet(UpdatePhase.available, release);
    final first = updater.download();
    await tester.pump();
    expect(updater.phase, UpdatePhase.installing);
    expect(calls, isNot(contains('installSelf')));
    await tester.pump(Updater.notice);
    await first;
    expect(calls.where((c) => c.startsWith('install')), ['installSelf']);

    // Android never replaced us: the button comes back and uses its screen.
    await tester.pump(const Duration(seconds: 31));
    expect(updater.phase, UpdatePhase.ready);
    calls.clear();
    await updater.install();
    expect(calls, ['install']);

    // The session cannot be made at all: Android's screen at once.
    quiet = false;
    calls.clear();
    updater.debugSet(UpdatePhase.available, release);
    final second = updater.download();
    await tester.pump();
    await tester.pump(Updater.notice);
    await second;
    expect(calls.where((c) => c.startsWith('install')), [
      'installSelf',
      'install',
    ]);
    updater.debugSet(UpdatePhase.none);
  });

  testWidgets('screens: home resumed with update, dark', (tester) async {
    await _prefs();
    await _phone(tester);
    await Store.instance.saveProgress(
      1,
      Progress(index: 11, counts: {_library[1]!.entries.first.id: 1}),
    );
    Updater.instance.debugSet(
      UpdatePhase.available,
      const Release(3001, '2.0.1', '', '', 'خط أوضح وإصلاحات صغيرة', 9000000),
    );
    await tester.pumpWidget(
      _app(HomeScreen(library: _library), mode: ThemeMode.dark),
    );
    await _shot(tester, 'home_dark_update');
    Updater.instance.debugSet(UpdatePhase.failed);
    await _shot(tester, 'home_dark_failed');
    Updater.instance.debugSet(UpdatePhase.none);
  });

  for (final (name, category, at, mode, step) in [
    ('reader_first', 1, 0, ThemeMode.light, 2),
    ('reader_ikhlas', 1, 1, ThemeMode.light, 2),
    ('reader_dark_big', 1, 6, ThemeMode.dark, 4),
    ('reader_long', 17, 0, ThemeMode.light, 2),
  ]) {
    testWidgets('screens: $name', (tester) async {
      await _prefs({'fontStep': step});
      await _phone(tester);
      await tester.pumpWidget(
        _app(
          ReaderScreen(library: _library, categoryId: category, startAt: at),
          mode: mode,
        ),
      );
      await _shot(tester, name);
    });
  }

  testWidgets('ayah numbers stay inside their marker', (tester) async {
    await _prefs();
    await _phone(tester);
    await tester.pumpWidget(
      _app(ReaderScreen(library: _library, categoryId: 1, startAt: 1)),
    );
    await tester.pumpAndSettle();
    final text = find.textContaining('\u06dd').first;
    final style = DefaultTextStyle.of(
      tester.element(text),
    ).style.merge(tester.widget<Text>(text).style);
    expect(style.letterSpacing, 0);
  });

  testWidgets('screens: fadl sheet', (tester) async {
    await _prefs();
    await _phone(tester);
    await tester.pumpWidget(
      _app(ReaderScreen(library: _library, categoryId: 1, startAt: 0)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('فضله ومصدره'));
    await _shot(tester, 'fadl');
  });

  testWidgets('screens: article', (tester) async {
    await _prefs();
    await _phone(tester);
    await tester.pumpWidget(_app(ArticleScreen(info: _library[19]!)));
    await _shot(tester, 'article');
  });

  for (var page = 0; page < 4; page++) {
    testWidgets('screens: onboarding $page', (tester) async {
      await _prefs();
      await _phone(tester);
      await tester.pumpWidget(
        _app(OnboardingScreen(onDone: () {}, initialPage: page)),
      );
      await _shot(tester, 'onboarding_$page');
    });
  }

  test('catalogue leaves us out and only trusts our own links', () {
    final raw = File('assets/catalog/apps.json').readAsStringSync();
    final catalog = Catalog.parse(raw)!;
    expect(catalog.apps.map((a) => a.id), [
      'com.tathbeet.app',
      'com.salahpath.app.adhan',
      'com.mashhood.app',
      'com.mithqal.app',
    ]);
    final bad = Catalog.parse(
      '{"publisher":{},"apps":[{"id":"x","name":"x","icon":"../a.png",'
      '"apk":"https://example.com/x.apk"}]}',
    )!;
    expect(bad.apps, isEmpty);
    expect(Catalog.safePath('shots/../x.jpg'), isFalse);
    expect(Catalog.parse('not json'), isNull);
    for (final app in catalog.apps) {
      for (final p in [app.icon, ...app.screenshots]) {
        expect(File('assets/catalog/$p').existsSync(), isTrue, reason: p);
      }
    }
  });

  testWidgets('screens: publisher', (tester) async {
    await _prefs();
    await _phone(tester);
    await tester.pumpWidget(_app(const AppsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('تثبيت'), findsOneWidget);
    // Sign-in stays hidden until Firebase is set up.
    expect(find.text('ادخل بجوجل'), findsNothing);
    await _shot(tester, 'publisher');
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await _shot(tester, 'publisher_more');
  });

  testWidgets('about: the publisher first, then the cards', (tester) async {
    await _prefs();
    await _phone(tester);
    final catalog = Catalog.parse(
      File('assets/catalog/apps.json').readAsStringSync(),
    )!;
    await tester.pumpWidget(_app(const PublisherScreen()));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text(catalog.publisher)).dy,
      lessThan(tester.getTopLeft(find.text('تثبيت')).dy),
    );
    expect(find.textContaining('بنعدّ'), findsNothing);
    await _shot(tester, 'about');
    await tester.pumpWidget(_app(const AppsScreen(key: ValueKey('cards'))));
    await tester.pumpAndSettle();
    expect(find.text(catalog.publisher), findsNothing);
  });

  test('the newer of the release and the trial build wins', () {
    String at(int code) => json.encode({
      'versionCode': code,
      'versionName': '$code',
      'apkUrl':
          'https://github.com/YahiaMohamad/azkar/releases/download/x/a.apk',
      'sha256': 'h',
    });
    expect(Updater.newest(at(2), null), at(2));
    expect(Updater.newest(at(2), at(3)), at(3));
    expect(Updater.newest(at(4), at(3)), at(4));
    expect(Updater.newest(null, at(3)), at(3));
    expect(Updater.newest(at(2), 'junk'), at(2));
  });

  testWidgets('trial builds are looked at only when switched on', (
    tester,
  ) async {
    await _prefs();
    final updater = Updater.instance;
    final asked = <String>[];
    updater.debugFetch = (url) async {
      asked.add(url);
      return null;
    };
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      Native.channel,
      (call) async => call.method == 'versionCode' ? 3000 : null,
    );
    addTearDown(() {
      updater.debugFetch = null;
      messenger.setMockMethodCallHandler(Native.channel, (call) async => null);
    });
    expect(Store.instance.beta, isFalse);
    await updater.check(force: true);
    expect(asked, isNot(contains(betaJson)));
    updater.setBeta(true);
    await updater.check(force: true);
    expect(asked, contains(betaJson));
  });

  testWidgets('home ends with our apps: open, or show the card', (
    tester,
  ) async {
    await _prefs();
    await _phone(tester);
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(Native.channel, (call) async {
      calls.add(call);
      if (call.method == 'installedVersion') {
        return call.arguments == 'com.tathbeet.app' ? 1 : 0;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        Native.channel,
        (call) async => null,
      ),
    );
    await tester.pumpWidget(_app(HomeScreen(library: _library)));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    await _shot(tester, 'tail_light');
    expect(
      find.byKey(const ValueKey('tail-com.salahpath.app.azkar')),
      findsNothing,
    );
    expect(find.byIcon(Icons.file_download_outlined), findsNWidgets(3));
    await tester.tap(find.byKey(const ValueKey('tail-com.tathbeet.app')));
    await tester.pumpAndSettle();
    expect(calls.where((c) => c.method == 'openApp'), hasLength(1));
    await tester.tap(find.byKey(const ValueKey('tail-com.mithqal.app')));
    await tester.pumpAndSettle();
    expect(find.byType(AppsScreen), findsOneWidget);
    expect(find.text('مثقال').hitTestable(), findsOneWidget);
  });

  for (final (name, mode, scale) in [
    ('tail_dark', ThemeMode.dark, 1.0),
    ('tail_big', ThemeMode.light, 2.0),
  ]) {
    testWidgets('screens: $name', (tester) async {
      await _prefs();
      await _phone(tester);
      tester.view.physicalSize = const Size(360, 780) * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(_app(HomeScreen(library: _library), mode: mode));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -6000));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -6000));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('عن الناشر'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.text('عن الناشر').hitTestable(), findsOneWidget);
      await _shot(tester, name);
    });
  }

  testWidgets('screens: settings with trial builds', (tester) async {
    await _prefs();
    await _phone(tester);
    await tester.pumpWidget(_app(SettingsScreen(library: _library)));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('النسخ التجريبية'), findsOneWidget);
    await _shot(tester, 'settings_beta');
  });

  testWidgets('opening: mark, name and verse together, a tap skips', (
    tester,
  ) async {
    await _prefs();
    await _phone(tester);
    tester.view.physicalSize = const Size(360, 780) * 2;
    tester.view.devicePixelRatio = 2;
    var done = 0;
    await tester.pumpWidget(_app(OpeningScreen(onDone: () => done++)));
    await tester.pumpAndSettle();
    await _shot(tester, 'opening');
    expect(find.text('طمأنينة'), findsOneWidget);
    expect(find.byType(NameVerse), findsOneWidget);
    await tester.tap(find.byType(OpeningScreen));
    expect(done, 1);
  });

  group('our other apps', () {
    const id = 'com.mashhood.app';
    const good =
        'https://github.com/YahiaMohamad/mashhood/releases/download/build-20/mashhood.apk';
    String versions(int code, [String url = good]) =>
        '{"$id":{"versionCode":$code,"url":"$url","sha256":"ab","size":10}}';

    test('only releases from our own repositories are read', () {
      expect(AppVersion.parse(versions(20)).keys, [id]);
      for (final url in [
        'https://example.com/x.apk',
        'http://github.com/YahiaMohamad/a.apk',
        'https://github.com/YahiaMohamad/../evil/a.apk',
      ]) {
        expect(AppVersion.parse(versions(20, url)), isEmpty, reason: url);
      }
      expect(AppVersion.parse('not json'), isEmpty);
    });

    Future<List<MethodCall>> open(
      WidgetTester tester, {
      required int installed,
      required int latest,
      String? error,
    }) async {
      await _prefs({'versions': versions(latest)});
      await _phone(tester);
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(Native.channel, (call) async {
        calls.add(call);
        if (call.method == 'installedVersion') {
          return call.arguments == id ? installed : 0;
        }
        if (call.method == 'download') {
          if (error != null) throw PlatformException(code: error);
          return '/cache/x.apk';
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          Native.channel,
          (call) async => null,
        ),
      );
      await tester.pumpWidget(_app(const AppsScreen()));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('get-$id')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('get-$id')));
      await tester.pumpAndSettle();
      return calls;
    }

    String label(WidgetTester tester) => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(const ValueKey('get-$id')),
            matching: find.byType(Text),
          ),
        )
        .data!;

    for (final (name, installed, latest, text) in [
      ('not installed', 0, 20, 'نزّل'),
      ('outdated', 15, 20, 'حدّث'),
      ('current', 20, 20, 'افتح'),
    ]) {
      testWidgets('button when $name', (tester) async {
        await open(tester, installed: installed, latest: latest);
        expect(label(tester), text);
      });
    }

    testWidgets('a good file goes to the installer', (tester) async {
      final calls = await open(tester, installed: 0, latest: 20);
      await tester.tap(find.byKey(const ValueKey('get-$id')));
      await tester.pumpAndSettle();
      final download = calls.singleWhere((c) => c.method == 'download');
      expect((download.arguments as Map)['package'], id);
      expect(calls.where((c) => c.method == 'install'), hasLength(1));
    });

    for (final code in ['hash', 'package']) {
      testWidgets('a wrong $code is refused', (tester) async {
        final calls = await open(tester, installed: 0, latest: 20, error: code);
        await tester.tap(find.byKey(const ValueKey('get-$id')));
        await tester.pumpAndSettle();
        expect(calls.where((c) => c.method == 'install'), isEmpty);
        expect(find.text('التنزيل ماكملش. جرّب تاني'), findsOneWidget);
        expect(label(tester), 'نزّل');
      });
    }
  });

  group('the shared places', () {
    const feedback = 'ابعت رأيك أو مشكلة';

    testWidgets('home has feedback then settings, last, and no menu', (
      tester,
    ) async {
      await _prefs();
      await _phone(tester);
      await tester.pumpWidget(_app(HomeScreen(library: _library)));
      await tester.pumpAndSettle();
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      // Right to left: further along is further left.
      final search = tester.getCenter(find.byTooltip('دوّر')).dx;
      final talk = tester.getCenter(find.byTooltip(feedback)).dx;
      final gear = tester.getCenter(find.byTooltip('الإعدادات')).dx;
      expect(search, greaterThan(talk));
      expect(talk, greaterThan(gear));

      await tester.tap(find.byTooltip('الإعدادات'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byTooltip(feedback), findsOneWidget);
      await tester.tap(find.text('تطبيقاتنا'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('get-com.tathbeet.app')),
        findsOneWidget,
      );
    });

    testWidgets('inner pages have feedback and no settings', (tester) async {
      await _prefs();
      await _phone(tester);
      for (final page in <Widget>[
        ReaderScreen(library: _library, categoryId: 1, startAt: 0),
        ArticleScreen(info: _library[19]!),
        SearchScreen(library: _library),
        const AppsScreen(),
        const PublisherScreen(),
      ]) {
        await tester.pumpWidget(_app(page));
        await tester.pumpAndSettle();
        expect(find.byTooltip(feedback), findsOneWidget, reason: '$page');
        expect(find.byTooltip('الإعدادات'), findsNothing, reason: '$page');
      }
    });

    testWidgets('the screenshot is added only when asked for', (tester) async {
      await _prefs();
      await _phone(tester);
      final calls = <String>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(Native.channel, (call) async {
        calls.add(call.method);
        // A one pixel picture.
        return call.method == 'toJpeg'
            ? 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='
            : null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          Native.channel,
          (call) async => null,
        ),
      );
      await tester.pumpWidget(
        _app(FeedbackScreen(screenshot: Future.value(Uint8List(4)))),
      );
      await tester.pumpAndSettle();
      expect(calls, isNot(contains('toJpeg')));
      expect(find.byType(Image), findsNothing);
      await tester.tap(find.text('ضيف صورة الشاشة اللي كنت فيها'));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
      await tester.tap(find.byTooltip('شيل الصورة'));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('the look can be chosen', (tester) async {
      await _prefs();
      await _phone(tester);
      expect(Store.instance.theme, 'system');
      await tester.pumpWidget(_app(SettingsScreen(library: _library)));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('غامق'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('غامق'));
      await tester.pumpAndSettle();
      expect(Store.instance.theme, 'dark');
    });
  });

  for (final (mode, width, scale) in [
    (ThemeMode.light, 390.0, 1.0),
    (ThemeMode.dark, 390.0, 1.0),
    (ThemeMode.light, 360.0, 2.0),
  ]) {
    final name = '${mode.name}_${width.round()}_${scale.round()}';
    testWidgets('screens: main pages $name', (tester) async {
      await _prefs();
      tester.view.physicalSize = Size(width * 2, 1600);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Account.instance.debugSet(ready: true);
      addTearDown(() => Account.instance.debugSet(ready: false));
      await tester.pumpWidget(_app(HomeScreen(library: _library), mode: mode));
      await _shot(tester, 'ui_home_$name');
      // From the home screen, so the back arrow is there as on a phone.
      await tester.tap(find.byTooltip('الإعدادات'));
      await tester.pumpAndSettle();
      await _shot(tester, 'ui_settings_$name');
      await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
      await _shot(tester, 'ui_settings_end_$name');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _app(
          ReaderScreen(library: _library, categoryId: 1, startAt: 0),
          mode: mode,
        ),
      );
      await _shot(tester, 'ui_reader_$name');
    });
  }

  testWidgets('sign-in can be skipped, once', (tester) async {
    await _prefs();
    await _phone(tester);
    Account.instance.debugSet(ready: true);
    var done = false;
    await tester.pumpWidget(_app(SignInScreen(onDone: () => done = true)));
    await _shot(tester, 'signin');
    await tester.tap(find.text('تخطّي'));
    expect(done, isTrue);
    expect(Store.instance.signInAsked, isTrue);
    Account.instance.debugSet(ready: false);
  });

  group('insider', () {
    final sent = <(String, Uri, String)>[];
    var oldRules = false;
    var online = true;
    late Directory dir;

    Future<(int, String)> fake(
      String method,
      Uri url,
      String body,
      Map<String, String> headers,
    ) async {
      if (!online) throw const SocketException('offline');
      sent.add((method, url, body));
      if (url.host == 'identitytoolkit.googleapis.com') {
        return (200, '{"idToken":"t","refreshToken":"r","localId":"u1"}');
      }
      if (oldRules && body.contains('"device"')) return (403, '{}');
      return (200, '{}');
    }

    setUp(() async {
      await _prefs();
      sent.clear();
      online = true;
      oldRules = false;
      dir = Directory.systemTemp.createTempSync('insider');
      clock = () => DateTime(2026, 12, 26, 7, 9);
      await Insider.instance.init(
        transport: fake,
        filesDir: dir.path,
        version: 3009,
        device: 'phone',
      );
    });
    tearDown(() => dir.deleteSync(recursive: true));

    Map<String, dynamic> usage() {
      final doc = sent.lastWhere((s) => s.$2.path.contains('/usage/'));
      return (json.decode(doc.$3) as Map)['fields'] as Map<String, dynamic>;
    }

    test(
      'a day is counted offline and sent later, in the agreed shape',
      () async {
        online = false;
        final app = Insider.instance;
        app.user(' Someone@Example.com ');
        app.start();
        clock = () => DateTime(2026, 12, 26, 7, 10);
        final screen = Object();
        app.enter(screen, 'reader');
        clock = () => DateTime(2026, 12, 26, 7, 10, 30);
        app.leave(screen);
        app.stop();
        // Back within seconds: the same opening.
        app.start();
        app.stop();
        await app.flush();
        expect(sent, isEmpty);

        online = true;
        await app.flush();
        final f = usage();
        expect(f.keys.toSet(), {
          'app', 'date', 'uid', 'user', 'version', 'seconds', 'active', //
          'screens', 'counts', 'updatedAt', 'device',
        });
        expect(f['app'], {'stringValue': 'tumaanina'});
        expect(f['seconds'], {'integerValue': '90'});
        expect(f['active'], {'booleanValue': true});
        expect((f['user'] as Map)['stringValue'], hasLength(64));
        expect(json.encode(f), isNot(contains('example')));
        final screens = (f['screens'] as Map)['mapValue']['fields'];
        expect(screens['main'], {'integerValue': '60'});
        expect(screens['reader'], {'integerValue': '30'});
        final counts = (f['counts'] as Map)['mapValue']['fields'];
        expect(counts['open'], {'integerValue': '1'});
        expect(sent.last.$1, 'PATCH');
        expect(sent.last.$2.path, endsWith('/usage/tumaanina_2026-12-26_u1'));

        sent.clear();
        await app.flush();
        expect(sent, isEmpty, reason: 'nothing changed');
      },
    );

    test('rules without the phone fields still get the numbers', () async {
      oldRules = true;
      Insider.instance.count('open');
      await Insider.instance.flush();
      expect(usage().keys, isNot(contains('device')));
      sent.clear();
      await Insider.instance.flush();
      expect(sent, isEmpty, reason: 'it arrived');
    });

    test('a finished dhikr makes the day active', () async {
      Insider.instance.count('dhikr_done');
      await Insider.instance.flush();
      expect(usage()['active'], {'booleanValue': true});
      expect(usage()['seconds'], {'integerValue': '0'});
    });

    test('feedback waits for the net and carries no user id', () async {
      online = false;
      final ok = Insider.instance.feedback(type: 'idea', text: 'خط أكبر');
      expect(ok, isTrue);
      await Insider.instance.flush();
      final queue = Directory('${dir.path}/feedback');
      expect(queue.listSync(), hasLength(1));

      online = true;
      await Insider.instance.flush();
      expect(queue.listSync(), isEmpty);
      final post = sent.firstWhere((s) => s.$2.path.endsWith('/feedback'));
      final f = (json.decode(post.$3) as Map)['fields'] as Map;
      expect(f.keys.toSet(), {
        'app', 'version', 'type', 'text', 'email', 'image', 'device', //
        'createdAt',
      });
      expect(f['email'], {'stringValue': ''});
    });
  });

  testWidgets('screens: feedback', (tester) async {
    await _prefs();
    await _phone(tester);
    await tester.pumpWidget(_app(const FeedbackScreen()));
    await tester.enterText(find.byType(TextField).first, 'الخط صغير شوية');
    await _shot(tester, 'feedback');
  });
}
