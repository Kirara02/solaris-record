import 'package:material_ui/material_ui.dart';

import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/window_size.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/theme/mornye_theme.dart';
import '../../../shared/widgets/mornye_glass.dart';
import '../../shell/app_destinations.dart';
import '../../shell/mornye_tab_bar.dart';
import '../../shell/nav_destination.dart';

/// The tab the preview shows as selected.
const _selected = 1;

/// A small picture of the app in the current style, colours and brightness, so
/// a change in Appearance shows at once. It shows the same destinations as the
/// real navigation: in a bottom bar on phones, in a sidebar on wider windows.
class ThemePreviewCard extends StatelessWidget {
  const ThemePreviewCard({super.key});

  /// Marks one destination of the pictures drawn here (the Mornye phone bar
  /// is the real [MornyeTabBar]).
  static const itemKey = ValueKey('theme-preview-item');

  @override
  Widget build(BuildContext context) {
    final destinations = AppDestinations(context.t).all;
    // The same breakpoint as the shell.
    final wide = context.windowSize != WindowSize.compact;

    // A picture, not controls: it takes no taps, says nothing to a screen
    // reader, and its small text only grows a little.
    return ExcludeSemantics(
      child: ExcludeFocus(
        child: IgnorePointer(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: RepaintBoundary(
              child: context.isMornye
                  ? _MornyePreview(destinations: destinations, wide: wide)
                  : _MaterialPreview(destinations: destinations, wide: wide),
            ),
          ),
        ),
      ),
    );
  }
}

/// A page with its large title, over the glass tab bar or beside the sidebar.
class _MornyePreview extends StatelessWidget {
  const _MornyePreview({required this.destinations, required this.wide});

  final List<NavDestination> destinations;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final page = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.t.nav.overview,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // The large title of a real page.
          style: theme.textTheme.headlineLarge?.copyWith(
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
            Flexible(
              child: Text(
                context.t.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.symmetric(vertical: wide ? 12 : 20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(width: 12),
                MornyeGlass(
                  level: MornyeGlassLevel.flat,
                  borderRadius: BorderRadius.circular(16),
                  fill: scheme.surfaceContainerHigh,
                  child: _MiniSidebar(destinations: destinations),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, right: 12),
                    child: page,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: page,
                ),
                const SizedBox(height: 12),
                // The bar brings its own side margins, and needs no system
                // inset in the middle of a page.
                MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: MornyeTabBar(
                    destinations: destinations,
                    selectedIndex: _selected,
                    onSelected: (_) {},
                    level: MornyeGlassLevel.flat,
                  ),
                ),
              ],
            ),
    );
  }
}

/// A miniature window on tinted shapes.
class _MaterialPreview extends StatelessWidget {
  const _MaterialPreview({required this.destinations, required this.wide});

  final List<NavDestination> destinations;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final t = context.t;
    final height = wide ? 204.0 : 184.0;

    Widget bar(double width, double height, Color color) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
    );

    final content = Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(Icons.star, color: scheme.onPrimary, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              bar(double.infinity, 14, scheme.onSurface),
              const SizedBox(height: 8),
              bar(64, 10, scheme.primary),
            ],
          ),
        ),
      ],
    );

    Widget blob(double size, Color color) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.5),
      ),
    );

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            top: -height * 0.25,
            right: -height * 0.25,
            child: blob(height, scheme.primaryContainer),
          ),
          Positioned(
            bottom: -height * 0.15,
            left: -height * 0.15,
            child: blob(height * 0.75, scheme.tertiaryContainer),
          ),
          Center(
            child: Container(
              width: double.infinity,
              constraints: BoxConstraints(maxWidth: wide ? 420 : 300),
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(10),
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
              child: wide
                  ? Row(
                      children: [
                        _MiniSidebar(destinations: destinations),
                        const SizedBox(width: 12),
                        Expanded(child: content),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        content,
                        const SizedBox(height: 10),
                        _MiniBar(destinations: destinations),
                      ],
                    ),
            ),
          ),
          PositionedDirectional(
            top: 8,
            end: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
  }
}

/// The phone bar in small: a capsule of icons.
class _MiniBar extends StatelessWidget {
  const _MiniBar({required this.destinations});

  final List<NavDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: scheme.surfaceContainerHigh,
      ),
      child: Row(
        children: [
          for (final (i, d) in destinations.indexed)
            Expanded(
              key: ValueKey(i),
              child: Container(
                key: ThemePreviewCard.itemKey,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: i == _selected ? scheme.secondaryContainer : null,
                ),
                child: IconTheme.merge(
                  data: IconThemeData(
                    size: 20,
                    color: i == _selected
                        ? scheme.onSecondaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                  child: i == _selected ? d.selectedIcon : d.icon,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The wide layout's navigation in small: a column of labelled rows.
class _MiniSidebar extends StatelessWidget {
  const _MiniSidebar({required this.destinations});

  final List<NavDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mornye = context.isMornye;
    return SizedBox(
      width: 136,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, d) in destinations.indexed)
              KeyedSubtree(
                key: ValueKey(i),
                child: _row(
                  theme,
                  d,
                  selected: i == _selected,
                  color: i != _selected
                      ? scheme.onSurfaceVariant
                      : mornye
                      ? scheme.primary
                      : scheme.onSecondaryContainer,
                  fill: i != _selected
                      ? null
                      : mornye
                      ? scheme.onSurface.withValues(alpha: 0.1)
                      : scheme.secondaryContainer,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    ThemeData theme,
    NavDestination destination, {
    required bool selected,
    required Color color,
    required Color? fill,
  }) => Container(
    key: ThemePreviewCard.itemKey,
    height: 28,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: ShapeDecoration(shape: const StadiumBorder(), color: fill),
    child: Row(
      children: [
        IconTheme.merge(
          data: IconThemeData(size: 16, color: color),
          child: selected ? destination.selectedIcon : destination.icon,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            destination.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );
}
