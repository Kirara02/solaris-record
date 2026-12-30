import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/device_tier.dart';
import '../../features/settings/settings_providers.dart';
import '../layout/window_size.dart';
import '../theme/app_tokens.dart';
import '../theme/mornye_icons.dart';
import '../theme/mornye_theme.dart';

/// Header for every screen.
///
/// Phone root screens get a large title that shrinks as the list scrolls;
/// tablet and desktop root screens get a regular pinned top bar. Screens with
/// [showBack] always get a pinned bar with the back arrow and the title on the
/// same line.
///
/// On phones the page passes under the pinned bar, which turns see-through as
/// it does: frosted with "Blurred navigation" on a capable device, otherwise a
/// plain fade towards its lower edge.
class AppSliverHeader extends StatelessWidget {
  const AppSliverHeader({
    super.key,
    required this.title,
    this.actions,
    this.showBack = false,
  });

  final String title;
  final List<Widget>? actions;
  final bool showBack;

  /// From this width a root screen gets a regular top bar instead of the
  /// large collapsing title (phones keep the large title).
  static const double topBarBreakpoint = 600;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.crossAxisExtent >= topBarBreakpoint;
      if (showBack) {
        return _buildBackBar(
          context,
          under: wide ? null : _under(constraints.scrollOffset),
        );
      }
      if (wide) return _buildTopBar(context, constraints.crossAxisExtent);
      // The large title first collapses; the page reaches under it after.
      final collapse = context.tokens.headerExpandedHeight - kToolbarHeight;
      return _buildLargeTitle(
        context,
        under: _under(constraints.scrollOffset - collapse),
      );
    },
  );

  /// How far the page has reached under the bar, 0 to 1.
  static double _under(double overlap) => (overlap / 24).clamp(0.0, 1.0);

  /// Wide layouts: a fixed-height pinned bar with the title aligned to the
  /// content column and the actions at the end.
  Widget _buildTopBar(BuildContext context, double width) {
    final tokens = context.tokens;
    final scheme = Theme.of(context).colorScheme;
    // The app bar's own safe area already keeps its content clear of a rail
    // the page extends under; only the size class needs the width left of it.
    final inset = WindowSize.sideInset(
      width - MediaQuery.paddingOf(context).left,
    );
    return SliverAppBar(
      pinned: true,
      toolbarHeight: 72,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      centerTitle: false,
      titleSpacing: inset + 8,
      actionsPadding: EdgeInsets.only(right: inset),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: tokens.headerExpandedTitleSize - (context.isMornye ? 6 : 2),
          fontWeight: FontWeight.bold,
          color: scheme.onSurface,
          letterSpacing: context.isMornye ? -0.7 : null,
        ),
      ),
      actions: actions,
    );
  }

  /// The bar's status bar icons, which a transparent bar cannot work out.
  static SystemUiOverlayStyle _statusBar(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    );
  }

  /// [under] is null where the bar stays solid (wide layouts).
  Widget _buildBackBar(BuildContext context, {required double? under}) {
    final tokens = context.tokens;
    final scheme = Theme.of(context).colorScheme;
    return SliverAppBar(
      pinned: true,
      backgroundColor: under == null ? scheme.surface : Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: under == null ? null : 0,
      systemOverlayStyle: under == null ? null : _statusBar(context),
      flexibleSpace: under == null ? null : _HeaderBackdrop(under),
      automaticallyImplyLeading: false,
      centerTitle: context.isMornye,
      titleSpacing: context.isMornye ? null : 0,
      leading: IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: const AdaptiveIcon(Icons.arrow_back),
        onPressed: () => context.pop(),
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: context.isMornye ? 17 : tokens.headerExpandedTitleSize - 4,
          fontWeight: context.isMornye ? FontWeight.w600 : FontWeight.bold,
          color: scheme.onSurface,
        ),
      ),
      actions: actions,
    );
  }

  Widget _buildLargeTitle(BuildContext context, {required double under}) {
    final tokens = context.tokens;
    final scheme = Theme.of(context).colorScheme;
    // SliverAppBar adds the top safe-area inset to this itself, so adding
    // MediaQuery's padding here would double it on phones with a notch.
    final maxHeight = tokens.headerExpandedHeight;

    return SliverAppBar(
      expandedHeight: maxHeight,
      collapsedHeight: kToolbarHeight,
      pinned: true,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      systemOverlayStyle: _statusBar(context),
      automaticallyImplyLeading: false,
      actions: actions,
      flexibleSpace: Stack(
        fit: StackFit.expand,
        children: [
          _HeaderBackdrop(under),
          LayoutBuilder(
            builder: (context, constraints) {
              // Read the resolved sliver geometry so the collapse ratio stays
              // correct on devices with a top safe-area inset.
              final settings = context
                  .dependOnInheritedWidgetOfExactType<
                    FlexibleSpaceBarSettings
                  >();
              final minExtent = settings?.minExtent ?? kToolbarHeight;
              final maxExtent = settings?.maxExtent ?? maxHeight;
              final current = settings?.currentExtent ?? constraints.maxHeight;
              final delta = maxExtent - minExtent;
              final expand = delta > 0
                  ? ((current - minExtent) / delta).clamp(0.0, 1.0)
                  : 0.0;
              final fontSize =
                  tokens.headerCollapsedTitleSize +
                  (tokens.headerExpandedTitleSize -
                          tokens.headerCollapsedTitleSize) *
                      expand;

              return FlexibleSpaceBar(
                centerTitle: false,
                expandedTitleScale: 1.0,
                titlePadding: EdgeInsets.only(
                  // Align with the content column's left edge (margin + 8).
                  left: WindowSize.sideInset(constraints.maxWidth) + 8,
                  right: tokens.gapLg,
                  bottom: tokens.gapLg,
                ),
                title: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                    // The iOS large title is set a little tighter.
                    letterSpacing: context.isMornye ? -0.7 : null,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// What a phone's pinned bar stands on. At rest it is the plain surface; the
/// further the page is [under] it, the more shows through.
class _HeaderBackdrop extends ConsumerWidget {
  const _HeaderBackdrop(this.under);

  final double under;

  /// Key of the see-through backdrop, for tests.
  static const frostKey = ValueKey('header-frost');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surface = Theme.of(context).colorScheme.surface;
    if (under == 0 || MediaQuery.highContrastOf(context)) {
      return ColoredBox(color: surface);
    }
    final blur =
        ref.watch(navBarBlurProvider) &&
        ref.watch(deviceTierProvider) != DeviceTier.low;
    Color at(double opacity) =>
        surface.withValues(alpha: 1 - (1 - opacity) * under);
    final tint = DecoratedBox(
      key: frostKey,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: blur ? [at(0.8), at(0.56)] : [surface, at(0.94), at(0)],
          stops: blur ? null : const [0, 0.8, 1],
        ),
      ),
    );
    if (!blur) return tint;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: tint,
      ),
    );
  }
}
