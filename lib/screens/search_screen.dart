import 'package:flutter/material.dart';

import '../services/display.dart';
import '../services/library.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/top_actions.dart';
import 'reader_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.library});

  final Map<int, CategoryInfo> library;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

typedef _Hit = ({int category, int? index, String title, String? snippet});

class _SearchScreenState extends State<SearchScreen> {
  late final List<(int, int, String)> _texts = [
    for (final info in widget.library.values)
      for (var i = 0; i < info.count; i++)
        (info.id, i, searchKey(info.entries[i].text)),
  ];
  String _query = '';

  List<_Hit> _search() {
    final q = searchKey(_query);
    if (q.length < 2) return const [];
    final hits = <_Hit>[
      for (final info in widget.library.values)
        if (searchKey(info.title).contains(q) ||
            searchKey(info.category.title).contains(q))
          (category: info.id, index: null, title: info.title, snippet: null),
    ];
    for (final (cat, i, text) in _texts) {
      final at = text.indexOf(q);
      if (at < 0) continue;
      final from = at > 30 ? at - 30 : 0;
      final to = (at + q.length + 50).clamp(0, text.length);
      hits.add((
        category: cat,
        index: i,
        title: widget.library[cat]!.title,
        snippet: ar('${from > 0 ? '…' : ''}${text.substring(from, to)}…'),
      ));
      if (hits.length >= 60) break;
    }
    return hits;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hits = _search();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        actions: const [FeedbackButton(), SizedBox(width: 4)],
        title: TextField(
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'دوّر على ذكر أو دعاء',
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      body: SafeArea(
        child: searchKey(_query).length >= 2 && hits.isEmpty
            ? Center(
                child: Text(
                  'مفيش نتايج. جرّب كلمة تانية.',
                  style: TextStyle(color: c.muted),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: hits.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final h = hits[i];
                  return SoftCard(
                    padding: const EdgeInsets.all(14),
                    onTap: () => Navigator.push(
                      context,
                      categoryRoute(
                        widget.library,
                        h.category,
                        startAt: h.index,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          h.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (h.snippet != null)
                          Text(
                            h.snippet!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: kReadFont,
                              // Any letter spacing pushes ayah numbers out of their marker.
                              letterSpacing: 0,
                              fontSize: 19,
                              height: 1.7,
                              color: c.muted,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
