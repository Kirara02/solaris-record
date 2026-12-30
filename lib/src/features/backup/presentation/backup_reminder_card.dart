import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/web/persist_storage.dart';
import '../../../shared/widgets/settings_group.dart';
import '../backup_reminder_providers.dart';
import 'backup_actions.dart';

/// The web build's nudge to export a backup, shown above the overview. It also
/// asks the browser to keep the data, now that there is some to keep.
class BackupReminderCard extends ConsumerStatefulWidget {
  const BackupReminderCard({super.key});

  @override
  ConsumerState<BackupReminderCard> createState() => _BackupReminderCardState();
}

class _BackupReminderCardState extends ConsumerState<BackupReminderCard> {
  @override
  void initState() {
    super.initState();
    unawaited(requestPersistentStorage());
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(backupReminderProvider)) return const SizedBox.shrink();
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SettingsGroup(
        children: [
          SettingsItem(
            icon: Icons.upload_file_outlined,
            title: t.data.webReminderTitle,
            subtitle: t.data.webReminderBody,
            showDivider: false,
            trailing: IconButton(
              tooltip: t.data.webReminderLater,
              icon: const AdaptiveIcon(Icons.close),
              onPressed: () =>
                  ref.read(backupReminderProvider.notifier).snooze(),
            ),
            onTap: () => exportBackup(context, ref),
          ),
        ],
      ),
    );
  }
}
