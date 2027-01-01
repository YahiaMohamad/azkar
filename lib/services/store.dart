import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridable so tests can pin the time.
DateTime Function() clock = DateTime.now;

/// An adhkar "day" starts at 3am, so late-night reading stays with its day.
String dayKey([DateTime? at]) {
  final d = (at ?? clock()).subtract(const Duration(hours: 3));
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

/// Which adhkar belong to this hour: morning, evening or sleep.
int categoryForNow([DateTime? at]) {
  final h = (at ?? clock()).hour;
  if (h >= 3 && h < 15) return 1;
  if (h >= 15 && h < 21) return 2;
  return 11;
}

class Progress {
  Progress({Map<int, int>? counts, this.index = 0, this.done = false})
    : counts = counts ?? {};

  final Map<int, int> counts;
  int index;
  bool done;

  bool get started => counts.isNotEmpty;
}

const fontSizes = <double>[23, 25, 27, 31, 35];

class Store {
  Store._(this._p);

  final SharedPreferences _p;

  static late Store instance;

  /// Bumped whenever reading progress changes.
  static final progressRevision = ValueNotifier<int>(0);

  static Future<Store> load() async =>
      instance = Store._(await SharedPreferences.getInstance());

  Progress progress(int category) {
    final raw = _p.getString('progress_$category');
    if (raw == null) return Progress();
    final j = json.decode(raw) as Map<String, dynamic>;
    if (j['day'] != dayKey()) return Progress();
    return Progress(
      index: j['index'] as int,
      done: j['done'] as bool,
      counts: (j['counts'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(int.parse(k), v as int),
      ),
    );
  }

  Future<void> saveProgress(int category, Progress p) async {
    await _write(category, p);
    progressRevision.value++;
  }

  Future<void> _write(int category, Progress p) => _p.setString(
    'progress_$category',
    json.encode({
      'day': dayKey(),
      'index': p.index,
      'done': p.done,
      'counts': p.counts.map((k, v) => MapEntry('$k', v)),
    }),
  );

  Future<void> clearProgress(int category) async {
    await _p.remove('progress_$category');
    progressRevision.value++;
  }

  int get fontStep => _p.getInt('fontStep') ?? 2;
  set fontStep(int v) => _p.setInt('fontStep', v);
  double get fontSize => fontSizes[fontStep.clamp(0, fontSizes.length - 1)];

  /// Bumped when the person picks another look.
  static final themeRevision = ValueNotifier<int>(0);

  /// `light`, `dark`, or `system` (follow the phone).
  String get theme => _p.getString('theme') ?? 'system';
  set theme(String v) {
    _p.setString('theme', v);
    themeRevision.value++;
  }

  bool get onboarded => _p.getBool('onboarded') ?? false;
  set onboarded(bool v) => _p.setBool('onboarded', v);

  bool get signInAsked => _p.getBool('signInAsked') ?? false;
  set signInAsked(bool v) => _p.setBool('signInAsked', v);

  /// Last catalogue of our apps that was downloaded.
  String? get catalog => _p.getString('catalog');
  set catalog(String? v) =>
      v == null ? _p.remove('catalog') : _p.setString('catalog', v);

  /// Last `versions.json` of our apps that was downloaded.
  String? get versions => _p.getString('versions');
  set versions(String? v) =>
      v == null ? _p.remove('versions') : _p.setString('versions', v);

  /// Don't offer the reminder again before this moment (ms since epoch).
  int get reminderAskAfter => _p.getInt('reminderAskAfter') ?? 0;
  set reminderAskAfter(int v) => _p.setInt('reminderAskAfter', v);

  bool reminderOn(String slot) => _p.getBool('reminder_$slot') ?? false;
  int reminderMinute(String slot) =>
      _p.getInt('reminderAt_$slot') ??
      (slot == 'morning' ? 6 * 60 + 30 : 16 * 60 + 30);
  Future<void> saveReminder(String slot, bool on, int minuteOfDay) async {
    await _p.setBool('reminder_$slot', on);
    await _p.setInt('reminderAt_$slot', minuteOfDay);
  }

  int get lastUpdateCheck => _p.getInt('updateCheck') ?? 0;
  set lastUpdateCheck(int v) => _p.setInt('updateCheck', v);
  String? get knownRelease => _p.getString('knownRelease');

  /// Words typed in the feedback form, kept: an update closes the app.
  String get feedbackDraft => _p.getString('feedbackDraft') ?? '';
  set feedbackDraft(String v) => _p.setString('feedbackDraft', v);

  /// Trial builds, for who asks for them.
  bool get beta => _p.getBool('beta') ?? false;
  set beta(bool v) => _p.setBool('beta', v);

  set knownRelease(String? v) =>
      v == null ? _p.remove('knownRelease') : _p.setString('knownRelease', v);

  /// The version that ran last time, to say when an update has landed.
  int get ranVersion => _p.getInt('ranVersion') ?? 0;
  set ranVersion(int v) => _p.setInt('ranVersion', v);

  int get updateHiddenUntil => _p.getInt('updateHidden') ?? 0;
  set updateHiddenUntil(int v) => _p.setInt('updateHidden', v);
}
