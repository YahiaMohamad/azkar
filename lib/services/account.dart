import 'package:flutter/foundation.dart';

import 'platform.dart';

/// Optional Google sign-in. Nothing in the app depends on it.
class Account extends ChangeNotifier {
  Account._();
  static final instance = Account._();

  /// False until the Firebase settings are built in; the UI then stays hidden.
  bool ready = false;
  String email = '';
  bool busy = false;
  String? error;

  bool get signedIn => email.isNotEmpty;

  Future<void> load() async {
    final state = await Native.account();
    ready = state?['ready'] == true;
    email = state?['email'] as String? ?? '';
    notifyListeners();
  }

  Future<bool> signIn() async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    final failure = await Native.signIn();
    busy = false;
    error = switch (failure) {
      null => null,
      'cancelled' => 'لغيت تسجيل الدخول.',
      'noAccount' =>
        'مفيش حساب جوجل على الموبايل ينفع. حدّث «خدمات Google Play» وجرّب تاني.',
      _ => 'الدخول مانفعش. اتأكد إن النت شغال وجرّب تاني.',
    };
    await load();
    return failure == null;
  }

  Future<void> signOut() async {
    await Native.signOut();
    await load();
  }

  @visibleForTesting
  void debugSet({required bool ready, String email = ''}) {
    this.ready = ready;
    this.email = email;
    error = null;
    busy = false;
    notifyListeners();
  }
}
