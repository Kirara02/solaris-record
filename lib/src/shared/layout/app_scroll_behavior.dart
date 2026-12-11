import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import 'android_glide_scroll_physics.dart';

/// Desktop scrollbars mark long vertical content only. Rows that scroll
/// sideways (shelves, chip rows) read cleaner without a bar.
class _VerticalScrollbarBehavior extends MaterialScrollBehavior {
  const _VerticalScrollbarBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => axisDirectionToAxis(details.direction) == Axis.horizontal
      ? child
      : super.buildScrollbar(context, child, details);
}

/// iOS-style fluid scroll: momentum glide and bounce instead of Android's
/// clamping stop. Lists that set their own physics are unaffected.
class _FluidScrollBehavior extends _VerticalScrollbarBehavior {
  const _FluidScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}

/// The Material style on Android: the bounce at both ends of a list, with the
/// platform's own glide between them, as in the Mornye app.
class _GlideScrollBehavior extends _VerticalScrollbarBehavior {
  const _GlideScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const AndroidGlideScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}

/// The scroll behavior of the app. The Mornye style scrolls fluid on phones
/// and macOS, and without the overscroll effect on a low-end device, where it
/// costs frames. Windows and Linux keep Material's desktop clamping. The
/// Material style bounces on Android with the platform's glide, and keeps the
/// platform physics elsewhere.
ScrollBehavior appScrollBehavior({required bool mornye, required bool lowEnd}) {
  const base = _VerticalScrollbarBehavior();
  if (!mornye) {
    return defaultTargetPlatform == TargetPlatform.android && !lowEnd
        ? const _GlideScrollBehavior()
        : base;
  }
  if (lowEnd) return base.copyWith(overscroll: false);
  final desktop = const {
    TargetPlatform.windows,
    TargetPlatform.linux,
  }.contains(defaultTargetPlatform);
  return desktop ? base : const _FluidScrollBehavior();
}
