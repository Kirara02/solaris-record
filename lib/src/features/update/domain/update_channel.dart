import 'update_info.dart';

/// Which releases the app follows. Both install over each other: they share
/// the app id, the signing key and one build number (the commit count).
enum UpdateChannel {
  stable,
  nightly;

  static UpdateChannel parse(String? name) =>
      name == nightly.name ? nightly : stable;
}

/// The channel this build was made for, set by the release workflow.
final builtChannel = UpdateChannel.parse(
  const String.fromEnvironment('CHANNEL'),
);

/// This build's number from the release workflow, 0 for a local build. Not the
/// Android version code, which adds an offset per CPU architecture.
const builtNumber = int.fromEnvironment('BUILD_NUMBER');

/// How a version reads for a nightly build, e.g. `1.11.0-nightly.245`.
String nightlyVersion(String version, int build) => '$version-nightly.$build';

int? _nightlyBuild(String version) {
  final match = RegExp(r'-nightly\.(\d+)$').firstMatch(version);
  return match == null ? null : int.parse(match[1]!);
}

/// Whether [release], from the [selected] channel, should be offered over the
/// installed app. A build numbered below the installed one can't go over it
/// (Android refuses, and an older app may not read a newer database).
bool isOffered(
  UpdateInfo release, {
  required UpdateChannel selected,
  required UpdateChannel installed,
  required String installedVersion,
  required int installedBuild,
}) {
  final build = release.build;
  if (selected != installed) {
    return build != null && build >= installedBuild;
  }
  if (selected == UpdateChannel.nightly) {
    return build != null && build > installedBuild;
  }
  return isNewerVersion(release.version, installedVersion);
}

/// Whether the downloaded update [pending] is what is running now.
bool isUpdateInstalled(
  String pending, {
  required UpdateChannel installed,
  required String installedVersion,
  required int installedBuild,
}) {
  final nightly = _nightlyBuild(pending);
  if (nightly != null) {
    return installed == UpdateChannel.nightly && installedBuild >= nightly;
  }
  return installed == UpdateChannel.stable &&
      !isNewerVersion(pending, installedVersion);
}
