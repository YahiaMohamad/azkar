import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/reader_screen.dart';
import 'services/library.dart';
import 'services/platform.dart';
import 'services/store.dart';
import 'services/updater.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.load();
  runApp(const TumaaninaApp());
}

class TumaaninaApp extends StatefulWidget {
  const TumaaninaApp({super.key});

  @override
  State<TumaaninaApp> createState() => _TumaaninaAppState();
}

class _TumaaninaAppState extends State<TumaaninaApp> {
  final _navigator = GlobalKey<NavigatorState>();
  Map<int, CategoryInfo>? _library;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    Updater.instance.onOtherCall = (call) async {
      if (call.method == 'openCategory') _openCategory(call.arguments as int);
    };
    Updater.instance.listen();
    _load();
  }

  Future<void> _load() async {
    try {
      final library = await loadLibrary();
      setState(() => _library = library);
      // Opened from a shortcut, the widget or a reminder.
      final id = await Native.takeLaunchCategory();
      if (id != null) {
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
    setState(() {});
    _navigator.currentState
      ?..popUntil((r) => r.isFirst)
      ..push(categoryRoute(library, id));
  }

  @override
  Widget build(BuildContext context) {
    final library = _library;
    return MaterialApp(
      title: 'طمأنينة',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigator,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: Theme.of(context).appBarTheme.systemOverlayStyle!,
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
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
          : library == null
          ? const Scaffold()
          : Store.instance.onboarded
          ? HomeScreen(library: library)
          : OnboardingScreen(onDone: () => setState(() {})),
    );
  }
}
