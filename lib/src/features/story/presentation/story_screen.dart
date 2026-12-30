import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/app_image_cache.dart';
import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/window_size.dart';
import '../../../shared/routing/app_routes.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/widgets/app_choice_chip.dart';
import '../../../shared/widgets/app_sliver_header.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/error_card.dart';
import '../../../shared/widgets/load_fade.dart';
import '../../../shared/widgets/settings_group.dart';
import '../../settings/settings_providers.dart';
import '../domain/story_models.dart';
import '../story_providers.dart';

/// The story archive: every story of the game, by category and chapter, read
/// from encore.moe. Tapping one opens it as a conversation.
class StoryScreen extends ConsumerStatefulWidget {
  const StoryScreen({super.key});

  @override
  ConsumerState<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends ConsumerState<StoryScreen> {
  String? _typeId;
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
    final provider = storyIndexProvider(lang);
    final index = ref.watch(provider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          AppSliverHeader(
            title: t.story.title,
            showBack: context.windowSize == WindowSize.compact,
            actions: [
              IconButton(
                tooltip: t.story.search,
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
                    hint: t.story.search,
                    onChanged: (v) => _query.value = v,
                  ),
                ),
              ),
            ),
          SliverLoadFade(
            loading: !index.hasValue && !index.hasError,
            slivers: index.when(
              loading: () => [
                const SliverFillBody(child: DelayedLoadingIndicator()),
              ],
              error: (_, _) => [
                SliverAdaptivePadding(
                  sliver: SliverToBoxAdapter(
                    child: ErrorCard(
                      message: t.story.error,
                      retryLabel: t.import.retry,
                      onRetry: () => ref.invalidate(provider),
                    ),
                  ),
                ),
              ],
              data: (types) => _content(context, types),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, List<StoryType> types) {
    final t = context.t;
    if (types.isEmpty) {
      return [SliverFillBody(child: Center(child: Text(t.story.empty)))];
    }
    final type = types.where((e) => e.id == _typeId).firstOrNull ?? types.first;
    return [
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
                  for (final (i, e) in types.indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    AppChoiceChip(
                      glass: true,
                      label: e.name,
                      selected: e.id == type.id,
                      onSelected: () => setState(() => _typeId = e.id),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      SliverAdaptivePadding(
        clearBottomInset: false,
        bottom: 12,
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              AdaptiveIcon(
                Icons.visibility_off_outlined,
                size: 18,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.story.spoilers,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ValueListenableBuilder<String>(
        valueListenable: _query,
        builder: (context, query, _) {
          final q = query.trim().toLowerCase();
          final groups = [
            for (final g in type.groups)
              if (_matching(g, q) case final shown
                  when shown.entries.isNotEmpty)
                shown,
          ];
          if (groups.isEmpty) {
            return SliverFillBody(
              child: Center(child: Text(t.story.noResults)),
            );
          }
          return SliverAdaptivePadding(
            sliver: SliverMainAxisGroup(
              slivers: [
                for (final (i, g) in groups.indexed)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: i == groups.length - 1 ? 0 : 8,
                      ),
                      child: _GroupSection(group: g),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    ];
  }

  StoryGroup _matching(StoryGroup g, String q) => q.isEmpty
      ? g
      : StoryGroup(
          name: g.name,
          entries: [
            for (final e in g.entries)
              if (e.name.toLowerCase().contains(q) ||
                  g.name.toLowerCase().contains(q))
                e,
          ],
        );
}

/// One chapter: its name over the stories it holds, on a grouped surface.
class _GroupSection extends StatelessWidget {
  const _GroupSection({required this.group});

  final StoryGroup group;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (group.name.isNotEmpty) SettingsSectionHeader(title: group.name),
      SettingsGroup(
        children: [
          for (final (i, e) in group.entries.indexed)
            SettingsItem(
              leading: _Thumb(url: e.imageUrl),
              title: e.name,
              subtitle: e.summary,
              showDivider: i < group.entries.length - 1,
              trailing: const AdaptiveIcon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.storyRead(e.id)),
            ),
        ],
      ),
    ],
  );
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = AdaptiveIcon(
      Icons.auto_stories_outlined,
      color: scheme.primary,
    );
    if (url == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 40,
        height: 28,
        child: CachedNetworkImage(
          imageUrl: url!,
          cacheManager: AppImageCache.instance,
          imageRenderMethodForWeb: .HttpGet,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => fallback,
          placeholder: (_, _) => const SizedBox.shrink(),
        ),
      ),
    );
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
