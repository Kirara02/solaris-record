import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/i18n/gen/strings.g.dart';
import '../../shared/i18n/pool_labels.dart';
import '../../shared/layout/window_size.dart';
import '../../shared/routing/app_routes.dart';
import '../../shared/theme/app_tokens.dart';
import '../../shared/theme/mornye_icons.dart';
import '../../shared/theme/mornye_theme.dart';
import '../../shared/widgets/crossed_swords_icon.dart';
import '../../shared/widgets/settings_group.dart';
import '../settings/settings_providers.dart';
import '../stats/domain/pool_type.dart';
import '../stats/pool_selection.dart';
import 'mornye_sidebar.dart';
import 'nav_destination.dart';
import 'rail_brand.dart';
import 'rail_metrics.dart';
import 'rail_state.dart';

/// Tablet / desktop layout: a navigation rail on the left.
///
/// - The first destination (Overview) is at the top. With the rail expanded, a
///   collapsible "Pull types" group below it lists the pull types, so the
///   Convene screen itself needs no selector.
/// - Settings is pinned to the bottom, where desktop apps usually keep it (the
///   pinned destinations' branches are [pinnedBranches]). Challenges and
///   Explore have no destination of their own: their tools are collapsible
///   groups in the list, and each tab's root screen forwards to its first
///   tool.
/// - The rail is always expanded; it has no collapsed mode.
class WideShell extends ConsumerWidget {
  const WideShell({
    super.key,
    required this.navigationShell,
    required this.destinations,
    required this.size,
    required this.location,
  });

  final StatefulNavigationShell navigationShell;
  final List<NavDestination> destinations;
  final WindowSize size;

  /// Current full path; tells which Explore tool is open, to highlight it in
  /// the Explore group.
  final String location;

  /// Width of the always-expanded rail. Pages extend under it and keep clear
  /// through `MediaQuery.padding.left`.
  static const railWidth = 280.0;

  /// Mornye floats the rail as a glass panel inset from the window edge; the
  /// pages still reserve [railWidth].
  static const mornyePanelInset = 12.0;
  static const mornyePanelWidth = railWidth - 2 * mornyePanelInset;

  /// Branch of each pinned destination (Settings); branches 1 and 2,
  /// Challenges and Explore, are only reached through their groups.
  static const pinnedBranches = [3];

  /// Key of the pinned bottom destination.
  static const bottomItemKey = ValueKey('rail-bottom-item');

  /// Key of the collapsible "Pull types" header.
  static const poolGroupHeaderKey = ValueKey('rail-pool-group-header');

  /// Key of the collapsible "Challenges" header.
  static const challengesGroupHeaderKey = ValueKey(
    'rail-challenges-group-header',
  );

  /// Key of the collapsible "Explore" header.
  static const exploreGroupHeaderKey = ValueKey('rail-explore-group-header');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final blur = ref.watch(navBarBlurProvider);
    final tint = groupColor(context);
    final shell = navigationShell;
    final current = shell.currentIndex;
    final groupOpen = ref.watch(poolGroupExpandedProvider);
    final pool = ref.watch(selectedPoolProvider);

    // The same tools as the phone's Challenges and Explore tabs, one group
    // each, in the order of their branches (1 and 2).
    final specs = [
      (
        branch: 1,
        root: AppRoutes.challenges,
        key: WideShell.challengesGroupHeaderKey,
        label: t.nav.challenges,
        icon: const CrossedSwordsIcon(),
        tooltip: t.challenges.toggleGroup,
        open: ref.watch(challengesGroupExpandedProvider),
        toggle: ref.read(challengesGroupExpandedProvider.notifier).toggle,
        tools: [
          (t.explore.tower, AppRoutes.tower),
          (t.explore.whiwa, AppRoutes.whiwa),
          (t.explore.matrix, AppRoutes.matrix),
        ],
      ),
      (
        branch: 2,
        root: AppRoutes.explore,
        key: WideShell.exploreGroupHeaderKey,
        label: t.nav.explore,
        icon: const AdaptiveIcon(Icons.explore_outlined),
        tooltip: t.explore.toggleGroup,
        open: ref.watch(exploreGroupExpandedProvider),
        toggle: ref.read(exploreGroupExpandedProvider.notifier).toggle,
        tools: [
          (t.explore.guide, AppRoutes.guide),
          (t.explore.team, AppRoutes.team),
          (t.explore.story, AppRoutes.story),
          (t.explore.bestiary, AppRoutes.bestiary),
          (t.explore.redeem, AppRoutes.redeem),
        ],
      ),
    ];

    // Flat rail indexes: 0 Overview, then the pull types while their group is
    // open, then the tools of each open group.
    var selectedIndex = current == 0
        ? railSelectedIndex(branch: 0, groupVisible: groupOpen, pool: pool)
        : -1;
    var nextIndex = 1 + (groupOpen ? PoolType.values.length : 0);
    final toolPaths = <String>[];
    final toolsBase = nextIndex;
    final groups = <SidebarToolGroup>[];
    for (final spec in specs) {
      final active = current == spec.branch
          ? spec.tools.indexWhere((e) => location.startsWith(e.$2))
          : -1;
      if (spec.open) {
        if (active >= 0) selectedIndex = nextIndex + active;
        nextIndex += spec.tools.length;
        toolPaths.addAll([for (final e in spec.tools) e.$2]);
      }
      groups.add(
        SidebarToolGroup(
          header: PoolGroupHeader(
            key: spec.key,
            label: spec.label,
            icon: spec.icon,
            activeLabel: !spec.open && active >= 0
                ? spec.tools[active].$1
                : null,
            tooltip: spec.tooltip,
            open: spec.open,
            onToggle: spec.toggle,
          ),
          labels: [for (final e in spec.tools) e.$1],
          open: spec.open,
          selected: active,
          onSelected: (j) => context.go(spec.tools[j].$2),
        ),
      );
      // A tab's list screen is for phones; here the sidebar group does its
      // job, so land on the first tool.
      if (current == spec.branch && location == spec.root) {
        final first = spec.tools.first.$2;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) context.go(first);
        });
      }
    }

    final main = destinations.sublist(0, 1);
    final pinned = destinations.sublist(1);
    assert(pinned.length == WideShell.pinnedBranches.length);

    void selectBranch(int i) =>
        shell.goBranch(i, initialLocation: i == current);

    void onSelected(int i) {
      if (i >= toolsBase) return context.go(toolPaths[i - toolsBase]);
      // 0 is Overview; 1.. are the pull types of the open group.
      final selection = i == 0 ? null : PoolType.values[i - 1];
      ref.read(selectedPoolProvider.notifier).select(selection);
      shell.goBranch(0, initialLocation: current == 0);
    }

    final Widget rail = context.isMornye
        ? MornyeSidebar(
            main: main,
            pinned: pinned,
            pinnedKeys: [
              for (var i = 0; i < pinned.length; i++)
                i == pinned.length - 1 ? WideShell.bottomItemKey : null,
            ],
            selectedIndex: current == 0
                ? railSelectedIndex(
                    branch: 0,
                    groupVisible: groupOpen,
                    pool: pool,
                  )
                : -1,
            extraGroups: groups,
            pinnedSelected: WideShell.pinnedBranches.indexOf(current),
            groupHeader: PoolGroupHeader(
              key: WideShell.poolGroupHeaderKey,
              label: t.stats.poolTypes,
              activeLabel: !groupOpen ? pool?.label(t) : null,
              tooltip: t.stats.togglePoolTypes,
              open: groupOpen,
              onToggle: ref.read(poolGroupExpandedProvider.notifier).toggle,
            ),
            poolLabels: [for (final p in PoolType.values) p.label(t)],
            groupOpen: groupOpen,
            onSelected: onSelected,
            onPinnedTap: (i) => selectBranch(WideShell.pinnedBranches[i]),
          )
        : M3ENavigationRail(
            background: context.isMornye
                ? Colors.transparent
                : blur
                ? tint.withValues(alpha: 0.72)
                : tint,
            type: M3ENavigationRailType.alwaysExpand,
            labelBehavior: M3ENavigationRailLabelBehavior.alwaysShow,
            leading: const RailBrand(expanded: true),
            showDivider: true,
            // Wide enough for the longest pull-type label ("Standard Resonator").
            expandedWidth: context.isMornye
                ? WideShell.mornyePanelWidth
                : WideShell.railWidth,
            selectedIndex: selectedIndex,
            onDestinationSelected: onSelected,
            sections: [
              M3ENavigationRailSection(
                destinations: [
                  for (final d in main)
                    M3ENavigationRailDestination(
                      icon: d.icon,
                      selectedIcon: d.selectedIcon,
                      label: d.label,
                    ),
                ],
              ),
              M3ENavigationRailSection(
                header: PoolGroupHeader(
                  key: WideShell.poolGroupHeaderKey,
                  label: t.stats.poolTypes,
                  // While collapsed, say which pull type the screen shows.
                  activeLabel: !groupOpen ? pool?.label(t) : null,
                  tooltip: t.stats.togglePoolTypes,
                  open: groupOpen,
                  onToggle: ref.read(poolGroupExpandedProvider.notifier).toggle,
                ),
                destinations: [
                  if (groupOpen)
                    for (final p in PoolType.values)
                      M3ENavigationRailDestination(
                        // Nested under the group header, so no icon.
                        icon: const SizedBox.shrink(),
                        label: p.label(t),
                        semanticLabel: p.label(t),
                        short: true,
                      ),
                ],
              ),
              for (final group in groups)
                M3ENavigationRailSection(
                  header: group.header,
                  destinations: [
                    if (group.open)
                      for (final label in group.labels)
                        M3ENavigationRailDestination(
                          icon: const SizedBox.shrink(),
                          label: label,
                          semanticLabel: label,
                          short: true,
                        ),
                  ],
                ),
            ],
            trailing: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Separates the pinned destinations from the list above them.
                Divider(
                  height: 1,
                  color: Theme.of(context).colorScheme.outlineVariant
                      .withValues(alpha: 0.6),
                ),
                for (final (i, d) in pinned.indexed)
                  RailBottomItem(
                    key: i == pinned.length - 1
                        ? WideShell.bottomItemKey
                        : null,
                    destination: d,
                    selected: current == WideShell.pinnedBranches[i],
                    onTap: () => selectBranch(WideShell.pinnedBranches[i]),
                    last: i == pinned.length - 1,
                  ),
              ],
            ),
          );

    // The page fills the window and the rail sits over it, translucent with a
    // blur behind, so what scrolls near the rail shows through faintly. The
    // pages read the rail's width as left padding (see SliverAdaptivePadding).
    Widget railView = SizedBox(width: WideShell.railWidth, child: rail);
    if (context.isMornye) {
      railView = SizedBox(
        width: WideShell.mornyePanelWidth,
        child: _MornyeSidebarPanel(child: rail),
      );
    } else if (blur) {
      railView = ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          blendMode: BlendMode.src,
          child: railView,
        ),
      );
    }
    final media = MediaQuery.of(context);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: MediaQuery(
              data: media.copyWith(
                padding: media.padding.copyWith(left: WideShell.railWidth),
              ),
              child: shell,
            ),
          ),
          if (context.isMornye)
            Positioned(
              left: WideShell.mornyePanelInset,
              top: media.padding.top + WideShell.mornyePanelInset,
              bottom: media.padding.bottom + WideShell.mornyePanelInset,
              child: railView,
            )
          else
            Positioned(left: 0, top: 0, bottom: 0, child: railView),
        ],
      ),
    );
  }
}

/// Clickable header of the pull-type group: label plus a chevron that points
/// up while the group is open.
class PoolGroupHeader extends StatelessWidget {
  const PoolGroupHeader({
    super.key,
    required this.label,
    required this.tooltip,
    required this.open,
    required this.onToggle,
    this.activeLabel,
    this.icon = const AdaptiveIcon(groupIcon),
  });

  final String label;

  /// Icon of this group's header (the pull types use [groupIcon]).
  final Widget icon;

  /// Name of the shown pull type, displayed as a pill while the group is
  /// collapsed and nothing in the list can be highlighted.
  final String? activeLabel;
  final String tooltip;

  /// Narrowest inner width (after the header's own padding) that still fits
  /// icon, label and chevron.
  static const labelMinWidth = 130.0;

  /// Icon of the group header. The pull types nested below have none.
  static const groupIcon = Icons.layers_outlined;

  /// Key of the active pull-type pill, for tests.
  static const activePillKey = ValueKey('rail-pool-group-active');
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tintedIcon = IconTheme.merge(
      data: IconThemeData(
        size: 24,
        color: activeLabel != null ? scheme.primary : scheme.onSurfaceVariant,
      ),
      child: icon,
    );
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(context.tokens.radiusCover),
        child: Padding(
          // The rail already insets section headers by 16px; with 16px more the
          // icon lines up with the Overview icon above (x = 32).
          padding: const EdgeInsets.fromLTRB(16, 10, 20, 6),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Too narrow (rail still animating open): just the icon.
              if (constraints.maxWidth < labelMinWidth) {
                return tintedIcon;
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      tintedIcon,
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      AnimatedRotation(
                        turns: open ? 0.5 : 0,
                        duration: context.tokens.motionFast,
                        child: AdaptiveIcon(
                          Icons.expand_more,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  if (activeLabel != null)
                    // Own line, under the label, so a long name ("Standard
                    // Resonator") fits.
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 32),
                      child: Container(
                        key: PoolGroupHeader.activePillKey,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(
                            context.tokens.radiusCover,
                          ),
                        ),
                        child: Text(
                          activeLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSecondaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A rail destination drawn by hand so it can sit at the bottom of the rail,
/// matching the look of the rail's own items (pill when selected).
class RailBottomItem extends StatelessWidget {
  const RailBottomItem({
    super.key,
    required this.destination,
    required this.selected,
    required this.onTap,
    this.last = true,
  });

  final NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  /// Whether this is the last pinned item (it gets the bottom margin).
  final bool last;

  /// Narrowest slot width that still fits icon, gap and a label.
  static const labelMinWidth = 120.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.tokens;
    final fg = selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    final icon = IconTheme(
      data: IconThemeData(color: fg, size: 24),
      child: selected ? destination.selectedIcon : destination.icon,
    );

    // While the rail animates open the slot is still too narrow for icon +
    // label, so show just the icon until there is room.
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth >= RailBottomItem.labelMinWidth;
        return AnimatedContainer(
          duration: tokens.motionFast,
          height: RailMetrics.itemHeight,
          alignment: room ? null : Alignment.center,
          padding: room
              ? const EdgeInsets.symmetric(horizontal: 16)
              : EdgeInsets.zero,
          decoration: BoxDecoration(
            color: !selected
                ? Colors.transparent
                : context.isMornye
                ? scheme.onSurface.withValues(
                    alpha: theme.brightness == Brightness.dark ? 0.16 : 0.08,
                  )
                : scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(
              context.isMornye
                  ? RailMetrics.itemHeight / 2
                  : RailMetrics.indicatorRadius,
            ),
          ),
          child: room
              ? Row(
                  children: [
                    icon,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        destination.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: fg,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                )
              : icon,
        );
      },
    );

    return Padding(
      // The rail's trailing slot already insets by 16px on each side, which is
      // what the other items' indicators use too.
      padding: EdgeInsets.fromLTRB(0, 12, 0, last ? 16 : 0),
      child: Semantics(
        button: true,
        selected: selected,
        label: destination.label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(RailMetrics.indicatorRadius),
          child: content,
        ),
      ),
    );
  }
}

/// The Mornye sidebar panel. Like the Mornye desktop app's, it is a solid
/// rounded panel with a hairline and a soft shadow, not glass: glass is kept
/// for what floats over content (menus, sheets, dialogs, the tab bar).
class _MornyeSidebarPanel extends StatelessWidget {
  const _MornyeSidebarPanel({required this.child});

  final Widget child;

  static const _radius = 28.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? const Color(0xff1e1e20) : const Color(0xffefeff3),
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(
          color: scheme.onSurface.withValues(alpha: 0.08),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}
