import 'package:flutter/material.dart';

import '../services/azkar_service.dart';

class AzkarReaderScreen extends StatefulWidget {
  const AzkarReaderScreen({super.key, required this.category});

  final AzkarCategory category;

  @override
  State<AzkarReaderScreen> createState() => _AzkarReaderScreenState();
}

class _AzkarReaderScreenState extends State<AzkarReaderScreen> {
  late final Future<List<AzkarEntry>> _future;

  /// Session-only tap progress, keyed by entry id. Not persisted on purpose.
  final Map<int, int> _progress = {};

  @override
  void initState() {
    super.initState();
    _future = AzkarService.entries(widget.category);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(widget.category.title)),
      body: FutureBuilder<List<AzkarEntry>>(
        future: _future,
        builder: (context, snap) {
          final entries = snap.data;
          if (entries == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView.separated(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              28 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final entry = entries[i];
              final done = _progress[entry.id] ?? 0;
              final finished = done >= entry.count;
              final fadl = entry.fadl;

              // Material (not a coloured Container) so the ExpansionTile's
              // ripple paints on the card instead of being hidden behind it.
              return Material(
                color: finished
                    ? scheme.secondaryContainer
                    : scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      entry.text,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 21,
                        height: 2.0,
                        color: finished ? scheme.onSecondaryContainer : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          'التكرار $done / ${entry.count}',
                          style: text.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: finished
                                ? scheme.onSecondaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        const Spacer(),
                        if (finished)
                          Icon(Icons.check_circle_rounded,
                              color: scheme.primary)
                        else
                          FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(88, 44),
                            ),
                            onPressed: () => setState(
                              () => _progress[entry.id] = done + 1,
                            ),
                            child: const Text('سبّح'),
                          ),
                      ],
                    ),
                    if (fadl != null && fadl.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: const EdgeInsets.only(bottom: 8),
                          title: Text(
                            'الفضل والتخريج',
                            style: text.labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          children: [
                            Text(
                              fadl,
                              textAlign: TextAlign.right,
                              style: text.bodySmall?.copyWith(height: 1.7),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
