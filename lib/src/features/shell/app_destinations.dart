import 'package:material_ui/material_ui.dart';

import '../../shared/i18n/gen/strings.g.dart';
import '../../shared/theme/mornye_icons.dart';
import '../../shared/widgets/crossed_swords_icon.dart';
import 'animated_nav_icons.dart';
import 'nav_destination.dart';

/// The app's top-level destinations, shared by the shell and by the theme
/// preview in Appearance so the two can't drift apart.
class AppDestinations {
  AppDestinations(Translations t)
    : overview = NavDestination(
        icon: const AdaptiveIcon(Icons.dashboard_outlined),
        selectedIcon: const BouncingIcon(child: AdaptiveIcon(Icons.dashboard)),
        label: t.nav.overview,
      ),
      convene = NavDestination(
        icon: const AdaptiveIcon(Icons.insights_outlined),
        selectedIcon: const BouncingIcon(child: AdaptiveIcon(Icons.insights)),
        label: t.nav.stats,
      ),
      challenges = NavDestination(
        icon: const CrossedSwordsIcon(),
        selectedIcon: const BouncingIcon(
          child: CrossedSwordsIcon(filled: true),
        ),
        label: t.nav.challenges,
      ),
      explore = NavDestination(
        icon: const AdaptiveIcon(Icons.explore_outlined),
        selectedIcon: const BouncingIcon(child: AdaptiveIcon(Icons.explore)),
        label: t.nav.explore,
      ),
      settings = NavDestination(
        icon: const AdaptiveIcon(Icons.settings_outlined),
        selectedIcon: const SpinIcon(child: AdaptiveIcon(Icons.settings)),
        label: t.nav.settings,
      );

  final NavDestination overview;
  final NavDestination convene;
  final NavDestination challenges;
  final NavDestination explore;
  final NavDestination settings;

  /// Every destination, in the phone bar's order.
  List<NavDestination> get all => [
    overview,
    convene,
    challenges,
    explore,
    settings,
  ];
}
