import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/assets/assets.gen.dart';
import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/window_size.dart';
import '../../../shared/routing/app_routes.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/widgets/app_sliver_header.dart';
import '../../../shared/widgets/settings_group.dart';

/// The Challenges tab: the game's seasonal end-game modes.
class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  /// Key of the row that opens [route], for tests.
  static ValueKey<String> tileKey(String route) => ValueKey('challenge-$route');

  @override
  Widget build(BuildContext context) {
    final t = context.t;

    Widget item(
      AssetGenImage art,
      String title,
      String subtitle,
      String route, {
      bool last = false,
    }) => SettingsItem(
      key: tileKey(route),
      leading: _ArtIcon(art),
      title: title,
      subtitle: subtitle,
      showDivider: !last,
      trailing: const AdaptiveIcon(Icons.chevron_right),
      onTap: () => context.go(route),
    );

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          AppSliverHeader(title: t.nav.challenges),
          SliverAdaptivePadding(
            sliver: SliverToBoxAdapter(
              child: SettingsGroup(
                children: [
                  item(
                    Assets.images.exploreTower,
                    t.explore.tower,
                    t.explore.towerDesc,
                    AppRoutes.tower,
                  ),
                  item(
                    Assets.images.exploreWhiwa,
                    t.explore.whiwa,
                    t.explore.whiwaDesc,
                    AppRoutes.whiwa,
                  ),
                  item(
                    Assets.images.exploreMatrix,
                    t.explore.matrix,
                    t.explore.matrixDesc,
                    AppRoutes.matrix,
                    last: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Game artwork for a row's leading slot. The art is drawn light, so a dark
/// disc keeps it readable in both themes.
class _ArtIcon extends StatelessWidget {
  const _ArtIcon(this.art);

  final AssetGenImage art;

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    padding: const EdgeInsets.all(3),
    decoration: const BoxDecoration(
      color: Colors.black87,
      shape: BoxShape.circle,
    ),
    child: art.image(fit: BoxFit.contain, filterQuality: FilterQuality.medium),
  );
}
