import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';

/// Where a synced backup folder can be chosen: a plain path on Windows and
/// Linux, a Storage Access Framework tree on Android. macOS and iOS need a
/// security-scoped bookmark to keep access between launches, so they are left
/// out for now (share the backup file instead). Debug builds on macOS allow it
/// anyway, to try the flow: the picked folder works until the app quits.
bool get backupFolderSupported =>
    !kIsWeb &&
    (Platform.isAndroid ||
        Platform.isWindows ||
        Platform.isLinux ||
        (kDebugMode && Platform.isMacOS));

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

  /// Path (desktop) or tree URI (Android).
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

  /// Opens the saved [ref] for this platform.
  factory BackupFolder.open(String ref) =>
      Platform.isAndroid ? _SafBackupFolder(ref) : _IoBackupFolder(ref);

  /// Lets the user pick a folder; null when cancelled. On Android the grant is
  /// persistent and writable, so it survives restarts.
  static Future<BackupFolderLocation?> pick() async {
    if (Platform.isAndroid) {
      final dir = await SafUtil().pickDirectory(
        writePermission: true,
        persistablePermission: true,
      );
      if (dir == null) return null;
      return BackupFolderLocation(ref: dir.uri, label: dir.name);
    }
    final uri = await FilePicker.pickDirectory();
    if (uri == null) return null;
    final path = uri.toFilePath();
    final parts = path.split(RegExp(r'[\\/]')).where((p) => p.isNotEmpty);
    return BackupFolderLocation(
      ref: path,
      label: parts.isEmpty ? path : parts.last,
    );
  }
}

const _mime = 'application/json';

class _IoBackupFolder implements BackupFolder {
  _IoBackupFolder(this._path);

  final String _path;

  @override
  Future<void> write(String name, Uint8List bytes) async {
    final target = File('$_path${Platform.pathSeparator}$name');
    // Write beside the file and rename, so a sync client never uploads a
    // half-written backup.
    final temp = File('${target.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    await temp.rename(target.path);
  }

  @override
  Future<List<BackupFolderFile>> list() async {
    final dir = Directory(_path);
    if (!await dir.exists()) throw FileSystemException('Missing', _path);
    return [
      await for (final e in dir.list())
        if (e is File)
          BackupFolderFile(name: e.uri.pathSegments.last, ref: e.path),
    ];
  }

  @override
  Future<Uint8List> read(BackupFolderFile file) => File(file.ref).readAsBytes();
}

class _SafBackupFolder implements BackupFolder {
  _SafBackupFolder(this._tree);

  final String _tree;

  @override
  Future<void> write(String name, Uint8List bytes) async {
    // Providers like Drive do not all support rename, so the file is
    // overwritten in place.
    await SafStream().writeFileBytes(
      _tree,
      name,
      _mime,
      bytes,
      overwrite: true,
    );
  }

  @override
  Future<List<BackupFolderFile>> list() async => [
    for (final f in await SafUtil().list(_tree))
      if (!f.isDir) BackupFolderFile(name: f.name, ref: f.uri),
  ];

  @override
  Future<Uint8List> read(BackupFolderFile file) =>
      SafStream().readFileBytes(file.ref);
}
