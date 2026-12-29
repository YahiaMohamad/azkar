import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'catalog.dart';
import 'platform.dart';
import 'updater.dart';

/// Downloads of our other apps, kept here so they go on when the screen is left.
class FamilyDownloads extends ChangeNotifier {
  FamilyDownloads._();
  static final instance = FamilyDownloads._();

  final _progress = <String, double>{};
  final _failed = <String>{};

  /// Null when nothing is downloading for this app.
  double? progress(String id) => _progress[id];
  bool failed(String id) => _failed.contains(id);

  /// Downloads, checks and hands the file to Android's installer.
  Future<void> start(String id, AppVersion v) async {
    if (_progress.containsKey(id)) return;
    _progress[id] = 0;
    _failed.remove(id);
    notifyListeners();
    Updater.instance.listen();
    try {
      final file = await Native.download(v.url, v.sha256, v.size, package: id);
      await Native.install(file);
    } on PlatformException {
      _failed.add(id);
    } on MissingPluginException {
      _failed.add(id);
    } finally {
      _progress.remove(id);
      notifyListeners();
    }
  }

  void onProgress(String id, double value) {
    if (!_progress.containsKey(id)) return;
    _progress[id] = value;
    notifyListeners();
  }
}
