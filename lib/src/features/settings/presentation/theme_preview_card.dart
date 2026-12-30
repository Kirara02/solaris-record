import 'package:material_ui/material_ui.dart';

import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/theme/mornye_theme.dart';
import '../../../shared/widgets/mornye_glass.dart';
import '../../shell/mornye_tab_bar.dart';
import '../../shell/nav_destination.dart';

/// A small picture of the app in the current style, colours and brightness, so
/// a change in Appearance shows at once. Mornye shows a page with its large
/// title over the glass tab bar; Material shows a card on tinted shapes.
class ThemePreviewCard extends StatelessWidget {
  const ThemePreviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final t = context.t;

    // A picture, not controls: it takes no taps and says nothing to a screen
    // reader.
    if (context.isMornye) {
      return ExcludeSemantics(
        child: IgnorePointer(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.nav.overview,
                  // The large title of a real page.
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontSize: context.tokens.headerExpandedTitleSize,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.dashboard_outlined, color: scheme.primary),
                    const SizedBox(width: 16),
                    Text(
                      t.appName,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                MornyeTabBar(
                  destinations: [
                    NavDestination(
                      icon: const AdaptiveIcon(Icons.dashboard_outlined),
                      selectedIcon: const Icon(Icons.dashboard),
                      label: t.nav.overview,
                    ),
                    NavDestination(
                      icon: const AdaptiveIcon(Icons.insights_outlined),
                      selectedIcon: const Icon(Icons.insights),
                      label: t.nav.stats,
                    ),
                    NavDestination(
                      icon: const AdaptiveIcon(Icons.explore_outlined),
                      selectedIcon: const Icon(Icons.explore),
                      label: t.nav.explore,
                    ),
                  ],
                  selectedIndex: 1,
                  onSelected: (_) {},
                  level: MornyeGlassLevel.flat,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth;
            final previewHeight = (cardWidth * 0.38).clamp(132.0, 148.0);
            final innerWidth = (cardWidth - 40).clamp(220.0, 300.0);
            // Tall enough for the text column: two bars, a gap and the row of
            // icons (68 px) between the card's padding.
            final innerHeight = (previewHeight * 0.72).clamp(94.0, 104.0);
            const innerPadding = 11.0;
            final badgeSize = innerHeight - innerPadding * 2;

            Widget bar(double width, double height, Color color) => Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            );

            return Container(
              height: previewHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned(
                    top: -previewHeight * 0.25,
                    right: -previewHeight * 0.25,
                    child: Container(
                      width: previewHeight,
                      height: previewHeight,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.primaryContainer.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -previewHeight * 0.15,
                    left: -previewHeight * 0.15,
                    child: Container(
                      width: previewHeight * 0.75,
                      height: previewHeight * 0.75,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.tertiaryContainer.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      width: innerWidth,
                      height: innerHeight,
                      padding: EdgeInsets.all(innerPadding),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 12,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: badgeSize,
                            height: badgeSize,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.star,
                              color: scheme.onPrimary,
                              size: badgeSize * 0.44,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                bar(double.infinity, 14, scheme.onSurface),
                                const SizedBox(height: 8),
                                bar(80, 10, scheme.primary),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.dashboard_outlined,
                                      size: 20,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 12),
                                    Icon(
                                      Icons.insights,
                                      size: 26,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 12),
                                    Icon(
                                      Icons.explore_outlined,
                                      size: 20,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: 8,
                    end: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        dark ? t.appearance.themeDark : t.appearance.themeLight,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
