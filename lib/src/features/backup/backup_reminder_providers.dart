import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/preferences.dart';

part 'backup_reminder_providers.g.dart';

const _exportedKey = 'last_backup_export';
const _snoozedKey = 'backup_reminder_snoozed';

/// How old the last export may get, and how long "Later" hides the reminder.
const _exportMaxAge = Duration(days: 30);
const _snoozeFor = Duration(days: 7);

/// Whether to remind the user to export a backup. Only the web build shows the
/// reminder: a browser may delete the data it keeps.
@Riverpod(keepAlive: true)
class BackupReminder extends _$BackupReminder {
  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    bool within(String key, Duration age) {
      final at = DateTime.tryParse(prefs.getString(key) ?? '');
      return at != null && DateTime.now().difference(at) < age;
    }

    return !within(_exportedKey, _exportMaxAge) &&
        !within(_snoozedKey, _snoozeFor);
  }

  Future<void> exported() => _stamp(_exportedKey);

  Future<void> snooze() => _stamp(_snoozedKey);

  Future<void> _stamp(String key) async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(key, DateTime.now().toIso8601String());
    ref.invalidateSelf();
  }
}
