import 'package:flutter/material.dart';

import '../screens/apps_screen.dart';
import '../screens/publisher_screen.dart';
import '../services/catalog.dart';
import '../services/insider.dart';
import '../services/platform.dart';
import '../theme/app_theme.dart';
import 'brand.dart';
import 'catalog_image.dart';

/// The end of the home screen (family-ui.md §1.9): our name and why it is our
/// name, the icons of our other apps, and who makes them.
class FamilyTail extends StatefulWidget {
  const FamilyTail({super.key});

  @override
  State<FamilyTail> createState() => _FamilyTailState();
}

class _FamilyTailState extends State<FamilyTail> with WidgetsBindingObserver {
  List<FamilyApp> _apps = const [];
  Set<String> _installed = const {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _load() async {
    for (final read in [CatalogRepo.local, CatalogRepo.refresh]) {
      final catalog = await read();
      if (!mounted) return;
      if (catalog != null) setState(() => _apps = catalog.apps);
      await _check();
    }
  }

  Future<void> _check() async {
    final found = <String>{};
    for (final app in _apps) {
      if (await Native.installedVersion(app.id) > 0) found.add(app.id);
    }
    if (mounted) setState(() => _installed = found);
  }

  void _push(Widget page) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TrackScreen('publisher', child: page),
    ),
  );

  void _tap(FamilyApp app) {
    Insider.instance.count('family_tap');
    if (_installed.contains(app.id)) {
      Native.openApp(app.id, app.apk);
    } else {
      _push(AppsScreen(focus: app.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        const SizedBox(height: 28),
        const NoonMark(size: 48),
        const Wordmark(size: 22),
        const SizedBox(height: 4),
        const NameVerse(size: 19),
        if (_apps.isNotEmpty) ...[
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final app in _apps) Expanded(child: _icon(c, app))],
          ),
        ],
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => _push(const PublisherScreen()),
          child: const Text('عن الناشر'),
        ),
      ],
    );
  }

  Widget _icon(AppColors c, FamilyApp app) {
    final here = _installed.contains(app.id);
    Widget image = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: CatalogImage(app.icon, width: 52, height: 52),
    );
    if (!here) {
      // Dimmed and without colour: not on this phone yet.
      image = Opacity(
        opacity: 0.45,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            0.2126, 0.7152, 0.0722, 0, 0, //
            0.2126, 0.7152, 0.0722, 0, 0, //
            0.2126, 0.7152, 0.0722, 0, 0, //
            0, 0, 0, 1, 0,
          ]),
          child: image,
        ),
      );
    }
    return Semantics(
      button: true,
      label: here ? '${app.name}، متثبّت' : '${app.name}، مش متثبّت',
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('tail-${app.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => _tap(app),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  image,
                  if (!here)
                    PositionedDirectional(
                      end: -4,
                      bottom: -4,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: c.card,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.line),
                        ),
                        child: Icon(
                          Icons.file_download_outlined,
                          size: 16,
                          color: c.primary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // One word each; shrunk rather than cut at large text.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  app.name,
                  style: TextStyle(fontSize: 13, color: here ? c.ink : c.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
