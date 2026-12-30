import 'package:flutter/foundation.dart';

import 'backup_folder_io.dart'
    if (dart.library.js_interop) 'backup_folder_web.dart'
    as platform;

/// Where a synced backup folder can be chosen: a plain path on Windows and
/// Linux, a Storage Access Framework tree on Android, a security-scoped
/// bookmark on macOS (the sandbox forgets a picked folder when the app quits).
/// iOS is left out: no bookmark flow is in place for it yet. A browser has no
/// folder to keep.
bool get backupFolderSupported => platform.backupFolderSupported;

/// A file inside the backup folder.
class BackupFolderFile {
  const BackupFolderFile({required this.name, required this.ref});

  final String name;

  /// Path (desktop) or content URI (Android), whatever `read` needs.
  final String ref;
}

/// A folder the user picked, as saved in the preferences.
class BackupFolderLocation {
  const BackupFolderLocation({required this.ref, required this.label});

  /// Path (Windows, Linux), tree URI (Android) or base64 bookmark (macOS).
  final String ref;

  /// Name to show in the settings.
  final String label;
}

/// The files of one backup folder. All backup files are named
/// `solaris-record-<device>.json`, one per device, so no two devices ever
/// write the same file and a sync service has nothing to conflict on.
abstract class BackupFolder {
  Future<void> write(String name, Uint8List bytes);

  Future<List<BackupFolderFile>> list();

  Future<Uint8List> read(BackupFolderFile file);

  /// Opens the saved [ref] for this platform. [onRefChanged] receives a
  /// renewed macOS bookmark, which the caller has to save.
  factory BackupFolder.open(
    String ref, {
    void Function(String ref)? onRefChanged,
  }) => platform.openBackupFolder(ref, onRefChanged);

  /// Lets the user pick a folder; null when cancelled. On Android the grant is
  /// persistent and writable, so it survives restarts.
  static Future<BackupFolderLocation?> pick() => platform.pickBackupFolder();
}
