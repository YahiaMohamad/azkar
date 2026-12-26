import 'azkar_service.dart';
import 'display.dart';
import 'platform.dart';
import 'store.dart';

/// Categories that are articles to read rather than adhkar to count.
const readingCategories = {18, 19, 23, 24, 25};

const homeGroups = <(String, List<int>)>[
  ('أدعية', [20, 21, 15, 28, 14]),
  ('مواقف يومية', [5, 6, 10, 22, 4, 7, 13, 17, 27, 26]),
  ('للقراية', [18, 19, 24, 23, 25, 16]),
];

class CategoryInfo {
  const CategoryInfo(this.category, this.entries);

  final AzkarCategory category;
  final List<AzkarEntry> entries;

  int get id => category.id;
  String get title => shortTitle(id, category.title);
  int get count => entries.length;

  /// About 900 bare letters a minute of unhurried reading.
  int get readingMinutes {
    var letters = 0;
    for (final e in entries) {
      letters += stripMarks(e.text).length * e.count;
    }
    return (letters / 900).ceil().clamp(1, 999);
  }
}

Future<Map<int, CategoryInfo>> loadLibrary() async {
  final out = <int, CategoryInfo>{};
  for (final c in await AzkarService.categories()) {
    out[c.id] = CategoryInfo(c, await AzkarService.entries(c));
  }
  return out;
}

/// The home-screen widget shows the same "now" card as the app.
Future<void> syncWidget(Map<int, CategoryInfo> library) async {
  final data = <String, Object>{'day': dayKey()};
  for (final id in const [1, 2, 11]) {
    final info = library[id]!;
    final p = Store.instance.progress(id);
    final done = p.done
        ? info.count
        : info.entries.where((e) => (p.counts[e.id] ?? 0) >= e.count).length;
    data['done_$id'] = done;
    data['total_$id'] = info.count;
  }
  await Native.updateWidget(data);
}

const reminderSlots = {'morning': 1, 'evening': 2};

Future<bool> applyReminder(
  CategoryInfo info,
  String slot,
  bool on,
  int minute,
) async {
  final ok = await Native.setReminder(
    slot: slot,
    on: on,
    minuteOfDay: minute,
    title: info.title,
    body: '${adhkar(info.count)} · حوالي ${minutes(info.readingMinutes)}',
    category: info.id,
  );
  await Store.instance.saveReminder(slot, on, minute);
  return ok;
}

String clockLabel(int minuteOfDay) {
  final h = minuteOfDay ~/ 60, m = minuteOfDay % 60;
  final twelve = h % 12 == 0 ? 12 : h % 12;
  return '${ar(twelve)}:${ar(m.toString().padLeft(2, '0'))} ${h < 12 ? 'ص' : 'م'}';
}
