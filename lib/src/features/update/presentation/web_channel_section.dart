import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/providers.dart';
import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/app_dialog_route.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/settings_group.dart';
import '../../backup/presentation/backup_actions.dart';
import '../domain/update_channel.dart';
import '../domain/web_channel.dart';
import '../web_channel_providers.dart';

String _channelName(Translations t, UpdateChannel channel) => switch (channel) {
  UpdateChannel.stable => t.update.channelStable,
  UpdateChannel.nightly => t.update.channelNightly,
};

/// About's section of the web version: which channel is running and a way to
/// the other one's site. Empty outside a deployed web build.
class WebChannelSection extends ConsumerWidget {
  const WebChannelSection({super.key});

  static const switchKey = ValueKey('web-channel-switch');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(webChannelProvider);
    if (current == null) return const SizedBox.shrink();
    final t = context.t;
    final other = current == UpdateChannel.stable
        ? UpdateChannel.nightly
        : UpdateChannel.stable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionHeader(title: t.webChannel.section),
        SettingsGroup(
          children: [
            SettingsItem(
              key: switchKey,
              icon: Icons.swap_horiz,
              title: t.webChannel.switchTo(channel: _channelName(t, other)),
              subtitle: t.webChannel.current(channel: _channelName(t, current)),
              showDivider: false,
              onTap: () => showAppDialog<void>(
                context: context,
                builder: (_) => _SwitchDialog(target: other),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Warns that records stay behind, offers a backup, then opens [target]'s site
/// in this tab. Stays open after the export, so the download isn't cut off by
/// leaving the page.
class _SwitchDialog extends ConsumerWidget {
  const _SwitchDialog({required this.target});

  final UpdateChannel target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;

    Future<void> open() async {
      final messenger = ScaffoldMessenger.of(context);
      final failed = t.info.openFailed;
      Navigator.pop(context);
      final opened = await ref
          .read(urlOpenerProvider)
          .openHere(Uri.parse(webChannelUrl(target)));
      if (!opened) messenger.showMessage(failed);
    }

    return AppAlertDialog(
      scrollable: true,
      title: Text(t.webChannel.dialogTitle(channel: _channelName(t, target))),
      content: Text(
        [
          t.webChannel.dialogBody,
          if (target == UpdateChannel.nightly) t.webChannel.nightlyWarning,
        ].join('\n\n'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.update.cancel),
        ),
        TextButton(
          onPressed: () => exportBackup(context, ref),
          child: Text(t.webChannel.exportBackup),
        ),
        TextButton(onPressed: open, child: Text(t.webChannel.open)),
      ],
    );
  }
}
