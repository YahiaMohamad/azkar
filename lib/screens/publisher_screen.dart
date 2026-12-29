import 'package:flutter/material.dart';

import '../services/account.dart';
import '../services/catalog.dart';
import '../services/display.dart';
import '../services/family_downloads.dart';
import '../services/insider.dart';
import '../services/platform.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/catalog_image.dart';
import 'feedback_screen.dart';
import 'home_screen.dart';

/// «عن الناشر»: who makes the app, and our other apps.
class PublisherScreen extends StatefulWidget {
  const PublisherScreen({super.key});

  @override
  State<PublisherScreen> createState() => _PublisherScreenState();
}

class _PublisherScreenState extends State<PublisherScreen>
    with WidgetsBindingObserver {
  Catalog? _catalog;
  Map<String, int> _installed = {};
  Map<String, AppVersion> _versions = {};
  final _downloads = FamilyDownloads.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Account.instance.addListener(_refresh);
    _downloads.addListener(_refresh);
    _versions = CatalogRepo.localVersions();
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Account.instance.removeListener(_refresh);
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
    final account = Account.instance;
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('عن الناشر')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            if (catalog != null) ...[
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
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        TrackScreen('feedback', child: const FeedbackScreen()),
                  ),
                ),
                child: const Text('ابعت رأيك أو مشكلة'),
              ),
              const SizedBox(height: 8),
              Text(
                'بنعدّ أرقام استخدام ونوع الموبايل من غير أسماء ولا محتوى، عشان نحسّن التطبيق.',
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
              if (account.ready) _account(c, account),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
                child: Text(
                  'تطبيقاتنا التانية',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: c.muted,
                  ),
                ),
              ),
              for (final app in catalog.apps) _card(c, app),
            ],
            const SizedBox(height: 24),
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

  Widget _account(AppColors c, Account account) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: SoftCard(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  account.signedIn ? account.email : 'انت مش داخل بحساب',
                  style: const TextStyle(fontSize: 15),
                ),
              ),
              TextButton(
                onPressed: account.busy
                    ? null
                    : account.signedIn
                    ? account.signOut
                    : account.signIn,
                child: Text(account.signedIn ? 'اخرج' : 'ادخل بجوجل'),
              ),
            ],
          ),
          if (account.error != null)
            Text(
              account.error!,
              style: TextStyle(fontSize: 13, color: c.error),
            ),
        ],
      ),
    ),
  );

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
