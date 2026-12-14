abstract final class AppRoutes {
  static const convene = '/convene';
  static const explore = '/explore';
  static const guide = '/explore/guide';
  static const story = '/explore/story';
  static const team = '/explore/team';
  static const redeem = '/explore/redeem';
  static const tower = '/explore/tower';
  static const whiwa = '/explore/whiwa';
  static const matrix = '/explore/matrix';
  static const bestiary = '/explore/bestiary';
  static const settings = '/settings';
  static const appearance = '/settings/appearance';
  static const accounts = '/settings/accounts';
  static const data = '/settings/data';
  static const logs = '/settings/data/logs';
  static const about = '/settings/about';

  /// Detail screen of one guide entry; [kind] is a `GuideKind` name.
  /// Detail of a resonator or weapon opened from a pull, over the tab bar;
  /// [kind] is a `GuideKind` name.
  static String itemDetail(String kind, int id) => '/item/$kind/$id';

  /// One story of the archive, read as a conversation.
  static String storyRead(int id) => '/explore/story/$id';

  static String guideDetail(String kind, int id) => '/explore/guide/$kind/$id';

  /// An enemy opened from the Tower of Adversity or Whimpering Wastes; it stays
  /// under that tool so the sidebar keeps it highlighted.
  static String towerMonster(int id) => '/explore/tower/monster/$id';
  static String whiwaMonster(int id) => '/explore/whiwa/monster/$id';
  static String bestiaryMonster(int id) => '/explore/bestiary/monster/$id';
}

/// Paths of the bottom-bar tabs; every other route is a detail screen.
const tabRoots = {AppRoutes.convene, AppRoutes.explore, AppRoutes.settings};

/// Whether [location] is a tab's root screen (a trailing slash is ignored).
bool isTabRoot(String location) {
  final path = location.length > 1 && location.endsWith('/')
      ? location.substring(0, location.length - 1)
      : location;
  return tabRoots.contains(path);
}
