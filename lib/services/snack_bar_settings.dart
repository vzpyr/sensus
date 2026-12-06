import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SnackBarSettings {
  static const String _autoDismissKey = 'sensus_snack_bar_auto_dismiss';
  static const String _durationKey = 'sensus_snack_bar_duration_seconds';

  static const int defaultDurationSeconds = 4;
  static const List<int> durationOptions = [2, 4, 6, 8, 10];

  static final ValueNotifier<bool> autoDismiss = ValueNotifier<bool>(false);
  static final ValueNotifier<int> durationSeconds = ValueNotifier<int>(
    defaultDurationSeconds,
  );

  static Future<void> init({FlutterSecureStorage? storage}) async {
    try {
      final s = storage ?? const FlutterSecureStorage();
      final storedAutoDismiss = await s.read(key: _autoDismissKey);
      final storedDuration = int.tryParse(
        await s.read(key: _durationKey) ?? '',
      );
      autoDismiss.value = storedAutoDismiss == 'true';
      durationSeconds.value = durationOptions.contains(storedDuration)
          ? storedDuration!
          : defaultDurationSeconds;
    } catch (_) {
      autoDismiss.value = false;
      durationSeconds.value = defaultDurationSeconds;
    }
  }

  static Future<void> setAutoDismiss(
    bool value, {
    FlutterSecureStorage? storage,
  }) async {
    autoDismiss.value = value;
    try {
      final s = storage ?? const FlutterSecureStorage();
      await s.write(key: _autoDismissKey, value: value ? 'true' : 'false');
    } catch (_) {}
  }

  static Future<void> setDurationSeconds(
    int value, {
    FlutterSecureStorage? storage,
  }) async {
    if (!durationOptions.contains(value)) return;
    durationSeconds.value = value;
    try {
      final s = storage ?? const FlutterSecureStorage();
      await s.write(key: _durationKey, value: '$value');
    } catch (_) {}
  }
}
