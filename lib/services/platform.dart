import 'package:flutter/services.dart';

/// Thin wrapper over the Kotlin side. Every call is safe when there is no
/// native side (tests, or an OS that refuses): it just does nothing.
class Native {
  static const channel = MethodChannel('tumaanina/native');

  static Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<int?> takeLaunchCategory() => _call<int>('takeLaunchCategory');
  static Future<void> keepScreenOn(bool on) => _call('keepScreenOn', on);
  static Future<void> share(String text) => _call('share', text);
  static Future<void> openUrl(String url) => _call('openUrl', url);
  static Future<void> openApp(String package, String url) =>
      _call('openApp', {'package': package, 'url': url});

  /// The version on the phone, 0 if the app is not installed.
  static Future<int> installedVersion(String package) async =>
      await _call<int>('installedVersion', package) ?? 0;

  static Future<Map<dynamic, dynamic>?> account() =>
      _call<Map<dynamic, dynamic>>('account');

  /// Null on success, else `cancelled`, `noAccount` or `failed`.
  static Future<String?> signIn() async {
    try {
      return await channel.invokeMethod<String>('signIn');
    } catch (_) {
      return 'failed';
    }
  }

  static Future<void> signOut() => _call('signOut');

  static Future<String?> filesDir() => _call<String>('filesDir');

  /// A random id shared by our apps on this phone (FamilyId.kt).
  static Future<String> phoneId() async => await _call<String>('phoneId') ?? '';
  static Future<String> device() async => await _call<String>('device') ?? '';

  /// A picture chosen by the person, shrunk, as base64 JPEG. Null if none.
  static Future<String?> pickImage() => _call<String>('pickImage');

  /// Our own screenshot as a JPEG small enough for a feedback, base64.
  static Future<String?> toJpeg(Uint8List png) => _call<String>('toJpeg', png);

  static Future<String> versionName() async =>
      await _call<String>('versionName') ?? '';

  static Future<bool> requestNotifications() async =>
      await _call<bool>('requestNotifications') ?? false;

  static Future<bool> setReminder({
    required String slot,
    required bool on,
    required int minuteOfDay,
    required String title,
    required String body,
    required int category,
  }) async =>
      await _call<bool>('setReminder', {
        'slot': slot,
        'on': on,
        'minute': minuteOfDay,
        'title': title,
        'body': body,
        'category': category,
      }) ??
      false;

  static Future<void> updateWidget(Map<String, Object> data) =>
      _call('updateWidget', data);

  static Future<bool> canInstall() async =>
      await _call<bool>('canInstall') ?? true;
  static Future<void> openInstallSettings() => _call('openInstallSettings');

  /// Our own update, without a confirmation where Android allows it.
  static Future<bool> installSelf(String path) async =>
      await _call<bool>('installSelf', path) ?? false;
  static Future<bool> install(String path) async =>
      await _call<bool>('install', path) ?? false;

  static Future<int> versionCode() async =>
      await _call<int>('versionCode') ?? 0;

  /// Downloads and verifies a release. Throws PlatformException with code
  /// `space`, `hash`, `package` or `network`. [package] is set for one of our
  /// other apps, and the file must then be that app.
  static Future<String> download(
    String url,
    String sha256,
    int size, {
    String? package,
  }) async => (await channel.invokeMethod<String>('download', {
    'url': url,
    'sha256': sha256,
    'size': size,
    'package': package,
  }))!;
}
