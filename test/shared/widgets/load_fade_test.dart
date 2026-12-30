import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solaris_record_app/src/shared/widgets/app_loading_indicator.dart';
import 'package:solaris_record_app/src/shared/widgets/load_fade.dart';

void main() {
  Widget page({required bool loading}) => MaterialApp(
    home: CustomScrollView(
      slivers: [
        SliverLoadFade(
          loading: loading,
          slivers: [
            SliverToBoxAdapter(
              child: loading
                  ? const DelayedLoadingIndicator()
                  : const Text('content'),
            ),
          ],
        ),
      ],
    ),
  );

  double opacity(WidgetTester tester) => tester
      .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
      .opacity
      .value;

  testWidgets('a quick load shows no mark and fades the content in', (
    tester,
  ) async {
    await tester.pumpWidget(page(loading: true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AppLoadingIndicator), findsNothing);
    await tester.pumpWidget(page(loading: false));
    expect(opacity(tester), 0);
    await tester.pumpAndSettle();
    expect(opacity(tester), 1);
  });

  testWidgets('a slow load shows the mark after the delay', (tester) async {
    await tester.pumpWidget(page(loading: true));
    await tester.pump(loadingMarkDelay);
    expect(find.byType(AppLoadingIndicator), findsOneWidget);
  });

  testWidgets('content that is there from the start does not fade', (
    tester,
  ) async {
    await tester.pumpWidget(page(loading: false));
    expect(opacity(tester), 1);
  });
}
