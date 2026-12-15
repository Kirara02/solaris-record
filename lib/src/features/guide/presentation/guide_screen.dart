import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/assets/assets.gen.dart';
import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/window_size.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/widgets/app_choice_chip.dart';
import '../../../shared/widgets/app_loading_indicator.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/error_card.dart';
import '../../../shared/widgets/settings_group.dart';
import '../../info/presentation/item_sections.dart';
import '../../settings/settings_providers.dart';
import '../domain/guide_entry.dart';
import '../guide_providers.dart';
import 'guide_card.dart';
import 'guide_filter_sheet.dart';

/// Lists every resonator, weapon and echo as portrait cards, with search and
/// a filter sheet. Tapping a card opens its detail screen.
class GuideScreen extends ConsumerStatefulWidget {
  const GuideScreen({super.key});

  @override
  ConsumerState<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends ConsumerState<GuideScreen> {
  GuideKind _kind = GuideKind.resonator;
  bool _searching = false;
  final _filter = GuideFilter();

  /// The search text. Typing only rebuilds the results (and never the field
  /// itself), so the field keeps its focus and the IME session between keys.
  final _query = ValueNotifier('');

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toggleSearch() => setState(() {
    _searching = !_searching;
    if (!_searching) _query.value = '';
  });

  void _setKind(GuideKind kind) => setState(() {
    _kind = kind;
    _filter.clear();
  });

  List<GuideEntry> _visible(List<GuideEntry> all, String query) {
    final q = query.trim().toLowerCase();
    final out = [
      for (final e in all)
        if ((q.isEmpty || e.name.toLowerCase().contains(q)) &&
            _filter.matches(e))
          e,
    ];
    // Highest rarity first, then by name.
    out.sort((a, b) {
      final byRarity = b.rarity.compareTo(a.rarity);
      return byRarity != 0 ? byRarity : a.name.compareTo(b.name);
    });
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    final lang =
        ref.watch(dataLanguageProvider) ??
        LocaleSettings.currentLocale.languageTag;
    final kind = _kind;
    final compact = context.windowSize == WindowSize.compact;
    final provider = guideEntriesProvider(kind, lang);
    final entries = ref.watch(provider);
    final inset = WindowSize.sideInset(
      MediaQuery.sizeOf(context).width - MediaQuery.paddingOf(context).left,
    );

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: scheme.surface,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            // The wide layout's sidebar already leads back.
            titleSpacing: compact ? 0 : inset + 8,
            leading: compact
                ? IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    icon: AdaptiveIcon(Icons.arrow_back, color: scheme.primary),
                    onPressed: () => context.pop(),
                  )
                : null,
            title: Text(t.guide.title),
            actionsPadding: EdgeInsets.only(right: inset),
            actions: [
              IconButton(
                tooltip: t.guide.search,
                icon: AdaptiveIcon(_searching ? Icons.close : Icons.search),
                onPressed: _toggleSearch,
              ),
              IconButton(
                tooltip: t.guide.filter,
                icon: Badge(
                  label: Text('${_filter.count}'),
                  isLabelVisible: _filter.count > 0,
                  child: const AdaptiveIcon(Icons.filter_list),
                ),
                onPressed: entries.value == null
                    ? null
                    : () => showGuideFilterSheet(
                        context,
                        kind: kind,
                        entries: entries.value!,
                        filter: _filter,
                        onChanged: () => setState(() {}),
                      ),
              ),
            ],
          ),
          // The field slides open and fades in, and folds away again.
          SliverAdaptivePadding(
            clearBottomInset: false,
            sliver: SliverToBoxAdapter(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => SizeTransition(
                  sizeFactor: animation,
                  alignment: Alignment.topCenter,
                  child: FadeTransition(opacity: animation, child: child),
                ),
                layoutBuilder: (current, previous) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [...previous, ?current],
                ),
                child: _searching
                    ? Padding(
                        key: const ValueKey('search'),
                        padding: const EdgeInsets.only(top: 4, bottom: 8),
                        child: _SearchField(
                          hint: t.guide.search,
                          onChanged: (v) => _query.value = v,
                        ),
                      )
                    : const SizedBox.shrink(key: ValueKey('closed')),
              ),
            ),
          ),
          SliverAdaptivePadding(
            clearBottomInset: false,
            bottom: 12,
            sliver: SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _kindChip(
                        Assets.images.guideResonator,
                        t.guide.resonators,
                        kind == GuideKind.resonator,
                        () => _setKind(GuideKind.resonator),
                      ),
                      const SizedBox(width: 8),
                      _kindChip(
                        Assets.images.guideWeapon,
                        t.guide.weapons,
                        kind == GuideKind.weapon,
                        () => _setKind(GuideKind.weapon),
                      ),
                      const SizedBox(width: 8),
                      _kindChip(
                        Assets.images.guideEcho,
                        t.guide.echoes,
                        kind == GuideKind.echo,
                        () => _setKind(GuideKind.echo),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ValueListenableBuilder<String>(
            valueListenable: _query,
            builder: (context, query, _) => SliverMainAxisGroup(
              slivers: entries.when(
                loading: () => [
                  const SliverFillBody(
                    child: Center(child: AppLoadingIndicator()),
                  ),
                ],
                error: (_, _) => [
                  SliverAdaptivePadding(
                    sliver: SliverToBoxAdapter(
                      child: ErrorCard(
                        message: t.guide.error,
                        retryLabel: t.import.retry,
                        onRetry: () => ref.invalidate(provider),
                      ),
                    ),
                  ),
                ],
                data: (all) {
                  final shown = _visible(all, query);
                  if (shown.isEmpty) {
                    return [
                      SliverFillBody(
                        child: Center(child: Text(t.guide.noResults)),
                      ),
                    ];
                  }
                  // Echoes are listed per sonata effect, like encore.moe.
                  if (kind == GuideKind.echo) {
                    final ordered = groupEchoesBySonata(
                      shown,
                      only: _filter.sonatas,
                    );
                    final groups = _filter.newestFirst
                        ? ordered.reversed.toList()
                        : ordered;
                    if (groups.isEmpty) {
                      return [
                        SliverFillBody(
                          child: Center(child: Text(t.guide.noResults)),
                        ),
                      ];
                    }
                    return [
                      for (final (i, g) in groups.indexed)
                        _GroupSection(
                          group: g,
                          count: t.guide.echoCount(n: g.entries.length),
                          last: i == groups.length - 1,
                        ),
                    ];
                  }
                  // Weapons are listed per type, in the game's order.
                  if (kind == GuideKind.weapon) {
                    final groups = groupWeaponsByType(shown);
                    return [
                      for (final (i, g) in groups.indexed)
                        _GroupSection(
                          group: g,
                          count: t.guide.weaponCount(n: g.entries.length),
                          last: i == groups.length - 1,
                        ),
                    ];
                  }
                  return [SliverAdaptivePadding(sliver: _guideGrid(shown))];
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

SliverGrid _guideGrid(List<GuideEntry> entries) => SliverGrid.builder(
  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 170,
    // Weapons and echoes are square art over a name strip, so shorter.
    childAspectRatio: entries.firstOrNull?.kind == GuideKind.resonator
        ? 0.72
        : 0.82,
    mainAxisSpacing: 10,
    crossAxisSpacing: 10,
  ),
  itemCount: entries.length,
  itemBuilder: (context, i) => GuideCard(entry: entries[i]),
);

/// One facet of the list (a sonata effect, a weapon type): its icon, name and
/// count over the entries that belong to it, on a grouped surface.
class _GroupSection extends StatelessWidget {
  const _GroupSection({
    required this.group,
    required this.count,
    required this.last,
  });

  final GuideGroup group;

  /// "12 echoes", "30 weapons".
  final String count;

  /// The last section clears the shell's bottom inset.
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SliverAdaptivePadding(
      bottom: 12,
      clearBottomInset: last,
      sliver: DecoratedSliver(
        decoration: groupDecoration(context),
        sliver: SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      GameIcon(group.facet.iconUrl, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: group.facet.name,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                            children: [
                              TextSpan(
                                text: '  ($count)',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _guideGrid(group.entries),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pill tab for a guide kind: filled with the primary colour when selected.

/// The search box. It owns its controller and focus node so the screen can
/// rebuild around it without disturbing typing.
class _SearchField extends StatefulWidget {
  const _SearchField({required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: _controller,
    autofocus: true,
    outlined: true,
    hint: widget.hint,
    prefix: const AdaptiveIcon(Icons.search),
    textInputAction: TextInputAction.search,
    onChanged: widget.onChanged,
    // The list already follows every key; submitting just closes the keyboard.
    onSubmitted: (_) => FocusScope.of(context).unfocus(),
  );
}

/// One kind of the guide as a page-level chip; the art is drawn white, so it
/// is tinted to the chip's text colour.
Widget _kindChip(
  AssetGenImage art,
  String label,
  bool selected,
  VoidCallback onTap,
) => AppChoiceChip(
  glass: true,
  label: label,
  selected: selected,
  onSelected: onTap,
  leadingBuilder: (color) => art.image(
    width: 20,
    height: 20,
    color: color,
    colorBlendMode: BlendMode.srcIn,
    filterQuality: FilterQuality.medium,
  ),
);
