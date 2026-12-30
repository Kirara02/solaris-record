import 'package:material_ui/material_ui.dart';

/// Two crossed swords, the Challenges destination's icon. Drawn here because
/// the Material set has no such glyph. Like an [Icon] it takes its size, colour
/// and opacity from the [IconTheme].
class CrossedSwordsIcon extends StatelessWidget {
  const CrossedSwordsIcon({super.key, this.filled = false});

  /// Solid blades, for the selected state.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final color = theme.color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox.square(
      dimension: theme.size ?? 24,
      child: CustomPaint(
        painter: CrossedSwordsPainter(
          color: color.withValues(alpha: color.a * (theme.opacity ?? 1)),
          filled: filled,
        ),
      ),
    );
  }
}

/// Paints the swords on the 24 unit grid of the Material icons.
class CrossedSwordsPainter extends CustomPainter {
  const CrossedSwordsPainter({required this.color, required this.filled});

  final Color color;
  final bool filled;

  /// The blade of the sword whose tip points to the top right.
  static final _blade = Path()
    ..moveTo(21, 3)
    ..lineTo(21, 5.8)
    ..lineTo(10, 16.8)
    ..lineTo(7.2, 14)
    ..lineTo(18.2, 3)
    ..close();

  /// The same path seen in a mirror, for the other sword.
  static Path _mirrored(Path path) => path.transform(
    (Matrix4.identity()
          ..translateByDouble(24, 0, 0, 1)
          ..scaleByDouble(-1, 1, 1, 1))
        .storage,
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);

    Paint stroke(double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    void blade(Path path) {
      if (filled) canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke(filled ? 0.8 : 1.5));
    }

    // Its own layer, so the gap cut around the front blade shows whatever is
    // behind the icon.
    canvas.saveLayer(const Rect.fromLTWH(0, 0, 24, 24), Paint());
    final front = _mirrored(_blade);
    blade(_blade);
    canvas
      ..drawPath(front, Paint()..blendMode = BlendMode.clear)
      ..drawPath(
        front,
        stroke(filled ? 2.8 : 1.5)..blendMode = BlendMode.clear,
      );
    blade(front);
    canvas.restore();

    for (final mirror in [false, true]) {
      double x(double value) => mirror ? 24 - value : value;
      canvas
        // Guard, grip and pommel.
        ..drawLine(Offset(x(5.6), 13.6), Offset(x(10.4), 18.4), stroke(1.9))
        ..drawLine(Offset(x(8), 16), Offset(x(4.8), 19.2), stroke(2.2))
        ..drawCircle(Offset(x(4.2), 19.8), 1.6, fill);
    }
  }

  @override
  bool shouldRepaint(CrossedSwordsPainter oldDelegate) =>
      color != oldDelegate.color || filled != oldDelegate.filled;
}
