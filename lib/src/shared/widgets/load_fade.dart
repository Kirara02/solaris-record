import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_loading_indicator.dart';

/// How long a load may take before it shows a loading mark, so a faster one
/// (a cached answer) shows none.
const loadingMarkDelay = Duration(milliseconds: 200);

const _fade = Duration(milliseconds: 220);

/// The centred loading mark, which appears only after [loadingMarkDelay].
class DelayedLoadingIndicator extends StatefulWidget {
  const DelayedLoadingIndicator({super.key});

  @override
  State<DelayedLoadingIndicator> createState() =>
      _DelayedLoadingIndicatorState();
}

class _DelayedLoadingIndicatorState extends State<DelayedLoadingIndicator> {
  Timer? _timer;
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(loadingMarkDelay, () => setState(() => _show = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: _show ? const AppLoadingIndicator() : const SizedBox.shrink(),
  );
}

/// [slivers] of a page that loads: they fade in once [loading] ends. A page
/// that has its data from the start is shown as it is, and so is every page
/// under reduced motion.
class SliverLoadFade extends StatefulWidget {
  const SliverLoadFade({
    super.key,
    required this.loading,
    required this.slivers,
  });

  final bool loading;
  final List<Widget> slivers;

  @override
  State<SliverLoadFade> createState() => _SliverLoadFadeState();
}

class _SliverLoadFadeState extends State<SliverLoadFade>
    with SingleTickerProviderStateMixin {
  late final _opacity = AnimationController(
    vsync: this,
    duration: _fade,
    value: 1,
  );

  @override
  void didUpdateWidget(SliverLoadFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loading &&
        !widget.loading &&
        !MediaQuery.disableAnimationsOf(context)) {
      _opacity.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SliverFadeTransition(
    opacity: _opacity,
    alwaysIncludeSemantics: true,
    sliver: SliverMainAxisGroup(slivers: widget.slivers),
  );
}
