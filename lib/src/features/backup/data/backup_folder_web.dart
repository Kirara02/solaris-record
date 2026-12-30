import 'backup_folder.dart';

/// The web build has no backup folder: the plugins behind it need native code.

bool get backupFolderSupported => false;

BackupFolder openBackupFolder(
  String ref,
  void Function(String ref)? onRefChanged,
) => throw UnsupportedError('No backup folder on the web');

Future<BackupFolderLocation?> pickBackupFolder() async => null;
