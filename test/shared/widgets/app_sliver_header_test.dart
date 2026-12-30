import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:solaris_record_app/src/data/preferences.dart';
import 'package:solaris_record_app/src/shared/widgets/app_sliver_header.dart';

void main() {
  const frost = ValueKey('header-frost');

  Future<void> pump(
    WidgetTester tester, {
    required double width,
    bool blur = true,
  }) async {
    SharedPreferences.setMockInitialValues({'nav_blur': blur});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(
          home: CustomScrollView(
            slivers: [
              AppSliverHeader(title: 'Guide'),
              SliverToBoxAdapter(child: SizedBox(height: 2000)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> scroll(WidgetTester tester) async {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pump();
  }

  testWidgets('a phone header turns frosted once the page is under it', (
    tester,
  ) async {
    await pump(tester, width: 400);
    expect(find.byKey(frost), findsNothing);
    await scroll(tester);
    expect(find.byKey(frost), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('with "Blurred navigation" off it only fades', (tester) async {
    await pump(tester, width: 400, blur: false);
    await scroll(tester);
    expect(find.byKey(frost), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('a wide header stays solid', (tester) async {
    await pump(tester, width: 1000);
    await scroll(tester);
    expect(find.byKey(frost), findsNothing);
  });
}
