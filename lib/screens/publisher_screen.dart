import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import 'apps_screen.dart';

/// «عن الناشر»: who makes the app, then our other apps.
class PublisherScreen extends StatelessWidget {
  const PublisherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppsScreen(
      title: 'عن الناشر',
      above: (catalog) => [
        Text(
          catalog.publisher,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(catalog.about, style: const TextStyle(fontSize: 16, height: 1.8)),
        const SizedBox(height: 18),
      ],
      below: (_) => [
        const SizedBox(height: 22),
        const Center(child: NoonMark(size: 64)),
        const Center(child: Wordmark(size: 24)),
        const SizedBox(height: 8),
        const NameVerse(),
        const SizedBox(height: 12),
        Text(
          'الأذكار والأدعية كلها شغالة من غير نت، ومن غير إعلانات.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: c.muted),
        ),
      ],
    );
  }
}
