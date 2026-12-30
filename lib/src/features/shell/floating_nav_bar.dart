import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/theme/app_motion.dart';
import '../../shared/theme/mornye_icons.dart';
import 'nav_destination.dart';

/// The phone's navigation bar in the Material style: a capsule floating over
/// the page. Only the selected tab shows its label, beside its icon, inside a
/// pill that stretches across to the next selection. The page fades out behind
/// the bar so it stays legible.
class FloatingNavBar extends StatefulWidget {
  const FloatingNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.blur,
  });

  final List<NavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Frosted over a blur of the page ("Translucent navigation"), or solid.
  final bool blur;

  @override
  State<FloatingNavBar> createState() => _FloatingNavBarState();
}

const _height = 64.0;
const _pillHeight = 48.0;
const _iconSize = 24.0;
const _labelGap = 6.0;
const _pillPadding = 12.0;
const _minSlot = 48.0;

/// Space inside the capsule, before the first tab and after the last.
const _inset = 4.0;

/// Margins around the capsule; the bottom one is added to the system inset.
const _sideMargin = 8.0;
const _topMargin = 8.0;
const _bottomMargin = 8.0;
const _maxWidth = 560.0;

/// The pill has a fixed height, so the label stops growing here.
const _maxLabelScale = 1.5;

class _FloatingNavBarState extends State<FloatingNavBar>
    with SingleTickerProviderStateMixin {
  // The pill's front edge runs ahead on the fast spring and the back edge
  // follows on the softer one, so the pill stretches while it travels.
  static final _lead = SpringCurve(M3EMotion.expressiveSpatialFast);
  static final _trail = SpringCurve(M3EMotion.expressiveSpatialDefault);
  static final _duration = _lead.duration > _trail.duration
      ? _lead.duration
      : _trail.duration;
  static final _leadCurve = _interval(_lead);
  static final _trailCurve = _interval(_trail);

  static Curve _interval(SpringCurve spring) => Interval(
    0,
    spring.duration.inMicroseconds / _duration.inMicroseconds,
    curve: spring,
  );

  late final _move = AnimationController(
    vsync: this,
    duration: _duration,
    value: 1,
  );

  // How selected each tab is (0 to 1) and the pill's edges, as fractions of
  // the row counted from its start: as last built, and where the current move
  // started from.
  List<double> _weights = const [];
  (double, double) _pill = (0, 0);
  List<double> _fromWeights = const [];
  (double, double) _fromPill = (0, 0);

  @override
  void didUpdateWidget(FloatingNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex == widget.selectedIndex) return;
    _fromWeights = _weights;
    _fromPill = _pill;
    if (MediaQuery.disableAnimationsOf(context) ||
        _fromWeights.length != widget.destinations.length) {
      _move.value = 1;
    } else {
      _move.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    // On pure black a dark capsule needs an edge to be seen.
    final amoled = dark && scheme.surface == Colors.black;
    final radius = BorderRadius.circular(_height / 2);

    Widget capsule = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: amoled ? Border.all(color: scheme.outlineVariant) : null,
      ),
      child: Material(
        color: widget.blur
            ? scheme.surfaceContainerHigh.withValues(alpha: 0.56)
            : scheme.surfaceContainerHigh,
        child: SizedBox(
          height: _height,
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _inset),
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  _buildRow(context, constraints.maxWidth),
            ),
          ),
        ),
      ),
    );
    if (widget.blur) {
      capsule = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: capsule,
      );
    }

    final systemInset = MediaQuery.paddingOf(context).bottom;
    final total = _topMargin + _height + _bottomMargin + systemInset;
    final page = theme.scaffoldBackgroundColor;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The page shows behind Android's gesture or button area.
      value: SystemUiOverlayStyle(
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // A frosted capsule needs the page behind it, so the page only
            // dims there and turns solid below.
            colors: [
              page.withValues(alpha: 0),
              page.withValues(alpha: widget.blur ? 0.5 : 1),
              page,
            ],
            stops: [
              0,
              (_topMargin + (widget.blur ? _height : _height / 2)) / total,
              1,
            ],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              _sideMargin,
              _topMargin,
              _sideMargin,
              _bottomMargin,
            ),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: ClipRRect(borderRadius: radius, child: capsule),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, double width) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final count = widget.destinations.length;
    final selected = widget.selectedIndex.clamp(0, count - 1);
    final style = theme.textTheme.labelLarge!.copyWith(
      fontWeight: FontWeight.w600,
    );
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: _maxLabelScale);

    // A label shows whole or not at all: where the pill cannot hold it, the
    // icon stands alone and the name stays in the tooltip and semantics.
    const bare = _iconSize + 2 * _pillPadding;
    final widest = width - (count - 1) * math.min(_minSlot, width / count);
    final labels = <double>[];
    for (final d in widget.destinations) {
      final painter = TextPainter(
        text: TextSpan(text: d.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final label = painter.width.ceilToDouble();
      painter.dispose();
      labels.add(label <= widest - bare - _labelGap ? label : 0);
    }
    final pills = [
      for (final label in labels)
        math.min(widest, label > 0 ? bare + _labelGap + label : bare),
    ];

    double restFor(double taken) =>
        count > 1 ? (width - taken) / (count - 1) : 0;

    // Where the pill rests once the move ends.
    final restStart = selected * restFor(pills[selected]);
    final target = (restStart / width, (restStart + pills[selected]) / width);

    return AnimatedBuilder(
      animation: _move,
      builder: (context, _) {
        final settled = _move.value == 1 || _fromWeights.length != count;
        final lead = settled ? 1.0 : _leadCurve.transform(_move.value);
        final trail = settled ? 1.0 : _trailCurve.transform(_move.value);
        _weights = [
          for (var i = 0; i < count; i++)
            lerpDouble(
              settled ? 0 : _fromWeights[i],
              i == selected ? 1 : 0,
              lead.clamp(0.0, 1.0),
            )!,
        ];
        final forward = target.$1 + target.$2 > _fromPill.$1 + _fromPill.$2;
        _pill = settled
            ? target
            : (
                lerpDouble(_fromPill.$1, target.$1, forward ? trail : lead)!,
                lerpDouble(_fromPill.$2, target.$2, forward ? lead : trail)!,
              );

        var taken = 0.0;
        for (var i = 0; i < count; i++) {
          taken += _weights[i] * pills[i];
        }
        // The tabs not taking the pill share what is left of the row.
        final others = count - _weights.fold(0.0, (sum, w) => sum + w);
        final rest = others > 0 ? (width - taken) / others : 0.0;

        final pillStart = (_pill.$1 * width).clamp(0.0, width);
        final pillEnd = (_pill.$2 * width).clamp(pillStart, width);
        var start = 0.0;
        final items = <Widget>[];
        for (var i = 0; i < count; i++) {
          final weight = _weights[i];
          final slot = math.max(0.0, weight * pills[i] + (1 - weight) * rest);
          items.add(
            PositionedDirectional(
              key: ValueKey(i),
              start: start,
              width: slot,
              top: 0,
              bottom: 0,
              child: _NavItem(
                destination: widget.destinations[i],
                selected: i == selected,
                weight: weight,
                labelWidth: labels[i],
                style: style,
                scaler: scaler,
                restColor: scheme.onSurfaceVariant,
                selectedColor: scheme.onSecondaryContainer,
                onTap: () => widget.onSelected(i),
              ),
            ),
          );
          start += slot;
        }

        return Stack(
          children: [
            PositionedDirectional(
              key: const ValueKey('pill'),
              start: pillStart,
              width: pillEnd - pillStart,
              top: (_height - _pillHeight) / 2,
              height: _pillHeight,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: scheme.secondaryContainer,
                ),
              ),
            ),
            ...items,
          ],
        );
      },
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    required this.weight,
    required this.labelWidth,
    required this.style,
    required this.scaler,
    required this.restColor,
    required this.selectedColor,
    required this.onTap,
  });

  final NavDestination destination;
  final bool selected;

  /// How far the selection has reached this tab, 0 to 1.
  final double weight;

  /// Width of the whole label, or 0 when it does not fit.
  final double labelWidth;
  final TextStyle style;
  final TextScaler scaler;
  final Color restColor;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  /// Focused by keyboard, so the ring shows.
  bool _focusRing = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.destination;
    final color = Color.lerp(
      widget.restColor,
      widget.selectedColor,
      widget.weight,
    )!;
    final reveal = widget.labelWidth * widget.weight;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: widget.selected,
        label: d.label,
        child: Tooltip(
          message: d.label,
          excludeFromSemantics: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: (_height - _pillHeight) / 2,
            ),
            child: InkWell(
              onTap: widget.onTap,
              customBorder: const StadiumBorder(),
              onFocusChange: (focused) => setState(
                () => _focusRing =
                    focused &&
                    FocusManager.instance.highlightMode ==
                        FocusHighlightMode.traditional,
              ),
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: StadiumBorder(
                    side: _focusRing
                        ? BorderSide(
                            color: Theme.of(context).colorScheme.secondary,
                            width: 3,
                          )
                        : BorderSide.none,
                  ),
                ),
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconTheme.merge(
                        data: IconThemeData(size: _iconSize, color: color),
                        // Keyed so the selected icon's animation plays anew.
                        child: KeyedSubtree(
                          key: ValueKey(widget.selected),
                          child: widget.selected ? d.selectedIcon : AdaptiveIcon(d.icon),
                        ),
                      ),
                      if (reveal > 0) ...[
                        SizedBox(width: _labelGap * widget.weight),
                        // Laid out whole and uncovered as the pill arrives.
                        SizedBox(
                          width: reveal,
                          child: ClipRect(
                            child: OverflowBox(
                              alignment: AlignmentDirectional.centerStart,
                              minWidth: widget.labelWidth,
                              maxWidth: widget.labelWidth,
                              child: Opacity(
                                opacity: widget.weight,
                                child: Text(
                                  d.label,
                                  maxLines: 1,
                                  softWrap: false,
                                  textScaler: widget.scaler,
                                  style: widget.style.copyWith(color: color),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
