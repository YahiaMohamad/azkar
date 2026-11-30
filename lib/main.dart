import 'package:flutter/material.dart';

import 'screens/azkar_categories_screen.dart';
import 'theme/app_theme.dart';

void main() => runApp(const AzkarApp());

class AzkarApp extends StatelessWidget {
  const AzkarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'أذكار',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const Scaffold(
        body: SafeArea(bottom: false, child: AzkarCategoriesScreen()),
      ),
    );
  }
}
