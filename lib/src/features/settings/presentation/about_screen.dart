import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../data/providers.dart';
import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/window_size.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../../../shared/widgets/app_sliver_header.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/settings_group.dart';
import '../../announcements/announcements_providers.dart';
import '../../update/domain/update_channel.dart';
import '../../update/domain/update_platform.dart';
import '../../update/presentation/update_actions.dart';
import '../../update/presentation/update_dialog.dart';
import '../../update/presentation/web_channel_section.dart';
import '../../update/update_providers.dart';

const _repoUrl = 'https://github.com/Kirara02/solaris-record';

class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key});

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  bool _checking = false;

  static String _installed(String version) =>
      builtChannel == UpdateChannel.nightly
      ? nightlyVersion(version, builtNumber)
      : version;

  /// Asks GitHub for a newer release and says what it found. Unlike the
  /// automatic check it also offers a version the user skipped.
  Future<void> _checkNow() async {
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _checking = true);
    final result = await checkForUpdate(ref, manual: true);
    if (!mounted) return;
    setState(() => _checking = false);
    switch (result) {
      case UpdateAvailable():
        await showUpdateDialog(context, result);
      case UpdateUpToDate():
        messenger.showMessage(t.update.upToDate);
      case UpdateChannelWaiting(:final channel):
        messenger.showMessage(
          channel == UpdateChannel.stable
              ? t.update.waitStable
              : t.update.waitNightly,
        );
      case UpdateCheckFailed():
        messenger.showMessage(t.update.checkFailed);
    }
  }

  /// Follows [channel] from now on and looks for its build right away. Going
  /// to nightly asks first.
  Future<void> _setChannel(UpdateChannel channel) async {
    if (_checking || channel == ref.read(updateChannelChoiceProvider)) return;
    final t = context.t;
    if (channel == UpdateChannel.nightly) {
      final ok = await showConfirmDialog(
        context,
        title: t.update.nightlyTitle,
        body: t.update.nightlyBody,
        confirmLabel: t.update.nightlyConfirm,
        cancelLabel: t.update.cancel,
      );
      if (!ok || !mounted) return;
    }
    await ref.read(updateChannelChoiceProvider.notifier).set(channel);
    if (mounted) await _checkNow();
  }

  /// Opens [url] in the browser; says so when that isn't possible.
  Future<void> _open(String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.t.info.openFailed;
    final opened = await ref.read(urlOpenerProvider).open(Uri.parse(url));
    if (!opened) messenger.showMessage(failed);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          AppSliverHeader(title: t.about.title, showBack: true),
          SliverAdaptivePadding(
            sliver: SliverList.list(
              children: [
                const SizedBox(height: 8),
                SettingsGroup(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const AppLogo(size: 88),
                          const SizedBox(height: 16),
                          Text(
                            t.appName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          FutureBuilder<PackageInfo>(
                            future: PackageInfo.fromPlatform(),
                            builder: (context, snapshot) => Text(
                              snapshot.hasData
                                  ? t.about.version(
                                      version: _installed(
                                        snapshot.data!.version,
                                      ),
                                    )
                                  : '',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            t.about.description,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (updatesSupported) ...[
                  SettingsSectionHeader(title: t.update.sectionUpdates),
                  SettingsGroup(
                    children: [
                      SettingsSwitchItem(
                        icon: Icons.autorenew,
                        title: t.update.autoTitle,
                        subtitle: t.update.autoSubtitle,
                        value: ref.watch(autoUpdateCheckProvider),
                        onChanged: ref
                            .read(autoUpdateCheckProvider.notifier)
                            .set,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              t.update.channelTitle,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            AppSegmentedControl<UpdateChannel>(
                              segments: [
                                AppSegment(
                                  value: UpdateChannel.stable,
                                  label: t.update.channelStable,
                                ),
                                AppSegment(
                                  value: UpdateChannel.nightly,
                                  label: t.update.channelNightly,
                                ),
                              ],
                              selected: ref.watch(updateChannelChoiceProvider),
                              onChanged: _setChannel,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              t.update.channelHint,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FutureBuilder<PackageInfo>(
                        future: PackageInfo.fromPlatform(),
                        builder: (context, snapshot) => SettingsItem(
                          icon: Icons.system_update_outlined,
                          title: t.update.checkTitle,
                          subtitle: _checking
                              ? t.update.checking
                              : snapshot.hasData
                              ? t.update.checkSubtitle(
                                  version: _installed(snapshot.data!.version),
                                )
                              : null,
                          showDivider: false,
                          trailing: _checking
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: M3EProgressIndicator.circular(
                                    strokeWidth: 2,
                                  ),
                                )
                              : null,
                          onTap: _checking ? null : _checkNow,
                        ),
                      ),
                    ],
                  ),
                ],
                const WebChannelSection(),
                SettingsSectionHeader(title: t.about.sectionLinks),
                SettingsGroup(
                  children: [
                    SettingsSwitchItem(
                      icon: Icons.campaign_outlined,
                      title: t.announcements.title,
                      subtitle: t.announcements.subtitle,
                      value: ref.watch(announcementsEnabledProvider),
                      onChanged: ref
                          .read(announcementsEnabledProvider.notifier)
                          .set,
                    ),
                    SettingsItem(
                      icon: Icons.bug_report_outlined,
                      title: t.about.reportTitle,
                      subtitle: t.about.reportBody,
                      trailing: const AdaptiveIcon(Icons.open_in_new, size: 20),
                      onTap: () => _open('$_repoUrl/issues/new'),
                    ),
                    SettingsItem(
                      icon: Icons.code,
                      title: t.about.repoTitle,
                      subtitle: t.about.repoBody,
                      trailing: const AdaptiveIcon(Icons.open_in_new, size: 20),
                      showDivider: false,
                      onTap: () => _open(_repoUrl),
                    ),
                  ],
                ),
                SettingsSectionHeader(title: t.about.sectionInfo),
                SettingsGroup(
                  children: [
                    SettingsItem(
                      icon: Icons.cloud_download_outlined,
                      title: t.about.sourceTitle,
                      subtitle: t.about.sourceBody,
                    ),
                    SettingsItem(
                      icon: Icons.gavel,
                      title: t.about.disclaimerTitle,
                      subtitle: t.about.disclaimerBody,
                    ),
                    SettingsItem(
                      icon: Icons.description_outlined,
                      title: t.about.licensesTitle,
                      subtitle: t.about.licensesBody,
                      showDivider: false,
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: t.appName,
                        applicationIcon: const Padding(
                          padding: EdgeInsets.all(8),
                          child: AppLogo(size: 56),
                        ),
                      ),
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
