import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/mornye_theme.dart';

/// Indeterminate loading mark in the current style: the expressive morphing
/// indicator, or the iOS activity spinner under Mornye. It stops turning when
/// the OS asks for reduced motion or the page is off screen.
class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({
    super.key,
    this.size = 32,
    this.color,
    this.semanticLabel,
  });

  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final animate =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    return SizedBox.square(
      dimension: size,
      child: context.isMornye
          ? Semantics(
              label: semanticLabel,
              child: CupertinoActivityIndicator(
                radius: (size / 2).clamp(5.0, 20.0),
                color: color,
                animating: animate,
              ),
            )
          : FittedBox(
              child: M3ELoadingIndicator(
                size: 48,
                color: color,
                rotationTurns: animate ? null : 0,
                semanticLabel: semanticLabel,
              ),
            ),
    );
  }
}
