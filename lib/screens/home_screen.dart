import 'package:flutter/material.dart';

import '../services/catalog.dart';
import '../services/display.dart';
import '../services/library.dart';
import '../services/platform.dart';
import '../services/store.dart';
import '../services/updater.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/catalog_image.dart';
import '../services/insider.dart';
import 'feedback_screen.dart';
import 'publisher_screen.dart';
import 'reader_screen.dart';
import 'search_screen.dart';
import 'sheets.dart';

const _nowLabels = {1: 'وقت الصبح', 2: 'وقت المسا', 11: 'قبل ما تنام'};

const _tileHints = {
  1: 'بعد الفجر',
  2: 'بعد العصر',
  9: 'بعد كل فرض',
  11: 'قبل ما تنام',
  12: 'أول ما تصحى',
};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.library});

  final Map<int, CategoryInfo> library;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final updater = Updater.instance;
  Catalog? _catalog;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    updater.addListener(_refresh);
    Store.progressRevision.addListener(_refresh);
    updater.check();
    WidgetsBinding.instance.addPostFrameCallback((_) => _announce());
    syncWidget(widget.library);
    CatalogRepo.local().then((c) {
      if (mounted) setState(() => _catalog = c);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    updater.removeListener(_refresh);
    Store.progressRevision.removeListener(_refresh);
    super.dispose();
  }

  /// The version already offered in a sheet, so it opens once per run.
  static int _offered = 0;

  void _refresh() {
    if (!mounted) return;
    setState(() {});
    _announce();
  }

  /// Says out loud that there is an update, or that one has just landed.
  void _announce() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final installed = updater.justInstalled;
    if (installed != null) {
      updater.justInstalled = null;
      showUpdated(context, installed);
      return;
    }
    final r = updater.release;
    if (updater.phase == UpdatePhase.available &&
        r != null &&
        r.versionCode != _offered) {
      _offered = r.versionCode;
      showUpdateOffer(context, updater);
    }
  }

  Future<void> _checkNow() async {
    final result = await updater.check(force: true);
    if (!mounted) return;
    if (result == CheckResult.available) {
      if (updater.phase == UpdatePhase.available) {
        _offered = updater.release!.versionCode;
        await showUpdateOffer(context, updater);
      }
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == CheckResult.upToDate
              ? 'انت على آخر نسخة.'
              : 'معرفناش نشوف. اتأكد إن النت شغال.',
        ),
      ),
    );
  }

  void _openFeedback() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TrackScreen('feedback', child: const FeedbackScreen()),
    ),
  );

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The hour (and so the "now" card) may have changed while away.
    if (state == AppLifecycleState.resumed) {
      _refresh();
      syncWidget(widget.library);
      updater.check();
    }
  }

  void _open(int id) =>
      Navigator.of(context).push(categoryRoute(widget.library, id));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = categoryForNow();
    final tiles = [1, 2, 9, 11, 12].where((id) => id != now).toList();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        toolbarHeight: 64,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [NoonMark(size: 30), SizedBox(width: 8), Wordmark()],
        ),
        actions: [
          IconButton(
            tooltip: 'دوّر',
            icon: const Icon(Icons.search_rounded),
            style: IconButton.styleFrom(backgroundColor: c.soft),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => TrackScreen(
                  'search',
                  child: SearchScreen(library: widget.library),
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'المزيد',
            onSelected: (v) => switch (v) {
              'reminder' => showReminderSettings(context, widget.library),
              'feedback' => _openFeedback(),
              'update' => _checkNow(),
              _ => _openPublisher(),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'reminder', child: Text('التذكير')),
              PopupMenuItem(
                value: 'feedback',
                child: Text('ابعت رأيك أو مشكلة'),
              ),
              PopupMenuItem(value: 'update', child: Text('شوف لو فيه تحديث')),
              PopupMenuItem(value: 'about', child: Text('عن الناشر')),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          28 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          if (updater.phase != UpdatePhase.none) UpdateBanner(updater),
          _NowCard(info: widget.library[now]!, onTap: () => _open(now)),
          const SizedBox(height: 12),
          for (var i = 0; i < tiles.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _tile(tiles[i])),
                    const SizedBox(width: 10),
                    Expanded(child: _tile(tiles[i + 1])),
                  ],
                ),
              ),
            ),
          for (final (name, ids) in homeGroups) ...[
            _heading(name),
            SoftCard(
              child: Column(
                children: [
                  for (var i = 0; i < ids.length; i++) _row(ids[i], i > 0),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          SoftCard(
            onTap: _openFeedback,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.chat_bubble_outline_rounded, color: c.primary),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'ابعت رأيك أو مشكلة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: c.muted),
              ],
            ),
          ),
          if (_catalog case final catalog?) ...[
            _heading('تطبيقاتنا التانية'),
            SoftCard(
              child: Column(
                children: [
                  for (var i = 0; i < catalog.apps.length; i++)
                    _app(catalog.apps[i], i > 0),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          const NameVerse(size: 19),
        ],
      ),
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: context.colors.muted,
      ),
    ),
  );

  Widget _tile(int id) {
    final info = widget.library[id]!;
    final progress = Store.instance.progress(id);
    return SoftCard(
      onTap: () => _open(id),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            info.title,
            style: const TextStyle(
              fontSize: 16,
              height: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            progress.done
                ? 'خلصتها النهارده ✓'
                : '${_tileHints[id]} · ${adhkar(info.count)}',
            style: TextStyle(fontSize: 13, color: context.colors.muted),
          ),
        ],
      ),
    );
  }

  Widget _row(int id, bool divider) {
    final c = context.colors;
    final info = widget.library[id]!;
    return InkWell(
      onTap: () => _open(id),
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: divider
            ? BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              )
            : null,
        child: Row(
          children: [
            Expanded(
              child: Text(
                info.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (!readingCategories.contains(id))
              Text(
                adhkar(info.count),
                style: TextStyle(fontSize: 13, color: c.muted),
              ),
            Icon(Icons.chevron_right_rounded, size: 20, color: c.muted),
          ],
        ),
      ),
    );
  }

  Widget _app(FamilyApp app, bool divider) {
    final c = context.colors;
    return InkWell(
      onTap: _openPublisher,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: divider
            ? BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              )
            : null,
        child: Row(
          children: [
            CatalogImage(app.icon, width: 40, height: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.name,
                    style: const TextStyle(
                      fontSize: 16,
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
            Icon(Icons.chevron_right_rounded, size: 20, color: c.muted),
          ],
        ),
      ),
    );
  }

  void _openPublisher() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TrackScreen('publisher', child: const PublisherScreen()),
    ),
  );
}

class _NowCard extends StatelessWidget {
  const _NowCard({required this.info, required this.onTap});

  final CategoryInfo info;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final progress = Store.instance.progress(info.id);
    final done = progress.done
        ? info.count
        : info.entries
              .where((e) => (progress.counts[e.id] ?? 0) >= e.count)
              .length;
    final (subtitle, action) = progress.done
        ? ('خلصتها النهارده ✓', 'اقراها تاني')
        : progress.started
        ? ('وصلت لـ ${ar(progress.index + 1)} من ${ar(info.count)}', 'كمّل')
        : (
            '${adhkar(info.count)} · حوالي ${minutes(info.readingMinutes)}',
            'ابدأ',
          );
    return SoftCard(
      radius: 24,
      color: c.hero,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _nowLabels[info.id]!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: c.onHero,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.title,
                      style: TextStyle(
                        fontSize: 26,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: c.onHero,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 14, color: c.onHero),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 22),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.accent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  action,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: c.onAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ThinBar(done / info.count, track: Colors.white24),
        ],
      ),
    );
  }
}

class UpdateBanner extends StatelessWidget {
  const UpdateBanner(this.updater, {super.key});

  final Updater updater;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = updater.release!;
    final mb = ar((r.size / (1024 * 1024)).ceil());
    Widget card(
      String title,
      String body, {
      String? action,
      VoidCallback? onAction,
      double? bar,
      Color? bg,
      Color? fg,
    }) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: bg ?? c.soft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                if (bar != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: ThinBar(
                      bar,
                      height: 6,
                      track: c.card,
                      color: c.primary,
                    ),
                  ),
                Text(
                  body,
                  style: TextStyle(fontSize: 13, color: fg ?? c.muted),
                ),
              ],
            ),
          ),
          if (action != null)
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                backgroundColor: fg,
                foregroundColor: fg == null ? null : bg,
              ),
              onPressed: onAction,
              child: Text(action),
            ),
        ],
      ),
    );

    switch (updater.phase) {
      case UpdatePhase.available:
        return Dismissible(
          key: const ValueKey('update'),
          onDismissed: (_) => updater.later(),
          child: card(
            'فيه نسخة جديدة',
            '${r.notes.isEmpty ? 'تحسينات وإصلاحات' : r.notes.split('\n').first} · $mb م.ب',
            action: 'حدّث',
            onAction: () => startUpdate(context, updater),
          ),
        );
      case UpdatePhase.downloading:
        return card(
          'بننزّل التحديث… ${ar((updater.progress * 100).round())}٪',
          'كمّل قراية عادي، هيتثبت لما يخلص.',
          bar: updater.progress,
        );
      case UpdatePhase.ready:
        return card(
          'التحديث جاهز',
          'نزل خلاص، فاضل تثبّته.',
          action: 'ثبّته',
          onAction: updater.install,
        );
      case UpdatePhase.failed:
        return card(
          'التحديث مانزلش',
          'اتأكد إن النت شغال وجرّب تاني.',
          action: 'جرّب تاني',
          onAction: updater.download,
          bg: c.errorSoft,
          fg: c.error,
        );
      case UpdatePhase.noSpace:
        return card(
          'مفيش مساحة كفاية',
          'التحديث محتاج $mb م.ب. فضّي مساحة وجرّب تاني.',
          action: 'جرّب تاني',
          onAction: updater.download,
          bg: c.errorSoft,
          fg: c.error,
        );
      case UpdatePhase.none:
        return const SizedBox.shrink();
    }
  }
}

/// Android asks once for permission to install; say why before it does.
Future<void> startUpdate(BuildContext context, Updater updater) async {
  await askInstallPermission(context, 'التحديث');
  await updater.download();
}

/// Explains Android's install permission, if it has not been given yet.
Future<void> askInstallPermission(BuildContext context, String what) async {
  if (!await Native.canInstall()) {
    if (!context.mounted) return;
    await showAppSheet(
      context,
      Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sheetTitle('خطوة لأول مرة بس'),
            Text(
              'أندرويد هيطلب إذن عشان «طمأنينة» تثبّت $what. فعّل «السماح من المصدر ده» وارجع.',
              style: const TextStyle(fontSize: 16, height: 1.8),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () {
                Navigator.pop(sheet);
                Native.openInstallSettings();
              },
              child: const Text('تمام'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens by itself when a new version is found.
Future<void> showUpdateOffer(BuildContext context, Updater updater) async {
  final r = updater.release!;
  final mb = ar((r.size / (1024 * 1024)).ceil());
  final start = await showAppSheet<bool>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          sheetTitle('فيه نسخة جديدة ${ar(r.versionName)}'),
          Text(
            r.notes.isEmpty ? 'تحسينات وإصلاحات' : r.notes,
            style: const TextStyle(fontSize: 16, height: 1.8),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => Navigator.pop(sheet, true),
            child: Text('حدّث دلوقتي · $mb م.ب'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(sheet, false),
            child: const Text('بعدين'),
          ),
        ],
      ),
    ),
  );
  if (start == true && context.mounted) await startUpdate(context, updater);
}

/// The first open after an update.
Future<void> showUpdated(BuildContext context, Release r) => showAppSheet<void>(
  context,
  Builder(
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheetTitle('التطبيق اتحدّث ✓'),
        Text(
          r.notes.isEmpty ? 'بقى معاك آخر نسخة.' : r.notes,
          style: const TextStyle(fontSize: 16, height: 1.8),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: () => Navigator.pop(sheet),
          child: const Text('تمام'),
        ),
      ],
    ),
  ),
);
