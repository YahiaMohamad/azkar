import 'package:flutter/material.dart';

import '../services/catalog.dart';
import '../services/display.dart';
import '../services/family_downloads.dart';
import '../services/insider.dart';
import '../services/platform.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/catalog_image.dart';
import '../widgets/top_actions.dart';
import 'home_screen.dart';

/// «تطبيقاتنا»: our other apps, cards first. «عن الناشر» is the same list
/// under the publisher's words.
class AppsScreen extends StatefulWidget {
  const AppsScreen({
    super.key,
    this.title = 'تطبيقاتنا',
    this.above,
    this.below,
    this.focus,
  });

  /// The app whose card to scroll to.
  final String? focus;

  final String title;

  /// What goes above and under the cards, once the catalogue is read.
  final List<Widget> Function(Catalog catalog)? above, below;

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> with WidgetsBindingObserver {
  Catalog? _catalog;
  final _focused = GlobalKey();
  bool _scrolled = false;
  Map<String, int> _installed = {};
  Map<String, AppVersion> _versions = {};
  final _downloads = FamilyDownloads.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _downloads.addListener(_refresh);
    _versions = CatalogRepo.localVersions();
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _downloads.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // An app may have been installed while we were away.
    if (state == AppLifecycleState.resumed) _checkInstalled();
  }

  Future<void> _load() async {
    await _show(await CatalogRepo.local());
    await _show(await CatalogRepo.refresh());
    final versions = await CatalogRepo.refreshVersions();
    if (mounted) setState(() => _versions = versions);
  }

  Future<void> _show(Catalog? catalog) async {
    if (catalog == null || !mounted) return;
    setState(() => _catalog = catalog);
    if (widget.focus != null && !_scrolled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final card = _focused.currentContext;
        if (card == null || !card.mounted) return;
        _scrolled = true;
        Scrollable.ensureVisible(card);
      });
    }
    await _checkInstalled();
  }

  Future<void> _checkInstalled() async {
    final found = <String, int>{};
    for (final app in _catalog?.apps ?? const <FamilyApp>[]) {
      final code = await Native.installedVersion(app.id);
      if (code > 0) found[app.id] = code;
    }
    if (mounted) setState(() => _installed = found);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final catalog = _catalog;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(widget.title),
        actions: const [FeedbackButton(), SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: ListView(
          // Build the cards below too, so there is something to scroll to.
          scrollCacheExtent: widget.focus == null
              ? null
              : const ScrollCacheExtent.pixels(10000),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            if (catalog != null) ...[
              ...?widget.above?.call(catalog),
              for (final app in catalog.apps)
                KeyedSubtree(
                  key: app.id == widget.focus ? _focused : null,
                  child: _card(c, app),
                ),
              ...?widget.below?.call(catalog),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card(AppColors c, FamilyApp app) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CatalogImage(app.icon, width: 52, height: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        app.tagline,
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              app.description,
              style: const TextStyle(fontSize: 15, height: 1.7),
            ),
            if (app.screenshots.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: SizedBox(
                  height: 260,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: app.screenshots.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CatalogImage(app.screenshots[i], height: 260),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            ..._actions(c, app),
          ],
        ),
      ),
    );
  }

  /// «نزّل», «حدّث» or «افتح», depending on what is on the phone.
  List<Widget> _actions(AppColors c, FamilyApp app) {
    final installed = _installed[app.id] ?? 0;
    final latest = _versions[app.id];
    final progress = _downloads.progress(app.id);
    final outdated =
        installed > 0 && latest != null && installed < latest.versionCode;

    void open() => Native.openApp(app.id, app.apk);

    final String label;
    VoidCallback? action;
    if (progress != null) {
      label = 'بننزّل… ${ar((progress * 100).round())}٪';
    } else if (installed > 0 && !outdated) {
      label = 'افتح';
      action = () {
        Insider.instance.count('family_tap');
        open();
      };
    } else {
      label = outdated ? 'حدّث' : 'نزّل';
      action = () async {
        Insider.instance.count('family_tap');
        // Not published in versions.json: the plain link, as before.
        if (latest == null) return Native.openUrl(app.apk);
        await askInstallPermission(context, '«${app.name}»');
        await _downloads.start(app.id, latest);
      };
    }
    return [
      FilledButton(
        key: ValueKey('get-${app.id}'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
        onPressed: action,
        child: Text(label),
      ),
      if (progress != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: LinearProgressIndicator(value: progress),
        ),
      if (_downloads.failed(app.id))
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'التنزيل ماكملش. جرّب تاني',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: c.error),
          ),
        ),
      if (outdated && progress == null)
        TextButton(onPressed: open, child: const Text('افتح')),
    ];
  }
}
