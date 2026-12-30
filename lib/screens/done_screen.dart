import 'package:flutter/material.dart';

import '../services/library.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/top_actions.dart';
import 'reader_screen.dart';
import 'sheets.dart';

class DoneScreen extends StatefulWidget {
  const DoneScreen({
    super.key,
    required this.library,
    required this.categoryId,
  });

  final Map<int, CategoryInfo> library;
  final int categoryId;

  @override
  State<DoneScreen> createState() => _DoneScreenState();
}

class _DoneScreenState extends State<DoneScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _offerReminder());
  }

  /// Finishing the morning set offers an evening reminder, and vice versa.
  void _offerReminder() {
    final slot = switch (widget.categoryId) {
      1 => 'evening',
      2 => 'morning',
      _ => null,
    };
    final store = Store.instance;
    if (slot == null || !mounted) return;
    if (store.reminderOn(slot)) return;
    if (clock().millisecondsSinceEpoch < store.reminderAskAfter) return;
    showReminderAsk(context, widget.library[reminderSlots[slot]]!, slot);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final info = widget.library[widget.categoryId]!;
    final next = switch (widget.categoryId) {
      1 => 'ونتقابل في أذكار المساء.',
      2 => 'ونتقابل قبل ما تنام.',
      _ => '',
    };
    return Scaffold(
      appBar: AppBar(actions: const [FeedbackButton(), SizedBox(width: 4)]),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(),
              const NoonMark(size: 120),
              const SizedBox(height: 18),
              Text(
                'خلّصت ${info.title}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'تقبّل الله منك. $next'.trim(),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, height: 1.7, color: c.muted),
              ),
              const SizedBox(height: 30),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('ارجع للرئيسية'),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () async {
                  await Store.instance.clearProgress(info.id);
                  if (!context.mounted) return;
                  Navigator.pushReplacement(
                    context,
                    categoryRoute(widget.library, info.id),
                  );
                },
                child: const Text('اقراها من الأول'),
              ),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}
