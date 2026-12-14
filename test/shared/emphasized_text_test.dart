import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solaris_record_app/src/shared/widgets/emphasized_text.dart';

List<String> bold(String text) => [
  for (final s in emphasizeNumbers(text).whereType<TextSpan>())
    if (s.style?.fontWeight == FontWeight.w700) s.text!,
];

void main() {
  test('percentages and seconds are bold, other numbers are not', () {
    expect(
      bold(
        'Increases Max HP by 12%. Restores 8 points, once every 20s. '
        'Lasts 6 seconds. Grants 12%/15%/18% ATK for 15秒 or 20 detik.',
      ),
      ['12%', '20s', '6 seconds', '12%/15%/18%', '15秒', '20 detik'],
    );
    expect(bold('Hits 3 time(s) with S1 and 5 sets'), isEmpty);
  });
}
