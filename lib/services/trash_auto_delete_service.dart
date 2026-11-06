import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/note.dart';
import '../repositories/notes_repository.dart';

enum TrashRetention {
  oneDay(days: 1, label: '1 day'),
  sevenDays(days: 7, label: '7 days'),
  fourteenDays(days: 14, label: '14 days'),
  thirtyDays(days: 30, label: '30 days');

  final int days;
  final String label;

  const TrashRetention({required this.days, required this.label});
}

class TrashAutoDeleteSettings {
  static const String _enabledKey = 'sensus_trash_auto_delete_enabled';
  static const String _retentionKey = 'sensus_trash_auto_delete_retention';

  static const TrashRetention defaultRetention = TrashRetention.sevenDays;

  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(false);
  static final ValueNotifier<TrashRetention> retention =
      ValueNotifier<TrashRetention>(defaultRetention);

  static Future<void> init({FlutterSecureStorage? storage}) async {
    try {
      final s = storage ?? const FlutterSecureStorage();
      final storedEnabled = await s.read(key: _enabledKey);
      final storedRetention = await s.read(key: _retentionKey);
      enabled.value = storedEnabled == 'true';
      retention.value = TrashRetention.values.firstWhere(
        (value) => value.name == storedRetention,
        orElse: () => defaultRetention,
      );
    } catch (_) {
      enabled.value = false;
      retention.value = defaultRetention;
    }
  }

  static Future<void> setEnabled(
    bool value, {
    FlutterSecureStorage? storage,
  }) async {
    enabled.value = value;
    try {
      final s = storage ?? const FlutterSecureStorage();
      await s.write(key: _enabledKey, value: value ? 'true' : 'false');
    } catch (_) {}
  }

  static Future<void> setRetention(
    TrashRetention value, {
    FlutterSecureStorage? storage,
  }) async {
    retention.value = value;
    try {
      final s = storage ?? const FlutterSecureStorage();
      await s.write(key: _retentionKey, value: value.name);
    } catch (_) {}
  }
}

abstract final class TrashAutoDeleteService {
  static DateTime cutoffFor(TrashRetention retention, DateTime now) {
    final local = now.toLocal();
    return DateTime(
      local.year,
      local.month,
      local.day,
    ).subtract(Duration(days: retention.days));
  }

  static Future<int> run(NotesRepository repository, {DateTime? now}) async {
    if (!TrashAutoDeleteSettings.enabled.value) return 0;

    final cutoff = cutoffFor(
      TrashAutoDeleteSettings.retention.value,
      now ?? DateTime.now(),
    );
    final expiredIds = repository
        .getNotesByFolder(NoteFolder.trash)
        .where(
          (note) => note.trashedAt != null && !note.trashedAt!.isAfter(cutoff),
        )
        .map((note) => note.id)
        .toList();
    if (expiredIds.isEmpty) return 0;

    await repository.deleteNotes(expiredIds);
    return expiredIds.length;
  }
}
