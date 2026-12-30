import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/providers.dart';
import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/window_size.dart';
import '../../../shared/routing/app_routes.dart';
import '../../../shared/widgets/app_sliver_header.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/settings_group.dart';
import '../../accounts/accounts_providers.dart';
import '../../backup/backup_sync_providers.dart';
import '../../backup/data/backup_folder.dart';
import '../../backup/presentation/backup_actions.dart';
import '../../import/saved_import_urls.dart';
import '../data/storage_usage.dart';
import '../settings_providers.dart';
import 'log_actions.dart';
import 'record_repair_actions.dart';

/// The screen's bounds, where iPad and macOS anchor the share popover.
Rect? _originOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

class DataScreen extends ConsumerWidget {
  const DataScreen({super.key});

  Future<void> _chooseFolder(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await ref.read(backupSyncProvider.notifier).chooseFolder();
      if (!picked) return;
      // The first backup right away shows that the folder works.
      final outcome = await ref.read(backupSyncProvider.notifier).backupNow();
      messenger.showMessage(_syncMessage(t, outcome));
    } on Object {
      messenger.showMessage(t.data.syncFailed);
    }
  }

  Future<void> _backupNow(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await ref.read(backupSyncProvider.notifier).backupNow();
    messenger.showMessage(_syncMessage(t, outcome));
  }

  Future<void> _mergeFromFolder(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(backupSyncProvider.notifier)
        .mergeFromFolder();
    messenger.showMessage(switch (result.outcome) {
      BackupSyncOutcome.done => t.data.syncMergeDone(
        records: result.newRecords,
      ),
      BackupSyncOutcome.nothingNew => t.data.importNothingNew,
      _ => t.data.syncFailed,
    });
  }

  String _syncMessage(Translations t, BackupSyncOutcome outcome) =>
      switch (outcome) {
        BackupSyncOutcome.done => t.data.syncDone,
        BackupSyncOutcome.nothingToBackup => t.data.exportEmpty,
        _ => t.data.syncFailed,
      };

  String _syncStatus(Translations t, BackupSyncState sync) {
    final at = sync.lastAt;
    if (at == null) return t.data.syncNever;
    final when = DateFormat.yMd().add_Hm().format(at);
    return sync.lastOk
        ? t.data.syncLast(time: when)
        : t.data.syncLastFailed(time: when);
  }

  Future<void> _clearImages(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    // A browser keeps its image cache out of the app's reach.
    final bytes = kIsWeb
        ? null
        : ref.read(storageUsageProvider).value?.imageCacheBytes;
    final confirmed = await showConfirmDialog(
      context,
      title: t.data.clearImagesTitle,
      body: bytes == null
          ? t.data.clearImagesBody
          : t.data.clearImagesBodySize(size: formatBytes(bytes)),
      confirmLabel: t.data.clear,
      cancelLabel: t.data.cancel,
    );
    if (!confirmed) return;
    await DefaultCacheManager().emptyCache();
    await ref.read(itemImageServiceProvider).clearCachedUrls();
    ref.invalidate(storageUsageProvider);
    messenger.showMessage(t.data.imagesCleared);
  }

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: t.data.deleteAllTitle,
      body: t.data.deleteAllBody,
      confirmLabel: t.data.confirm,
      cancelLabel: t.data.cancel,
    );
    if (!confirmed) return;
    await ref.read(conveneRepositoryProvider).deleteAllData();
    await ref.read(savedImportUrlsProvider).clear();
    await ref.read(activeUidProvider.notifier).select(null);
    ref.invalidate(storageUsageProvider);
    messenger.showMessage(t.data.deleted);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    // Sizes on disk can't be measured in a browser: no storage section there.
    final usage = kIsWeb
        ? const AsyncValue<StorageUsage>.loading()
        : ref.watch(storageUsageProvider);
    String size(int Function(StorageUsage) pick) => usage.maybeWhen(
      data: (u) => formatBytes(pick(u)),
      orElse: () => t.data.calculating,
    );
    final valueStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          AppSliverHeader(title: t.data.title, showBack: true),
          SliverAdaptivePadding(
            sliver: SliverList.list(
              children: [
                if (!kIsWeb) ...[
                  SettingsSectionHeader(title: t.data.sectionUsage),
                  SettingsGroup(
                    children: [
                      SettingsItem(
                        icon: Icons.storage_outlined,
                        title: t.data.database,
                        subtitle: usage.whenOrNull(
                          data: (u) => t.data.databaseDetail(
                            records: u.records,
                            accounts: u.accounts,
                          ),
                        ),
                        trailing: Text(
                          size((u) => u.databaseBytes),
                          style: valueStyle,
                        ),
                      ),
                      SettingsItem(
                        icon: Icons.image_outlined,
                        title: t.data.imageCache,
                        trailing: Text(
                          size((u) => u.imageCacheBytes),
                          style: valueStyle,
                        ),
                      ),
                      SettingsItem(
                        icon: Icons.pie_chart_outline,
                        title: t.data.total,
                        showDivider: false,
                        trailing: Text(
                          size((u) => u.totalBytes),
                          style: valueStyle?.copyWith(color: scheme.primary),
                        ),
                      ),
                    ],
                  ),
                ],
                SettingsSectionHeader(title: t.data.sectionBackup),
                SettingsGroup(
                  children: [
                    SettingsItem(
                      icon: Icons.upload_file_outlined,
                      title: t.data.export,
                      subtitle: t.data.exportSubtitle,
                      onTap: () => exportBackup(context, ref),
                    ),
                    if (canShareBackup)
                      SettingsItem(
                        icon: Icons.ios_share,
                        title: t.data.share,
                        subtitle: t.data.shareSubtitle,
                        onTap: () => shareBackup(
                          context,
                          ref,
                          origin: _originOf(context),
                        ),
                      ),
                    SettingsItem(
                      icon: Icons.file_open_outlined,
                      title: t.data.import,
                      subtitle: t.data.importSubtitle,
                      showDivider: false,
                      onTap: () => importBackup(context, ref),
                    ),
                  ],
                ),
                if (backupFolderSupported) ...[
                  SettingsSectionHeader(title: t.data.sectionSync),
                  Builder(
                    builder: (context) {
                      final sync = ref.watch(backupSyncProvider);
                      return SettingsGroup(
                        children: [
                          SettingsItem(
                            icon: Icons.folder_open_outlined,
                            title: t.data.syncFolder,
                            subtitle: sync.hasFolder
                                ? sync.folderLabel
                                : t.data.syncFolderSubtitle,
                            showDivider: sync.hasFolder,
                            onTap: sync.busy
                                ? null
                                : () => _chooseFolder(context, ref),
                          ),
                          if (sync.hasFolder) ...[
                            SettingsSwitchItem(
                              icon: Icons.sync,
                              title: t.data.syncAuto,
                              subtitle: t.data.syncAutoSubtitle,
                              value: sync.auto,
                              onChanged: (v) => ref
                                  .read(backupSyncProvider.notifier)
                                  .setAuto(v),
                            ),
                            SettingsItem(
                              icon: Icons.backup_outlined,
                              title: t.data.syncNow,
                              subtitle: _syncStatus(t, sync),
                              onTap: sync.busy
                                  ? null
                                  : () => _backupNow(context, ref),
                            ),
                            SettingsItem(
                              icon: Icons.file_download_outlined,
                              title: t.data.syncMerge,
                              subtitle: t.data.syncMergeSubtitle,
                              onTap: sync.busy
                                  ? null
                                  : () => _mergeFromFolder(context, ref),
                            ),
                            SettingsItem(
                              icon: Icons.link_off,
                              title: t.data.syncRemove,
                              showDivider: false,
                              onTap: sync.busy
                                  ? null
                                  : () => ref
                                        .read(backupSyncProvider.notifier)
                                        .clearFolder(),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
                SettingsSectionHeader(title: t.data.sectionCache),
                SettingsGroup(
                  children: [
                    SettingsItem(
                      icon: Icons.image_outlined,
                      title: t.data.clearImages,
                      subtitle: t.data.clearImagesSubtitle,
                      showDivider: false,
                      onTap: () => _clearImages(context, ref),
                    ),
                  ],
                ),
                SettingsSectionHeader(title: t.data.sectionLogs),
                SettingsGroup(
                  children: [
                    SettingsItem(
                      icon: Icons.article_outlined,
                      title: t.data.viewLogs,
                      subtitle: t.data.viewLogsSubtitle,
                      onTap: () => context.go(AppRoutes.logs),
                    ),
                    SettingsSwitchItem(
                      icon: Icons.tune,
                      title: t.data.detailedLogging,
                      subtitle: t.data.detailedLoggingSubtitle,
                      value: ref.watch(detailedLoggingProvider),
                      onChanged: (v) =>
                          ref.read(detailedLoggingProvider.notifier).set(v),
                    ),
                    SettingsItem(
                      icon: Icons.bug_report_outlined,
                      title: t.data.exportLogs,
                      subtitle: ref
                          .watch(logSizeProvider)
                          .maybeWhen(
                            data: (bytes) =>
                                t.data.logsSize(size: formatBytes(bytes)),
                            orElse: () => t.data.logsHint,
                          ),
                      onTap: () => exportLogs(context, ref),
                    ),
                    SettingsItem(
                      icon: Icons.cleaning_services_outlined,
                      title: t.data.clearLogs,
                      subtitle: t.data.logsHint,
                      showDivider: false,
                      onTap: () => clearLogs(context, ref),
                    ),
                  ],
                ),
                SettingsSectionHeader(title: t.data.sectionRecords),
                SettingsGroup(
                  children: [
                    SettingsItem(
                      icon: Icons.auto_fix_high,
                      title: t.data.repairRecords,
                      subtitle: t.data.repairRecordsSubtitle,
                      onTap: () => repairRecords(context, ref),
                    ),
                    SettingsItem(
                      icon: Icons.delete_outline,
                      iconColor: scheme.error,
                      title: t.data.deleteAll,
                      titleStyle: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: scheme.error),
                      subtitle: t.data.deleteAllSubtitle,
                      showDivider: false,
                      onTap: () => _deleteAll(context, ref),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
