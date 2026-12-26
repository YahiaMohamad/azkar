import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/display.dart';
import '../services/library.dart';
import '../services/platform.dart';
import '../services/store.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';

Future<T?> showAppSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
            child: child,
          ),
        ),
      ),
    );

Widget sheetTitle(String text) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: Text(
    text,
    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
  ),
);

Future<void> showFadl(BuildContext context, String raw) {
  final fadl = parseFadl(raw);
  final c = context.colors;
  return showAppSheet(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheetTitle('فضله ومصدره'),
        if (fadl.body.isNotEmpty)
          Text(fadl.body, style: const TextStyle(fontSize: 17, height: 1.85)),
        if (fadl.sources.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 4),
            child: Text(
              'المصادر',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: c.muted,
              ),
            ),
          ),
          for (final s in fadl.sources)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: Text(s, style: const TextStyle(fontSize: 15, height: 1.7)),
            ),
        ],
      ],
    ),
  );
}

Future<void> showFontSheet(BuildContext context, VoidCallback onChanged) =>
    showAppSheet(
      context,
      StatefulBuilder(
        builder: (context, setState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              sheetTitle('حجم الخط'),
              FontPicker(
                onChanged: () {
                  setState(() {});
                  onChanged();
                },
              ),
            ],
          );
        },
      ),
    );

class FontPicker extends StatefulWidget {
  const FontPicker({super.key, this.onChanged});

  final VoidCallback? onChanged;

  @override
  State<FontPicker> createState() => _FontPickerState();
}

class _FontPickerState extends State<FontPicker> {
  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 80,
          child: Center(
            child: Text(
              'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
              style: TextStyle(
                fontFamily: kReadFont,
                fontSize: store.fontSize,
                height: 1.9,
              ),
            ),
          ),
        ),
        Row(
          children: [
            const Text('أ', style: TextStyle(fontSize: 15)),
            Expanded(
              child: Slider(
                value: store.fontStep.toDouble(),
                max: fontSizes.length - 1,
                divisions: fontSizes.length - 1,
                semanticFormatterCallback: (v) => 'حجم ${ar(v.round() + 1)}',
                onChanged: (v) {
                  setState(() => store.fontStep = v.round());
                  widget.onChanged?.call();
                },
              ),
            ),
            const Text('أ', style: TextStyle(fontSize: 25)),
          ],
        ),
      ],
    );
  }
}

/// Copy or share one dhikr.
Future<void> showTextActions(BuildContext context, String text) {
  final messenger = ScaffoldMessenger.of(context);
  return showAppSheet(
    context,
    Builder(
      builder: (sheet) {
        return Column(
          children: [
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('انسخ'),
              onTap: () async {
                Navigator.pop(sheet);
                await Clipboard.setData(ClipboardData(text: text));
                messenger.showSnackBar(const SnackBar(content: Text('اتنسخ')));
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_rounded),
              title: const Text('شارك'),
              onTap: () {
                Navigator.pop(sheet);
                Native.share(text);
              },
            ),
          ],
        );
      },
    ),
  );
}

/// Offered once, after finishing the morning or evening adhkar.
Future<void> showReminderAsk(
  BuildContext context,
  CategoryInfo other,
  String slot,
) {
  final store = Store.instance;
  final c = context.colors;
  final minute = store.reminderMinute(slot);
  store.reminderAskAfter = clock()
      .add(const Duration(days: 30))
      .millisecondsSinceEpoch;
  return showAppSheet(
    context,
    Builder(
      builder: (sheet) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: c.soft,
              child: Icon(Icons.notifications_none_rounded, color: c.primary),
            ),
            const SizedBox(height: 14),
            Text(
              'نفكّرك ب${other.title}؟',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'تنبيه واحد هادي كل يوم الساعة ${clockLabel(minute)}، وتقدر تغيّر معاده أو تقفله وقت ما تحب.',
              style: TextStyle(fontSize: 16, height: 1.8, color: c.muted),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: () async {
                Navigator.pop(sheet);
                if (await Native.requestNotifications()) {
                  await applyReminder(other, slot, true, minute);
                } else {
                  // Refused in the system dialog: never ask again.
                  store.reminderAskAfter = 1 << 52;
                }
              },
              child: const Text('أيوه، فكّرني'),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(sheet),
                child: const Text('مش دلوقتي'),
              ),
            ),
          ],
        );
      },
    ),
  );
}

Future<void> showReminderSettings(
  BuildContext context,
  Map<int, CategoryInfo> library,
) => showAppSheet(
  context,
  StatefulBuilder(
    builder: (context, setState) {
      final store = Store.instance;
      Widget row(String slot) {
        final info = library[reminderSlots[slot]]!;
        final on = store.reminderOn(slot);
        final minute = store.reminderMinute(slot);
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: minute ~/ 60,
                          minute: minute % 60,
                        ),
                      );
                      if (t == null) return;
                      await applyReminder(
                        info,
                        slot,
                        on,
                        t.hour * 60 + t.minute,
                      );
                      setState(() {});
                    },
                    child: Text('الساعة ${clockLabel(minute)} · غيّر المعاد'),
                  ),
                ],
              ),
            ),
            Switch(
              value: on,
              onChanged: (v) async {
                if (v && !await Native.requestNotifications()) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'الإشعارات مقفولة. افتحها من إعدادات الموبايل.',
                        ),
                      ),
                    );
                    Navigator.pop(context);
                  }
                  return;
                }
                await applyReminder(info, slot, v, minute);
                setState(() {});
              },
            ),
          ],
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [sheetTitle('التذكير'), row('morning'), row('evening')],
      );
    },
  ),
);

Future<void> showAbout_(BuildContext context) => showAppSheet(
  context,
  Column(
    children: [
      const NoonMark(size: 72),
      const SizedBox(height: 6),
      const Wordmark(size: 26),
      const SizedBox(height: 10),
      const NameVerse(),
      const SizedBox(height: 16),
      Text(
        'الأذكار والأدعية كلها شغالة من غير نت، ومن غير إعلانات.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, color: context.colors.muted),
      ),
      const SizedBox(height: 8),
    ],
  ),
);
