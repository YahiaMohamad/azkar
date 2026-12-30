import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/azkar_service.dart';
import '../services/display.dart';
import '../services/library.dart';
import '../services/platform.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/top_actions.dart';
import '../services/insider.dart';
import 'done_screen.dart';
import 'sheets.dart';

/// Focus mode: one dhikr on screen, counted with a tap anywhere on it.
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.library,
    required this.categoryId,
    this.startAt,
  });

  final Map<int, CategoryInfo> library;
  final int categoryId;
  final int? startAt;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final CategoryInfo info = widget.library[widget.categoryId]!;
  late final Progress progress = Store.instance.progress(info.id);
  late final PageController pages;
  late int index;
  bool _moving = false;

  @override
  void initState() {
    super.initState();
    // A finished set starts over.
    if (progress.done && widget.startAt == null) {
      progress
        ..counts.clear()
        ..index = 0
        ..done = false;
    }
    index = (widget.startAt ?? progress.index).clamp(0, info.count - 1);
    pages = PageController(initialPage: index);
    Native.keepScreenOn(true);
  }

  @override
  void dispose() {
    Native.keepScreenOn(false);
    pages.dispose();
    super.dispose();
  }

  int countOf(AzkarEntry e) => progress.counts[e.id] ?? 0;

  Future<void> _save() async {
    progress.index = index;
    await Store.instance.saveProgress(info.id, progress);
  }

  void _go(int to) {
    if (to < 0 || to >= info.count) return;
    pages.animateToPage(
      to,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  Future<void> _tap(AzkarEntry e) async {
    if (_moving) return;
    final done = countOf(e);
    if (done >= e.count) {
      if (index < info.count - 1) _go(index + 1);
      return;
    }
    setState(() => progress.counts[e.id] = done + 1);
    final completed = done + 1 == e.count;
    completed ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    if (completed) Insider.instance.count('dhikr_done');
    await _save();
    if (!completed || !mounted) return;

    final next = _nextIncomplete();
    if (next == null) {
      return _finish();
    }
    _moving = true;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _moving = false;
    if (mounted) _go(next);
  }

  /// The next unfinished dhikr after this one, else the first skipped one.
  int? _nextIncomplete() {
    for (var i = 1; i < info.count; i++) {
      final at = (index + i) % info.count;
      final e = info.entries[at];
      if (countOf(e) < e.count) return at;
    }
    return null;
  }

  void _undo(AzkarEntry e) {
    final done = countOf(e);
    if (done == 0) return;
    HapticFeedback.selectionClick();
    setState(() => progress.counts[e.id] = done - 1);
    _save();
  }

  Future<void> _finish() async {
    progress.done = true;
    Insider.instance.count('set_done');
    await _save();
    await syncWidget(widget.library);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => TrackScreen(
          'done',
          child: DoneScreen(library: widget.library, categoryId: info.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final entry = info.entries[index];
    final done = countOf(entry);
    return PopScope(
      onPopInvokedWithResult: (_, __) => syncWidget(widget.library),
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(info.title),
          actions: [
            TextButton(
              onPressed: () => showFontSheet(context, () => setState(() {})),
              child: const Text('الخط'),
            ),
            const FeedbackButton(),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(child: ThinBar((index + 1) / info.count)),
                    const SizedBox(width: 12),
                    Text(
                      '${ar(index + 1)} من ${ar(info.count)}',
                      style: TextStyle(fontSize: 14, color: c.muted),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: pages,
                  itemCount: info.count,
                  onPageChanged: (i) {
                    setState(() => index = i);
                    // Browsing alone is not progress worth resuming.
                    if (progress.started) _save();
                  },
                  itemBuilder: (context, i) => _DhikrCard(
                    entry: info.entries[i],
                    onTap: () => _tap(info.entries[i]),
                  ),
                ),
              ),
              if (progress.counts.isEmpty)
                Text(
                  'اضغط على الكلام أو الدايرة عشان تعدّ',
                  style: TextStyle(fontSize: 13, color: c.muted),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SizedBox(
                      width: 78,
                      child: TextButton(
                        onPressed: index == 0 ? null : () => _go(index - 1),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('السابق'),
                        ),
                      ),
                    ),
                    CounterButton(
                      done: done,
                      total: entry.count,
                      onTap: () => _tap(entry),
                      onLongPress: () => _undo(entry),
                    ),
                    SizedBox(
                      width: 78,
                      child: TextButton(
                        onPressed: index == info.count - 1
                            ? null
                            : () => _go(index + 1),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('التالي'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({required this.entry, required this.onTap});

  final AzkarEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shown = displayText(entry.text);
    final fadl = entry.fadl;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Material(
        color: c.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: c.line),
        ),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: InkWell(
                      onTap: onTap,
                      onLongPress: () => showTextActions(
                        context,
                        shown.reference == null
                            ? shown.body
                            : '${shown.body}\n[${shown.reference}]',
                      ),
                      child: LayoutBuilder(
                        builder: (context, box) => SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: math.max(0, box.maxHeight - 42),
                              minWidth: double.infinity,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  shown.body,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: kReadFont,
                                    // Any letter spacing pushes ayah numbers out of their marker.
                                    letterSpacing: 0,
                                    fontSize: Store.instance.fontSize,
                                    height: 1.9,
                                  ),
                                ),
                                if (shown.reference != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Text(
                                      shown.reference!,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: c.muted,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 24,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [c.card.withAlpha(0), c.card],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (entry.count > 1 || fadl != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: Row(
                  children: [
                    if (entry.count > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.soft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'بيتقال ${times(entry.count)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (fadl != null)
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: c.ink),
                        onPressed: () => showFadl(context, fadl),
                        child: const Text('فضله ومصدره'),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The big counter in the thumb zone. Long press takes one back.
class CounterButton extends StatelessWidget {
  const CounterButton({
    super.key,
    required this.done,
    required this.total,
    required this.onTap,
    required this.onLongPress,
    this.size = 112,
  });

  final int done, total;
  final VoidCallback onTap, onLongPress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final complete = done >= total;
    return Semantics(
      button: true,
      label: 'عدّاد: ${ar(done)} من ${ar(total)}. اضغط للعدّ',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Positioned.fill(
              child: CircularProgressIndicator(
                value: done / total,
                strokeWidth: 7,
                strokeAlign: -1,
                strokeCap: StrokeCap.round,
                backgroundColor: c.line,
                color: c.accent,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Material(
                color: c.hero,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  onLongPress: onLongPress,
                  child: Center(
                    child: complete
                        ? Icon(Icons.check_rounded, size: 40, color: c.onHero)
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                done == 0 ? 'عدّ' : ar(done),
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                  fontSize: done == 0 ? 24 : 32,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700,
                                  color: c.onHero,
                                ),
                              ),
                              if (total > 1)
                                Text(
                                  'من ${ar(total)}',
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: c.onHero,
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Virtues and names: something to read, with no counting.
class ArticleScreen extends StatefulWidget {
  const ArticleScreen({super.key, required this.info, this.startAt});

  final CategoryInfo info;
  final int? startAt;

  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  final _target = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.startAt != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _target.currentContext;
        if (ctx != null) Scrollable.ensureVisible(ctx);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(widget.info.title),
        actions: [
          TextButton(
            onPressed: () => showFontSheet(context, () => setState(() {})),
            child: const Text('الخط'),
          ),
          const FeedbackButton(),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < widget.info.count; i++)
                _article(context, c, i),
            ],
          ),
        ),
      ),
    );
  }

  Widget _article(BuildContext context, AppColors c, int i) {
    final e = widget.info.entries[i];
    final shown = displayText(e.text);
    return Padding(
      key: i == widget.startAt ? _target : null,
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
        child: GestureDetector(
          onLongPress: () => showTextActions(context, shown.body),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                shown.body,
                style: TextStyle(
                  fontFamily: kReadFont,
                  // Any letter spacing pushes ayah numbers out of their marker.
                  letterSpacing: 0,
                  fontSize: Store.instance.fontSize - 2,
                  height: 1.9,
                ),
              ),
              if (e.fadl != null)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    style: TextButton.styleFrom(foregroundColor: c.ink),
                    onPressed: () => showFadl(context, e.fadl!),
                    child: const Text('فضله ومصدره'),
                  ),
                )
              else
                const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a category in the right kind of screen.
Route<void> categoryRoute(
  Map<int, CategoryInfo> library,
  int id, {
  int? startAt,
}) => MaterialPageRoute<void>(
  builder: (_) => readingCategories.contains(id)
      ? TrackScreen(
          'article',
          child: ArticleScreen(info: library[id]!, startAt: startAt),
        )
      : TrackScreen(
          'reader',
          child: ReaderScreen(
            library: library,
            categoryId: id,
            startAt: startAt,
          ),
        ),
);
