import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/app_image_cache.dart';
import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/content_dialog.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/widgets/app_choice_chip.dart';
import '../domain/guide_entry.dart';
import 'echo_labels.dart';

/// The facets a guide list is narrowed by. Empty sets mean "any".
class GuideFilter {
  final elements = <GuideFacet>{};
  final weapons = <GuideFacet>{};
  final sonatas = <GuideFacet>{};
  final rarities = <int>{};

  /// Echoes only: the sonata effects of the newest first (the default) or the
  /// oldest first. A sort, not a filter, so it is not counted or cleared.
  bool newestFirst = true;

  int get count =>
      elements.length + weapons.length + sonatas.length + rarities.length;

  void clear() {
    elements.clear();
    weapons.clear();
    sonatas.clear();
    rarities.clear();
  }

  bool matches(GuideEntry e) =>
      (elements.isEmpty ||
          (e.element != null && elements.contains(e.element))) &&
      (weapons.isEmpty || (e.weapon != null && weapons.contains(e.weapon))) &&
      (sonatas.isEmpty || e.sets.any(sonatas.contains)) &&
      (rarities.isEmpty || rarities.contains(e.rarity));
}

/// Opens the filter sheet. Choices apply to [filter] right away and
/// [onChanged] lets the grid behind the sheet follow.
Future<void> showGuideFilterSheet(
  BuildContext context, {
  required GuideKind kind,
  required List<GuideEntry> entries,
  required GuideFilter filter,
  required VoidCallback onChanged,
}) => showAdaptiveSheet(
  context,
  (_) => _FilterBody(
    kind: kind,
    entries: entries,
    filter: filter,
    onChanged: onChanged,
  ),
);

List<GuideFacet> _facets(
  List<GuideEntry> entries,
  Iterable<GuideFacet> Function(GuideEntry) pick,
) {
  final byName = {
    for (final e in entries)
      for (final f in pick(e)) f.name: f,
  };
  return byName.values.toList()..sort((a, b) => a.name.compareTo(b.name));
}

class _FilterBody extends StatefulWidget {
  const _FilterBody({
    required this.kind,
    required this.entries,
    required this.filter,
    required this.onChanged,
  });

  final GuideKind kind;
  final List<GuideEntry> entries;
  final GuideFilter filter;
  final VoidCallback onChanged;

  @override
  State<_FilterBody> createState() => _FilterBodyState();
}

class _FilterBodyState extends State<_FilterBody> {
  void _toggle<T>(Set<T> set, T value) {
    setState(() => set.contains(value) ? set.remove(value) : set.add(value));
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final filter = widget.filter;
    final kind = widget.kind;
    final entries = widget.entries;

    final rarities = ({for (final e in entries) e.rarity}.toList()
      ..sort((a, b) => b.compareTo(a)));

    Widget section(String title, List<Widget> chips) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(title, style: theme.textTheme.titleSmall),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: chips),
        ],
      ),
    );

    Widget facetChip(Set<GuideFacet> set, GuideFacet f) => AppChoiceChip(
      label: f.name,
      leadingBuilder: f.iconUrl == null ? null : (_) => _FacetIcon(f.iconUrl!),
      selected: set.contains(f),
      onSelected: () => _toggle(set, f),
    );

    final elements = _facets(entries, (e) => [?e.element]);
    final weapons = _facets(entries, (e) => [?e.weapon]);
    final sonatas = _facets(entries, (e) => e.sets);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(t.guide.filter, style: theme.textTheme.titleLarge),
              ),
              IconButton(
                tooltip: t.guide.reset,
                icon: const AdaptiveIcon(Icons.refresh),
                onPressed: filter.count == 0
                    ? null
                    : () {
                        setState(filter.clear);
                        widget.onChanged();
                      },
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (kind == GuideKind.echo)
            section(t.guide.sort, [
              AppChoiceChip(
                label: t.guide.newestFirst,
                selected: filter.newestFirst,
                onSelected: () {
                  setState(() => filter.newestFirst = true);
                  widget.onChanged();
                },
              ),
              AppChoiceChip(
                label: t.guide.oldestFirst,
                selected: !filter.newestFirst,
                onSelected: () {
                  setState(() => filter.newestFirst = false);
                  widget.onChanged();
                },
              ),
            ]),
          if (kind != GuideKind.weapon && elements.isNotEmpty)
            section(t.guide.element, [
              for (final f in elements) facetChip(filter.elements, f),
            ]),
          if (kind != GuideKind.echo && weapons.isNotEmpty)
            section(t.guide.weapon, [
              for (final f in weapons) facetChip(filter.weapons, f),
            ]),
          if (kind == GuideKind.echo && sonatas.isNotEmpty)
            section(t.guide.sonata, [
              for (final f in sonatas) facetChip(filter.sonatas, f),
            ]),
          section(kind == GuideKind.echo ? t.guide.kClass : t.guide.rarity, [
            for (final r in rarities)
              AppChoiceChip(
                label: kind == GuideKind.echo
                    ? '${echoClassLabel(t, r)} · ${t.guide.cost(n: echoCost(r))}'
                    : '$r',
                trailing: kind == GuideKind.echo
                    ? null
                    : AdaptiveIcon(
                        Icons.star,
                        size: 18,
                        color: rarityColor(theme.colorScheme, r),
                      ),
                selected: filter.rarities.contains(r),
                onSelected: () => _toggle(filter.rarities, r),
              ),
          ]),
        ],
      ),
    );
  }
}

/// A game icon (an element, a weapon class or a sonata effect). Game icons are
/// drawn light, so a dark disc keeps them readable on any theme.
class _FacetIcon extends StatelessWidget {
  const _FacetIcon(this.url);

  final String url;

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    padding: const EdgeInsets.all(3),
    decoration: const BoxDecoration(
      color: Colors.black54,
      shape: BoxShape.circle,
    ),
    child: CachedNetworkImage(
      cacheManager: AppImageCache.instance,
      imageRenderMethodForWeb: .HttpGet,
      imageUrl: url,
      memCacheWidth: 64,
      fadeInDuration: Duration.zero,
      errorWidget: (_, _, _) => const SizedBox.shrink(),
    ),
  );
}
