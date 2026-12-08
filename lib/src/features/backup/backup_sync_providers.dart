import 'dart:convert';
import 'dart:math';

import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/preferences.dart';
import '../../data/providers.dart';
import 'data/backup_folder.dart';
import 'domain/backup_bundle.dart';
import 'domain/backup_parser.dart';

part 'backup_sync_providers.g.dart';

final _log = Logger('backup');

const _folderKey = 'backup_folder';
const _folderLabelKey = 'backup_folder_label';
const _autoKey = 'backup_auto';
const _deviceKey = 'backup_device_id';
const _lastAtKey = 'backup_last_at';
const _lastOkKey = 'backup_last_ok';

/// Result of a backup or merge, for the settings screen to show.
enum BackupSyncOutcome { done, nothingToBackup, nothingNew, failed }

class BackupSyncState {
  const BackupSyncState({
    this.folderLabel,
    this.auto = true,
    this.lastAt,
    this.lastOk = true,
    this.busy = false,
  });

  /// Name of the chosen folder, or null when none is set.
  final String? folderLabel;

  /// Back up by itself after each successful import.
  final bool auto;

  /// When the last backup ran, and whether it worked.
  final DateTime? lastAt;
  final bool lastOk;
  final bool busy;

  bool get hasFolder => folderLabel != null;

  BackupSyncState copyWith({
    String? folderLabel,
    bool clearFolder = false,
    bool? auto,
    DateTime? lastAt,
    bool? lastOk,
    bool? busy,
  }) => BackupSyncState(
    folderLabel: clearFolder ? null : folderLabel ?? this.folderLabel,
    auto: auto ?? this.auto,
    lastAt: lastAt ?? this.lastAt,
    lastOk: lastOk ?? this.lastOk,
    busy: busy ?? this.busy,
  );
}

/// Backs up to, and merges from, a folder that a sync service (Drive,
/// OneDrive, Syncthing...) mirrors online. The app never signs in anywhere.
@Riverpod(keepAlive: true)
class BackupSync extends _$BackupSync {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  BackupSyncState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final at = prefs.getInt(_lastAtKey);
    return BackupSyncState(
      folderLabel: prefs.getString(_folderKey) == null
          ? null
          : prefs.getString(_folderLabelKey) ?? '',
      auto: prefs.getBool(_autoKey) ?? true,
      lastAt: at == null ? null : DateTime.fromMillisecondsSinceEpoch(at),
      lastOk: prefs.getBool(_lastOkKey) ?? true,
    );
  }

  /// Short random id of this install, in the backup's file name.
  String get _deviceId {
    var id = _prefs.getString(_deviceKey);
    if (id == null) {
      final rng = Random.secure();
      id = List.generate(8, (_) => rng.nextInt(16).toRadixString(16)).join();
      _prefs.setString(_deviceKey, id);
    }
    return id;
  }

  String get _ownFile => 'solaris-record-$_deviceId.json';

  BackupFolder? get _folder {
    final ref = _prefs.getString(_folderKey);
    return ref == null
        ? null
        : BackupFolder.open(
            ref,
            onRefChanged: (renewed) => _prefs.setString(_folderKey, renewed),
          );
  }

  /// Lets the user pick the folder. Returns false when cancelled.
  Future<bool> chooseFolder() async {
    final picked = await BackupFolder.pick();
    if (picked == null) return false;
    await _prefs.setString(_folderKey, picked.ref);
    await _prefs.setString(_folderLabelKey, picked.label);
    state = state.copyWith(folderLabel: picked.label);
    _log.info('Backup folder chosen');
    return true;
  }

  Future<void> clearFolder() async {
    await _prefs.remove(_folderKey);
    await _prefs.remove(_folderLabelKey);
    state = state.copyWith(clearFolder: true);
  }

  Future<void> setAuto(bool value) async {
    await _prefs.setBool(_autoKey, value);
    state = state.copyWith(auto: value);
  }

  Future<BackupBundle> _bundle() async {
    final version = (await PackageInfo.fromPlatform()).version;
    return ref
        .read(conveneRepositoryProvider)
        .exportBundle(now: DateTime.now(), appVersion: version);
  }

  /// Writes this device's backup file into the folder.
  Future<BackupSyncOutcome> backupNow() async {
    final folder = _folder;
    if (folder == null || state.busy) return BackupSyncOutcome.failed;
    state = state.copyWith(busy: true);
    var ok = false;
    try {
      final bundle = await _bundle();
      if (bundle.accounts.isEmpty) {
        ok = true;
        return BackupSyncOutcome.nothingToBackup;
      }
      await folder.write(_ownFile, utf8.encode(bundle.encode()));
      ok = true;
      _log.info(
        'Backed up to folder accounts=${bundle.accounts.length} '
        'records=${bundle.recordCount}',
      );
      return BackupSyncOutcome.done;
    } on Object catch (e, st) {
      _log.warning('Folder backup failed', e, st);
      return BackupSyncOutcome.failed;
    } finally {
      final now = DateTime.now();
      await _prefs.setInt(_lastAtKey, now.millisecondsSinceEpoch);
      await _prefs.setBool(_lastOkKey, ok);
      state = state.copyWith(busy: false, lastAt: now, lastOk: ok);
    }
  }

  /// Runs after an import when automatic backup is on. Never throws, so it
  /// can not disturb the import.
  Future<void> autoBackup() async {
    if (!state.hasFolder || !state.auto) return;
    await backupNow();
  }

  /// Merges the other devices' backups into the local data. Returns the
  /// outcome and how many records were new.
  Future<({BackupSyncOutcome outcome, int newRecords})>
  mergeFromFolder() async {
    final folder = _folder;
    if (folder == null || state.busy) {
      return (outcome: BackupSyncOutcome.failed, newRecords: 0);
    }
    state = state.copyWith(busy: true);
    try {
      final repo = ref.read(conveneRepositoryProvider);
      var fresh = 0;
      var read = 0;
      for (final file in await folder.list()) {
        final name = file.name;
        if (!name.startsWith('solaris-record-') || !name.endsWith('.json')) {
          continue;
        }
        if (name == _ownFile) continue;
        try {
          final bundle = parseBackup(utf8.decode(await folder.read(file)));
          fresh += (await repo.importBundle(bundle)).newRecords;
          read++;
        } on Object catch (e) {
          // One bad or newer file must not stop the others.
          _log.warning('Skipped backup file: $e');
        }
      }
      ref.invalidate(storageUsageProvider);
      _log.info('Merged from folder files=$read new=$fresh');
      return (
        outcome: fresh == 0
            ? BackupSyncOutcome.nothingNew
            : BackupSyncOutcome.done,
        newRecords: fresh,
      );
    } on Object catch (e, st) {
      _log.warning('Folder merge failed', e, st);
      return (outcome: BackupSyncOutcome.failed, newRecords: 0);
    } finally {
      state = state.copyWith(busy: false);
    }
  }
}
