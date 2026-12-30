import 'package:material_ui/material_ui.dart';

/// A count whose changed digits roll to the new value, upwards when it grows.
///
/// The last value is remembered per [memoryKey] in the page's [PageStorage],
/// so it also rolls when the widget is rebuilt for another account or pull
/// type. While a dialog or sheet covers the page the roll waits, to be seen.
/// At rest it is a plain [Text]; under reduced motion it always is.
class RollingNumber extends StatefulWidget {
  const RollingNumber(
    this.value, {
    super.key,
    required this.memoryKey,
    this.style,
  });

  final String value;
  final String memoryKey;
  final TextStyle? style;

  @override
  State<RollingNumber> createState() => _RollingNumberState();
}

class _RollingNumberState extends State<RollingNumber>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  /// The value rolled away from; null at rest.
  String? _from;
  bool _restored = false;

  Object get _storageId => 'rolling-number-${widget.memoryKey}';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restored) return;
    _restored = true;
    final last = PageStorage.maybeOf(context)
        ?.readState(context, identifier: _storageId);
    _change(last is String ? last : widget.value);
  }

  @override
  void didUpdateWidget(RollingNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _change(oldWidget.value);
  }

  void _change(String old) {
    PageStorage.maybeOf(context)
        ?.writeState(context, widget.value, identifier: _storageId);
    _controller.value = 0;
    if (old == widget.value || MediaQuery.disableAnimationsOf(context)) {
      _from = null;
      return;
    }
    _from = old;
    _rollWhenUncovered();
  }

  void _rollWhenUncovered() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _from == null) return;
      Route<Object?>? top;
      // Pops nothing: the predicate accepts the first route it sees.
      Navigator.maybeOf(context, rootNavigator: true)?.popUntil((route) {
        top = route;
        return true;
      });
      final cover = top;
      if (cover is PopupRoute<Object?> && cover != ModalRoute.of(context)) {
        cover.popped.whenComplete(_rollWhenUncovered);
        return;
      }
      _controller.forward(from: 0).then((_) {
        if (mounted) setState(() => _from = null);
      });
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  static int _number(String text) =>
      int.tryParse(text.replaceAll(RegExp(r'\D'), '')) ?? 0;

  @override
  Widget build(BuildContext context) {
    final from = _from;
    final value = widget.value;
    if (from == null) return Text(value, style: widget.style);
    final up = _number(value) >= _number(from) ? 1.0 : -1.0;
    final old = from.padLeft(value.length);
    final offset = old.length - value.length;

    Widget glyph(String char) => Text(char, style: widget.style);

    return Semantics(
      label: value,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _curve,
          // Wraps like the text it stands in for, and keeps its baseline.
          builder: (context, _) => Wrap(
            textDirection: TextDirection.ltr,
            children: [
              for (var i = 0; i < value.length; i++)
                if (old[i + offset] == value[i])
                  glyph(value[i])
                else
                  ClipRect(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        FractionalTranslation(
                          translation: Offset(0, -up * _curve.value),
                          child: glyph(old[i + offset]),
                        ),
                        FractionalTranslation(
                          translation: Offset(0, up * (1 - _curve.value)),
                          child: glyph(value[i]),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
