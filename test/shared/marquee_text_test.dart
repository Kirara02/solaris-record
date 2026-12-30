import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solaris_record_app/src/shared/widgets/marquee_text.dart';

void main() {
  /// Only a text that doesn't fit is clipped, to slide under the edges.
  final sliding = find.descendant(
    of: find.byType(MarqueeText),
    matching: find.byType(ClipRect),
  );

  Future<void> pump(
    WidgetTester tester, {
    required double width,
    required double textScale,
    bool boldText = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              boldText: boldText,
            ),
            // Loose constraints, as inside a segment of a segmented control.
            child: Center(
              child: SizedBox(
                width: width,
                child: const Center(
                  child: MarqueeText('System', style: TextStyle(fontSize: 14)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  // Below 1 is what a browser with a small font size reports.
  for (final scale in [0.75, 0.85, 1.0, 1.5]) {
    testWidgets('a text that fits stays still at text scale $scale', (
      tester,
    ) async {
      await pump(tester, width: 300, textScale: scale);
      expect(sliding, findsNothing);
      expect(find.text('System'), findsOneWidget);
    });

    testWidgets('a text that does not fit slides at text scale $scale', (
      tester,
    ) async {
      await pump(tester, width: 30, textScale: scale);
      expect(sliding, findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a text that fits stays still with bold text', (tester) async {
    await pump(tester, width: 300, textScale: 1, boldText: true);
    expect(sliding, findsNothing);
  });
}
