import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'mornye_theme.dart';

/// The light tick of a changed selection (tab, segment, switch, slider step).
/// Only the Mornye style ticks, as iOS does; elsewhere the platform's own
/// controls already do or don't, and desktops have no haptics.
void selectionHaptic(BuildContext context) {
  if (context.isMornye) HapticFeedback.selectionClick();
}
