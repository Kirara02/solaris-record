import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/providers.dart';
import '../../../shared/files/save_file.dart';
import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../backup_reminder_providers.dart';
import '../domain/backup_bundle.dart';
import '../domain/backup_parser.dart';

final _log = Logger('backup');

String _stamp(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year}${two(d.month)}${two(d.day)}';
}

/// Every account and record as one bundle, stamped with [now].
Future<BackupBundle> _buildBundle(WidgetRef ref, DateTime now) async {
  final version = (await PackageInfo.fromPlatform()).version;
  return ref
      .read(conveneRepositoryProvider)
      .exportBundle(now: now, appVersion: version);
}

/// Writes every account and record to a JSON file chosen by the user.
Future<void> exportBackup(BuildContext context, WidgetRef ref) async {
  final t = context.t;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final now = DateTime.now();
    final bundle = await _buildBundle(ref, now);
    if (bundle.accounts.isEmpty) {
      messenger.showMessage(t.data.exportEmpty);
      return;
    }
    final saved = await saveFile(
      fileName: 'solaris-record-backup-${_stamp(now)}.json',
      bytes: utf8.encode(bundle.encode()),
      mimeType: 'application/json',
    );
    if (saved == null) return;
    if (kIsWeb) await ref.read(backupReminderProvider.notifier).exported();
    _log.info(
      'Exported accounts=${bundle.accounts.length} '
      'records=${bundle.recordCount}',
    );
    messenger.showMessage(t.data.exportDone(records: bundle.recordCount));
  } on Object catch (e, st) {
    _log.warning('Export failed', e, st);
    messenger.showMessage(t.data.exportFailed);
  }
}

/// Whether the system share sheet is worth offering for the backup file.
/// Android and iOS list Drive and chat apps there. macOS only offers AirDrop,
/// Mail and Messages (Drive has no sharing extension), so it uses the export
/// and the synced folder instead.
bool get canShareBackup =>
    !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isWindows);

/// Hands the backup file to the system share sheet (Drive, Telegram, mail...).
/// [origin] anchors the popover on iPad and macOS.
Future<void> shareBackup(
  BuildContext context,
  WidgetRef ref, {
  Rect? origin,
}) async {
  final t = context.t;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final now = DateTime.now();
    final bundle = await _buildBundle(ref, now);
    if (bundle.accounts.isEmpty) {
      messenger.showMessage(t.data.exportEmpty);
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/solaris-record-backup-${_stamp(now)}.json');
    await file.writeAsBytes(utf8.encode(bundle.encode()), flush: true);
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        sharePositionOrigin: origin,
      ),
    );
    _log.info(
      'Shared backup accounts=${bundle.accounts.length} '
      'records=${bundle.recordCount} status=${result.status.name}',
    );
  } on Object catch (e, st) {
    _log.warning('Share failed', e, st);
    messenger.showMessage(t.data.shareFailed);
  }
}

/// Outcome of [pickAndImportBackup], ready to show to the user.
typedef BackupImportOutcome = ({String message, bool ok});

/// Lets the user pick a JSON file and merges it into local data: a backup of
/// this app, or a WuWa Tracker export. Returns null when the picker is
/// cancelled.
Future<BackupImportOutcome?> pickAndImportBackup(
  WidgetRef ref,
  Translations t,
) async {
  BackupImportOutcome fail(String message) => (message: message, ok: false);

  final PlatformFile? file;
  try {
    file = await FilePicker.pickFile();
  } on Object catch (e, st) {
    _log.warning('File picker failed', e, st);
    return fail(t.data.importFailed);
  }
  if (file == null) return null;

  try {
    final bundle = parseBackup(utf8.decode(await file.readAsBytes()));
    final result = await ref
        .read(conveneRepositoryProvider)
        .importBundle(bundle);
    ref.invalidate(storageUsageProvider);
    _log.info(
      'Imported file accounts=${result.accounts} '
      'records=${bundle.recordCount} new=${result.newRecords}',
    );
    return (
      message: result.newRecords == 0
          ? t.data.importNothingNew
          : t.data.importDone(
              records: result.newRecords,
              accounts: result.accounts,
            ),
      ok: true,
    );
  } on UnsupportedBackupVersionException catch (e) {
    _log.warning('Import rejected: backup from a newer app (${e.version})');
    return fail(t.data.importTooNew);
  } on ForeignBackupException {
    _log.warning('Import rejected: not a backup or tracker file');
    return fail(t.data.importForeign);
  } on FormatException catch (e) {
    _log.warning('Import rejected: bad format (${e.message})');
    return fail(t.data.importInvalid);
  } on Object catch (e, st) {
    _log.warning('Import failed', e, st);
    return fail(t.data.importFailed);
  }
}

/// [pickAndImportBackup] reporting through a snackbar.
Future<void> importBackup(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final outcome = await pickAndImportBackup(ref, context.t);
  if (outcome == null) return;
  messenger.showMessage(outcome.message);
}
