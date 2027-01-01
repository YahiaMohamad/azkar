import 'package:flutter/material.dart';

import '../services/account.dart';
import '../services/insider.dart';
import '../services/library.dart';
import '../services/platform.dart';
import '../services/store.dart';
import '../services/updater.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/top_actions.dart';
import 'apps_screen.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';
import 'publisher_screen.dart';
import 'sheets.dart';

/// «الإعدادات», in the order our apps share (family-ui.md §1.3).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.library});

  final Map<int, CategoryInfo> library;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    Account.instance.addListener(_refresh);
    Updater.instance.addListener(_refresh);
    Native.versionName().then((v) {
      if (mounted) setState(() => _version = v);
    });
  }

  @override
  void dispose() {
    Account.instance.removeListener(_refresh);
    Updater.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _push(String name, Widget page) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => TrackScreen(name, child: page)),
  );

  @override
  Widget build(BuildContext context) {
    final account = Account.instance;
    final updater = Updater.instance;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text('الإعدادات'),
        actions: const [FeedbackButton(), SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _shortcut(
                      Icons.chat_bubble_outline,
                      'ابعت رأيك',
                      () => openFeedback(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _shortcut(
                      Icons.apps_rounded,
                      'تطبيقاتنا',
                      () => _push('publisher', const AppsScreen()),
                    ),
                  ),
                ],
              ),
            ),
            if (updater.phase != UpdatePhase.none)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: UpdateBanner(updater),
              ),
            _section('التذكير', [ReminderRows(library: widget.library)]),
            _section('حجم الخط', [const FontPicker()]),
            _section('المظهر', [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    direction: largeText(context)
                        ? Axis.vertical
                        : Axis.horizontal,
                    // Stacked, the pill shape would cut the words.
                    style: largeText(context)
                        ? SegmentedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          )
                        : null,
                    segments: const [
                      ButtonSegment(
                        value: 'system',
                        label: Text('زي الموبايل'),
                      ),
                      ButtonSegment(value: 'light', label: Text('فاتح')),
                      ButtonSegment(value: 'dark', label: Text('غامق')),
                    ],
                    selected: {Store.instance.theme},
                    onSelectionChanged: (v) =>
                        setState(() => Store.instance.theme = v.first),
                  ),
                ),
              ),
            ]),
            if (account.ready) _section('الحساب', _account(account)),
            _section('التطبيق', [
              _row(
                Icons.system_update_outlined,
                'شوف لو فيه تحديث',
                () => checkForUpdateNow(context),
                subtitle: _version.isEmpty ? null : 'النسخة $_version',
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  Icons.science_outlined,
                  color: context.colors.primary,
                ),
                title: const Text('النسخ التجريبية'),
                subtitle: const Text(
                  'توصلك الجديد قبل الكل، وممكن يكون فيه أعطال.',
                ),
                value: Store.instance.beta,
                // Not while an update is on its way.
                onChanged:
                    updater.phase == UpdatePhase.downloading ||
                        updater.phase == UpdatePhase.installing
                    ? null
                    : updater.setBeta,
              ),
              _row(
                Icons.help_outline_rounded,
                'اشرح لي التطبيق',
                () => _push(
                  'onboarding',
                  Builder(
                    builder: (page) => OnboardingScreen(
                      onDone: () => Navigator.of(page).pop(),
                    ),
                  ),
                ),
              ),
              _row(
                Icons.info_outline_rounded,
                'عن الناشر',
                () => _push('publisher', const PublisherScreen()),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  List<Widget> _account(Account account) {
    final c = context.colors;
    return [
      if (account.signedIn) ...[
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(account.email, style: const TextStyle(fontSize: 16)),
        ),
        _row(
          Icons.logout_rounded,
          'اخرج من الحساب',
          account.busy ? null : account.signOut,
        ),
      ] else
        _row(
          Icons.account_circle_outlined,
          'ادخل بحساب جوجل',
          account.busy ? null : account.signIn,
          subtitle: 'عشان نعرف نوصلك لو اشتكيت أو طلبت حاجة.',
        ),
      if (account.error != null)
        Text(account.error!, style: TextStyle(fontSize: 13, color: c.error)),
    ];
  }

  Widget _shortcut(IconData icon, String label, VoidCallback onTap) {
    final c = context.colors;
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: c.primary),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: context.colors.muted,
          ),
        ),
      ),
      SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ],
  );

  /// Icon, title, and an arrow that points onwards.
  Widget _row(
    IconData icon,
    String title,
    VoidCallback? onTap, {
    String? subtitle,
  }) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Icon(icon, color: c.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16)),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }
}
