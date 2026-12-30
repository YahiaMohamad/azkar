import 'package:flutter/material.dart';

import '../services/catalog.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/top_actions.dart';

/// «عن الناشر»: who makes the app.
class PublisherScreen extends StatelessWidget {
  const PublisherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text('عن الناشر'),
        actions: const [FeedbackButton(), SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            FutureBuilder<Catalog?>(
              future: CatalogRepo.local(),
              builder: (context, snapshot) {
                final catalog = snapshot.data;
                if (catalog == null) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      catalog.publisher,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      catalog.about,
                      style: const TextStyle(fontSize: 16, height: 1.8),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            Text(
              'بنعدّ أرقام استخدام ونوع الموبايل من غير أسماء ولا محتوى، عشان نحسّن التطبيق.',
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
            const SizedBox(height: 32),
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
        ),
      ),
    );
  }
}
