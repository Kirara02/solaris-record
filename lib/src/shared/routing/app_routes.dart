import '../../features/stats/domain/pool_type.dart';

abstract final class AppRoutes {
  static const overview = '/overview';

  /// Parent of the pull types' paths; on its own it redirects to one of them.
  static const convene = '/convene';
  static const challenges = '/challenges';
  static const explore = '/explore';
  static const guide = '/explore/guide';
  static const story = '/explore/story';
  static const team = '/explore/team';
  static const redeem = '/explore/redeem';
  static const tower = '/challenges/tower';
  static const whiwa = '/challenges/whiwa';
  static const matrix = '/challenges/matrix';
  static const bestiary = '/explore/bestiary';
  static const settings = '/settings';
  static const appearance = '/settings/appearance';
  static const accounts = '/settings/accounts';
  static const data = '/settings/data';
  static const logs = '/settings/data/logs';
  static const about = '/settings/about';

  static String pool(PoolType pool) => '$convene/${pool.slug}';

  /// The stats screen showing [selected], or the overview for null.
  static String stats(PoolType? selected) =>
      selected == null ? overview : pool(selected);

  /// Detail screen of one guide entry; [kind] is a `GuideKind` name.
  /// Detail of a resonator or weapon opened from a pull, over the tab bar;
  /// [kind] is a `GuideKind` name.
  static String itemDetail(String kind, int id) => '/item/$kind/$id';

  /// One story of the archive, read as a conversation.
  static String storyRead(int id) => '/explore/story/$id';

  static String guideDetail(String kind, int id) => '/explore/guide/$kind/$id';

  /// An enemy opened from the Tower of Adversity or Whimpering Wastes; it stays
  /// under that tool so the sidebar keeps it highlighted.
  static String towerMonster(int id) => '/challenges/tower/monster/$id';
  static String whiwaMonster(int id) => '/challenges/whiwa/monster/$id';
  static String bestiaryMonster(int id) => '/explore/bestiary/monster/$id';
}

/// Paths of the bottom-bar tabs; every other route is a detail screen.
const tabRoots = {
  AppRoutes.overview,
  AppRoutes.convene,
  AppRoutes.challenges,
  AppRoutes.explore,
  AppRoutes.settings,
};

/// Whether [location] is a tab's root screen (a trailing slash is ignored).
bool isTabRoot(String location) {
  final path = location.length > 1 && location.endsWith('/')
      ? location.substring(0, location.length - 1)
      : location;
  return tabRoots.contains(path) || path.startsWith('${AppRoutes.convene}/');
}

/// Where a stats path that names no screen leads, or null: the root to the
/// overview, a bare or unknown pull type to [lastPool].
String? statsRedirect(Uri uri, PoolType lastPool) {
  final path = uri.path;
  if (path.isEmpty || path == '/') return AppRoutes.overview;
  const parent = '${AppRoutes.convene}/';
  if (path == AppRoutes.convene ||
      (path.startsWith(parent) &&
          PoolType.fromSlug(path.substring(parent.length)) == null)) {
    return AppRoutes.pool(lastPool);
  }
  return null;
}

/// Where a link to a screen that has moved now leads, or null: the challenge
/// tools used to live under Explore.
String? movedRoute(Uri uri) {
  for (final tool in const [
    AppRoutes.tower,
    AppRoutes.whiwa,
    AppRoutes.matrix,
  ]) {
    final old = tool.replaceFirst(AppRoutes.challenges, AppRoutes.explore);
    if (uri.path == old || uri.path.startsWith('$old/')) {
      final path = uri.path.replaceFirst(old, tool);
      return uri.replace(path: path).toString();
    }
  }
  return null;
}
