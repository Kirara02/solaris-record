import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/mornye_theme.dart';

/// A pushed sub-page whose transition follows the style, like the Mornye app:
///
/// - Mornye on phones and tablets pushes the iOS way (parallax slide, edge
///   swipe to go back).
/// - Material on Android slides the page in over the one it covers, which
///   moves back and dims; on iOS it uses the same iOS push as Mornye.
/// - Desktops fade the page in, since a mouse press must not start a drag.
///
/// With reduced motion the page just appears.
class AppPage extends Page<void> {
  const AppPage({super.key, required this.child});

  final Widget child;

  static bool get _phone =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Route<void> createRoute(BuildContext context) {
    final iosPush =
        _phone &&
        (context.isMornye || defaultTargetPlatform == TargetPlatform.iOS);
    if (iosPush) {
      return CupertinoPageRoute<void>(settings: this, builder: (_) => child);
    }
    return PageRouteBuilder<void>(
      settings: this,
      pageBuilder: (_, _, _) => child,
      transitionDuration: _phone
          ? const Duration(milliseconds: 350)
          : const Duration(milliseconds: 250),
      reverseTransitionDuration: _phone
          ? const Duration(milliseconds: 350)
          : const Duration(milliseconds: 250),
      transitionsBuilder: (context, animation, secondary, child) {
        if (MediaQuery.disableAnimationsOf(context)) return child;
        return _phone
            ? _androidPush(animation, secondary, child)
            : _desktopFade(animation, child);
      },
    );
  }

  /// Where the arriving page starts and how far the covered page moves, as
  /// fractions of the width.
  static const _enterShift = 1 / 3;
  static const _coveredShift = 0.25;
  static const _scrim = 0.32;

  static Widget _androidPush(
    Animation<double> animation,
    Animation<double> secondary,
    Widget child,
  ) {
    final enter = CurvedAnimation(parent: animation, curve: Easing.standard);
    // The page is solid well before it has settled, so it never reads as a
    // ghost sliding over the page below.
    final solid = CurvedAnimation(
      parent: animation,
      curve: const Interval(0, 0.75),
    );
    final covered = CurvedAnimation(parent: secondary, curve: Easing.standard);
    return SlideTransition(
      position: Tween(
        begin: Offset.zero,
        end: const Offset(-_coveredShift, 0),
      ).animate(covered),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FadeTransition(
            opacity: solid,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(_enterShift, 0),
                end: Offset.zero,
              ).animate(enter),
              child: child,
            ),
          ),
          IgnorePointer(
            child: FadeTransition(
              opacity: covered,
              child: ColoredBox(color: Colors.black.withValues(alpha: _scrim)),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _desktopFade(Animation<double> animation, Widget child) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0.04, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
