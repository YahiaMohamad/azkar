import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/opening_screen.dart';
import 'screens/reader_screen.dart';
import 'screens/signin_screen.dart';
import 'services/account.dart';
import 'services/insider.dart';
import 'services/library.dart';
import 'services/platform.dart';
import 'services/store.dart';
import 'services/updater.dart';
import 'theme/app_theme.dart';
import 'widgets/top_actions.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.load();
  try {
    await Insider.instance.init();
  } catch (_) {
    // Counting must never keep the adhkar from opening.
  }
  runApp(const TumaaninaApp());
}

class TumaaninaApp extends StatefulWidget {
  const TumaaninaApp({super.key});

  @override
  State<TumaaninaApp> createState() => _TumaaninaAppState();
}

class _TumaaninaAppState extends State<TumaaninaApp>
    with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  Map<int, CategoryInfo>? _library;
  UpdatePhase _phase = UpdatePhase.none;
  bool _failed = false;
  bool _opening = true;
  Timer? _openingTimer;

  @override
  void initState() {
    super.initState();
    Updater.instance.onOtherCall = (call) async {
      if (call.method == 'openCategory') _openCategory(call.arguments as int);
    };
    Updater.instance.listen();
    Updater.instance.addListener(_warnBeforeClosing);
    _openingTimer = Timer(OpeningScreen.stay, _opened);
    _load();
    WidgetsBinding.instance.addObserver(this);
    Insider.instance.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Updater.instance.removeListener(_warnBeforeClosing);
    _openingTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) Insider.instance.start();
    if (state == AppLifecycleState.paused) Insider.instance.stop();
  }

  void _opened() {
    _openingTimer?.cancel();
    if (mounted && _opening) setState(() => _opening = false);
  }

  /// The update may land while the person is on any page.
  void _warnBeforeClosing() {
    final phase = Updater.instance.phase;
    if (phase == _phase) return;
    _phase = phase;
    if (phase != UpdatePhase.installing) return;
    _messenger.currentState?.showSnackBar(
      const SnackBar(
        content: Text('بيتحدّث دلوقتي، هيتقفل. افتحه تاني بعد ثواني.'),
        duration: Duration(seconds: 8),
      ),
    );
  }

  Future<void> _load() async {
    try {
      await Account.instance.load();
      final library = await loadLibrary();
      setState(() => _library = library);
      // Opened from a shortcut, the widget or a reminder.
      final id = await Native.takeLaunchCategory();
      if (id != null) {
        // They asked for a page of adhkar: nothing stands before it.
        _opened();
        WidgetsBinding.instance.addPostFrameCallback((_) => _openCategory(id));
      }
    } catch (_) {
      setState(() => _failed = true);
    }
  }

  void _openCategory(int id) {
    final library = _library;
    if (library == null || !library.containsKey(id)) return;
    Store.instance.onboarded = true;
    _openingTimer?.cancel();
    setState(() => _opening = false);
    _navigator.currentState
      ?..popUntil((r) => r.isFirst)
      ..push(categoryRoute(library, id));
  }

  /// Introduction, then the optional sign-in, then home. Each shows once.
  Widget _first(Map<int, CategoryInfo> library) {
    final store = Store.instance;
    void next() => setState(() {});
    if (!store.onboarded) {
      return TrackScreen('onboarding', child: OnboardingScreen(onDone: next));
    }
    final account = Account.instance;
    if (account.ready && !account.signedIn && !store.signInAsked) {
      return TrackScreen('signin', child: SignInScreen(onDone: next));
    }
    return HomeScreen(library: library);
  }

  @override
  Widget build(BuildContext context) {
    final library = _library;
    return ValueListenableBuilder(
      valueListenable: Store.themeRevision,
      builder: (context, _, __) => MaterialApp(
        title: 'طمأنينة',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigator,
        scaffoldMessengerKey: _messenger,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: switch (Store.instance.theme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: Theme.of(context).appBarTheme.systemOverlayStyle!,
          child: RepaintBoundary(
            key: screenBoundary,
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: child!,
            ),
          ),
        ),
        home: _failed
            ? const Scaffold(
                body: Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'الأذكار ماتفتحتش. لو اتكررت، ثبّت التطبيق من جديد.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            : _opening
            ? OpeningScreen(onDone: _opened)
            : library == null
            ? const Scaffold()
            : _first(library),
      ),
    );
  }
}
