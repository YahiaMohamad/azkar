import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class AzkarCategory {
  final int id;
  final int order;
  final String title;
  final int count;
  final String file;

  const AzkarCategory({
    required this.id,
    required this.order,
    required this.title,
    required this.count,
    required this.file,
  });

  factory AzkarCategory.fromJson(Map<String, dynamic> j) => AzkarCategory(
        id: j['id'] as int,
        order: j['order'] as int,
        title: j['title'] as String,
        count: j['count'] as int,
        file: j['file'] as String,
      );
}

class AzkarEntry {
  final int id;
  final String text;
  final int count;
  final String? fadl;

  const AzkarEntry({
    required this.id,
    required this.text,
    required this.count,
    this.fadl,
  });

  factory AzkarEntry.fromJson(Map<String, dynamic> j) => AzkarEntry(
        id: j['id'] as int,
        text: j['text'] as String,
        count: j['count'] as int,
        fadl: j['fadl'] as String?,
      );
}

class AzkarService {
  static List<AzkarCategory>? _categories;
  static final Map<int, List<AzkarEntry>> _entriesCache = {};

  static Future<List<AzkarCategory>> categories() async {
    if (_categories != null) return _categories!;
    final raw = await rootBundle.loadString('assets/azkar/index.json');
    final j = json.decode(raw) as Map<String, dynamic>;
    final list = (j['categories'] as List)
        .map((e) => AzkarCategory.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    _categories = list;
    return list;
  }

  static Future<List<AzkarEntry>> entries(AzkarCategory category) async {
    final cached = _entriesCache[category.id];
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/azkar/${category.file}');
    final j = json.decode(raw) as Map<String, dynamic>;
    final list = (j['entries'] as List)
        .map((e) => AzkarEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    _entriesCache[category.id] = list;
    return list;
  }
}
