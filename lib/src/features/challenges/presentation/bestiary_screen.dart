import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/window_size.dart';
import '../../../shared/routing/app_routes.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/widgets/app_choice_chip.dart';
import '../../../shared/widgets/app_sliver_header.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/error_card.dart';
import '../../../shared/widgets/load_fade.dart';
import '../../settings/settings_providers.dart';
import '../challenge_providers.dart';
import '../domain/challenge_models.dart';
import 'challenge_widgets.dart';

/// Every enemy of the game as tiles, filterable by class and element, with
/// search. Tapping a tile opens its stats and lore.
class BestiaryScreen extends ConsumerStatefulWidget {
  const BestiaryScreen({super.key});

  @override
  ConsumerState<BestiaryScreen> createState() => _BestiaryScreenState();
}

class _BestiaryScreenState extends ConsumerState<BestiaryScreen> {
  int? _rarity;
  String? _element;
  bool _searching = false;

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

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang =
        ref.watch(dataLanguageProvider) ??
        LocaleSettings.currentLocale.languageTag;
    final provider = monsterListProvider(lang);
    final monsters = ref.watch(provider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          AppSliverHeader(
            title: t.bestiary.title,
            showBack: context.windowSize == WindowSize.compact,
            actions: [
              IconButton(
                tooltip: t.bestiary.search,
                icon: AdaptiveIcon(_searching ? Icons.close : Icons.search),
                onPressed: _toggleSearch,
              ),
            ],
          ),
          if (_searching)
            SliverAdaptivePadding(
              clearBottomInset: false,
              sliver: SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: _SearchField(
                    hint: t.bestiary.search,
                    onChanged: (v) => _query.value = v,
                  ),
                ),
              ),
            ),
          SliverLoadFade(
            loading: !monsters.hasValue && !monsters.hasError,
            slivers: monsters.when(
              loading: () => [
                const SliverFillBody(child: DelayedLoadingIndicator()),
              ],
              error: (_, _) => [
                SliverAdaptivePadding(
                  sliver: SliverToBoxAdapter(
                    child: ErrorCard(
                      message: t.bestiary.error,
                      retryLabel: t.import.retry,
                      onRetry: () => ref.invalidate(provider),
                    ),
                  ),
                ),
              ],
              data: (all) => _content(context, all),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, List<ChallengeMonster> all) {
    final t = context.t;
    // Chip labels come from the data, which is already in the data language.
    final rarities = <int, String>{};
    final elements = <String>{};
    for (final m in all) {
      if (m.rarityId != null && m.rarity != null) {
        rarities.putIfAbsent(m.rarityId!, () => m.rarity!);
      }
      for (final e in m.elements) {
        elements.add(e.name);
      }
    }
    final rarityIds = rarities.keys.toList()..sort();

    Widget chips(List<Widget> children) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            c,
          ],
        ],
      ),
    );

    return [
      SliverAdaptivePadding(
        clearBottomInset: false,
        bottom: 12,
        sliver: SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                chips([
                  AppChoiceChip(
                    glass: true,
                    label: t.bestiary.all,
                    selected: _rarity == null,
                    onSelected: () => setState(() => _rarity = null),
                  ),
                  for (final id in rarityIds)
                    AppChoiceChip(
                      glass: true,
                      label: rarities[id]!,
                      selected: _rarity == id,
                      onSelected: () => setState(() => _rarity = id),
                    ),
                ]),
                const SizedBox(height: 8),
                chips([
                  AppChoiceChip(
                    glass: true,
                    label: t.bestiary.all,
                    selected: _element == null,
                    onSelected: () => setState(() => _element = null),
                  ),
                  for (final e in elements)
                    AppChoiceChip(
                      glass: true,
                      label: e,
                      selected: _element == e,
                      onSelected: () => setState(() => _element = e),
                    ),
                ]),
              ],
            ),
          ),
        ),
      ),
      ValueListenableBuilder<String>(
        valueListenable: _query,
        builder: (context, query, _) {
          final q = query.trim().toLowerCase();
          final shown = [
            for (final m in all)
              if ((_rarity == null || m.rarityId == _rarity) &&
                  (_element == null ||
                      m.elements.any((e) => e.name == _element)) &&
                  (q.isEmpty || m.name.toLowerCase().contains(q)))
                m,
          ];
          if (shown.isEmpty) {
            return SliverFillBody(
              child: Center(child: Text(t.bestiary.noResults)),
            );
          }
          return SliverAdaptivePadding(
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 100,
                mainAxisExtent: 130,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: shown.length,
              itemBuilder: (context, i) {
                final m = shown[i];
                return Align(
                  alignment: Alignment.topCenter,
                  child: MonsterTile(
                    monster: m,
                    onTap: () => context.push(
                      AppRoutes.bestiaryMonster(m.id!),
                      extra: m,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    ];
  }
}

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
    onSubmitted: (_) => FocusScope.of(context).unfocus(),
  );
}
