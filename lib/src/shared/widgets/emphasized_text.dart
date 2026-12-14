import 'package:material_ui/material_ui.dart';

/// A percentage (also a run of them, `12%/15%/18%`) or a time in seconds:
/// `15s`, `15 seconds`, `20 detik`, `15秒`.
final _emphasis = RegExp(
  r'(?<![A-Za-z\d.])\d+(?:[.,]\d+)?\s?'
  r'(?:[%％](?:\s?/\s?\d+(?:[.,]\d+)?\s?[%％])*'
  r'|(?:s|secs?|seconds?|detik)(?![A-Za-z])|秒)',
  caseSensitive: false,
);

/// [text] as spans, with its percentages and seconds in bold and in [color]
/// so the numbers that matter stand out of a long skill or effect description
/// that is set in a quieter colour.
List<InlineSpan> emphasizeNumbers(String text, {Color? color}) {
  final spans = <InlineSpan>[];
  var at = 0;
  for (final m in _emphasis.allMatches(text)) {
    if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
    spans.add(
      TextSpan(
        text: m[0],
        style: TextStyle(fontWeight: FontWeight.w700, color: color),
      ),
    );
    at = m.end;
  }
  if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
  return spans;
}

/// A description whose percentages and seconds are bold and in the full text
/// colour; [style] sets the quieter colour of the rest.
class EmphasizedText extends StatelessWidget {
  const EmphasizedText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: style,
      children: emphasizeNumbers(
        text,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
    maxLines: maxLines,
    overflow: overflow,
  );
}
