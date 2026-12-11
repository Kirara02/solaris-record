import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/mornye_theme.dart';

/// Pull-to-refresh with the expressive shape-morphing indicator on Material.
/// Mornye and reduced motion keep Flutter's [RefreshIndicator].
class AppRefreshIndicator extends StatelessWidget {
  const AppRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final RefreshCallback onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (context.isMornye || MediaQuery.disableAnimationsOf(context)) {
      return RefreshIndicator(onRefresh: onRefresh, child: child);
    }
    return M3ERefreshIndicator.contained(onRefresh: onRefresh, child: child);
  }
}
