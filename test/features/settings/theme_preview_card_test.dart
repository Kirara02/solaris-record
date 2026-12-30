import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solaris_record_app/src/features/settings/domain/theme_settings.dart';
import 'package:solaris_record_app/src/features/settings/presentation/theme_preview_card.dart';
import 'package:solaris_record_app/src/features/settings/settings_providers.dart';
import 'package:solaris_record_app/src/features/shell/mornye_tab_bar.dart';
import 'package:solaris_record_app/src/shared/routing/app_router.dart';

import '../../support/app_harness.dart';

void main() {
  setUpAll(loadInterFont);

  // 320 is the narrowest phone; 600 is where the shell turns wide.
  for (final width in [320.0, 600.0, 1280.0]) {
    for (final style in AppThemeStyle.values) {
      testWidgets('preview shows five destinations, $style at $width', (
        tester,
      ) async {
        final router = await pumpApp(tester, size: Size(width, 900));
        router.go(AppRoutes.appearance);
        await tester.pump(const Duration(seconds: 1));
        await ProviderScope.containerOf(
          tester.element(find.byType(Scaffold).first),
        ).read(themeSettingsControllerProvider.notifier).setStyle(style);
        await tester.pump(const Duration(seconds: 1));

        final preview = find.byType(ThemePreviewCard);
        final items = find.descendant(
          of: preview,
          matching: find.byKey(ThemePreviewCard.itemKey),
        );
        final tabBar = find.descendant(
          of: preview,
          matching: find.byType(MornyeTabBar),
        );
        if (style == AppThemeStyle.mornye && width < 600) {
          expect(
            tester.widget<MornyeTabBar>(tabBar).destinations,
            hasLength(5),
          );
        } else {
          expect(tabBar, findsNothing);
          expect(items, findsNWidgets(5));
          // Stacked rows in a sidebar, side by side in a phone bar.
          final first = tester.getCenter(items.first);
          final last = tester.getCenter(items.last);
          if (width < 600) {
            expect(last.dy, first.dy);
          } else {
            expect(last.dx, first.dx);
          }
        }
        expect(tester.takeException(), isNull);

        await disposeApp(tester);
      });
    }
  }
}
