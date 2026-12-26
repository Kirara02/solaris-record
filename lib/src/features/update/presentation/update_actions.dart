import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../domain/update_channel.dart';
import '../domain/update_info.dart';
import '../domain/update_platform.dart';
import '../update_providers.dart';

final _log = Logger('update');

sealed class UpdateCheckResult {
  const UpdateCheckResult();
}

/// A newer release than the installed one.
class UpdateAvailable extends UpdateCheckResult {
  const UpdateAvailable(this.info, this.currentVersion);

  final UpdateInfo info;
  final String currentVersion;
}

class UpdateUpToDate extends UpdateCheckResult {
  const UpdateUpToDate();
}

/// The other channel was chosen, but its newest build is older than the
/// installed one, so it has to wait for the next release there.
class UpdateChannelWaiting extends UpdateCheckResult {
  const UpdateChannelWaiting(this.channel);

  final UpdateChannel channel;
}

class UpdateCheckFailed extends UpdateCheckResult {
  const UpdateCheckFailed();
}

/// Looks for a release of the chosen channel to put over the installed one. An automatic check
/// ([manual] false) stays quiet about a version the user chose to skip.
Future<UpdateCheckResult> checkForUpdate(
  WidgetRef ref, {
  required bool manual,
}) async {
  try {
    final current = (await PackageInfo.fromPlatform()).version;
    final channel = ref.read(updateChannelChoiceProvider);
    final service = ref.read(updateServiceProvider);
    final latest = channel == UpdateChannel.nightly
        ? await service.fetchNightly(updatePlatform())
        : await service.fetchLatest(updatePlatform());
    final installed = builtChannel == UpdateChannel.nightly
        ? nightlyVersion(current, builtNumber)
        : current;
    if (latest == null ||
        !isOffered(
          latest,
          selected: channel,
          installed: builtChannel,
          installedVersion: current,
          installedBuild: builtNumber,
        )) {
      _log.info(
        'No update channel=${channel.name} installed=$installed '
        'latest=${latest?.version ?? 'none'}',
      );
      return channel == builtChannel
          ? const UpdateUpToDate()
          : UpdateChannelWaiting(channel);
    }
    if (!manual && ref.read(skippedUpdateVersionProvider) == latest.version) {
      _log.info('Update ${latest.version} skipped by the user');
      return const UpdateUpToDate();
    }
    _log.info(
      'Update available installed=$installed latest=${latest.version} '
      'file=${latest.asset?.name ?? 'none'}',
    );
    return UpdateAvailable(latest, installed);
  } on Object catch (e, st) {
    _log.warning('Update check failed', e, st);
    return const UpdateCheckFailed();
  }
}
