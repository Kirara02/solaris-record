import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solaris_record_app/src/shared/widgets/rolling_number.dart';

void main() {
  Widget page(String value, {bool reduceMotion = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: RollingNumber(value, memoryKey: 'pity'),
    ),
  );

  testWidgets('rolls only the changed digit, then rests as plain text', (
    tester,
  ) async {
    await tester.pumpWidget(page('41'));
    await tester.pumpWidget(page('42'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('4'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.bySemanticsLabel('42'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('42'), findsOneWidget);
  });

  testWidgets('waits for a covering dialog to close', (tester) async {
    await tester.pumpWidget(page('41'));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    showDialog<void>(
      context: navigator.context,
      builder: (_) => const Dialog(),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(page('42'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(find.text('42'), findsNothing);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('42'), findsOneWidget);
  });

  testWidgets('changes at once under reduced motion', (tester) async {
    await tester.pumpWidget(page('41', reduceMotion: true));
    await tester.pumpWidget(page('42', reduceMotion: true));
    expect(find.text('42'), findsOneWidget);
  });
}
