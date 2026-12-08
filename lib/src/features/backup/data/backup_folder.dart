import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';

/// Where a synced backup folder can be chosen: a plain path on Windows and
/// Linux, a Storage Access Framework tree on Android, a security-scoped
/// bookmark on macOS (the sandbox forgets a picked folder when the app quits).
/// iOS is left out: no bookmark flow is in place for it yet.
bool get backupFolderSupported =>
    !kIsWeb &&
    (Platform.isAndroid ||
        Platform.isWindows ||
        Platform.isLinux ||
        Platform.isMacOS);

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
  }) {
    if (Platform.isAndroid) return _SafBackupFolder(ref);
    if (Platform.isMacOS) return _MacBackupFolder(ref, onRefChanged);
    return _IoBackupFolder(ref);
  }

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
      // The folder is open now; the bookmark keeps it open next time.
      ref: Platform.isMacOS ? await _bookmarks.create(path) : path,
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

/// Native side of the macOS bookmarks (`MainFlutterWindow.swift`).
class _Bookmarks {
  static const _channel = MethodChannel('solaris_record/bookmark');

  Future<String> create(String path) async =>
      (await _channel.invokeMethod<String>('create', {'path': path}))!;

  /// Opens access to the bookmarked folder: its path, and a renewed bookmark
  /// when the saved one had gone stale.
  Future<({String path, String? bookmark})> start(String bookmark) async {
    final reply = (await _channel.invokeMapMethod<String, Object?>('start', {
      'bookmark': bookmark,
    }))!;
    return (
      path: reply['path']! as String,
      bookmark: reply['bookmark'] as String?,
    );
  }

  Future<void> stop(String path) =>
      _channel.invokeMethod<void>('stop', {'path': path});
}

final _bookmarks = _Bookmarks();

/// A plain folder reopened from its bookmark for the length of each call.
class _MacBackupFolder implements BackupFolder {
  _MacBackupFolder(this._bookmark, this._onRefChanged);

  String _bookmark;
  final void Function(String ref)? _onRefChanged;

  Future<T> _within<T>(
    Future<T> Function(_IoBackupFolder folder) action,
  ) async {
    final access = await _bookmarks.start(_bookmark);
    final renewed = access.bookmark;
    if (renewed != null) {
      _bookmark = renewed;
      _onRefChanged?.call(renewed);
    }
    try {
      return await action(_IoBackupFolder(access.path));
    } finally {
      await _bookmarks.stop(access.path);
    }
  }

  @override
  Future<void> write(String name, Uint8List bytes) =>
      _within((f) => f.write(name, bytes));

  @override
  Future<List<BackupFolderFile>> list() => _within((f) => f.list());

  @override
  Future<Uint8List> read(BackupFolderFile file) => _within((f) => f.read(file));
}
