import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/window_size.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/widgets/app_sliver_header.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_card.dart';
import '../../../shared/widgets/load_fade.dart';
import '../../challenges/presentation/challenge_markup.dart';
import '../../settings/settings_providers.dart';
import '../domain/story_models.dart';
import '../story_providers.dart';

/// One story as a conversation: section titles, then each line with its
/// speaker, and the replies the player could choose.
class StoryReaderScreen extends ConsumerWidget {
  const StoryReaderScreen({super.key, required this.id});

  final int id;

  static const _maxWidth = 720.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final lang =
        ref.watch(dataLanguageProvider) ??
        LocaleSettings.currentLocale.languageTag;
    final provider = storyDetailProvider(id, lang);
    final story = ref.watch(provider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          AppSliverHeader(title: story.value?.name ?? '', showBack: true),
          SliverLoadFade(
            loading: !story.hasValue && !story.hasError,
            slivers: story.when(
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
              data: (data) => data == null || data.lineCount == 0
                  ? [
                      SliverFillBody(
                        child: EmptyState(
                          icon: Icons.inbox_outlined,
                          title: t.story.notFound,
                        ),
                      ),
                    ]
                  : [_body(context, data)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, StoryDetail story) {
    // Flattened so a long story builds only the lines on screen.
    final items = <_Item>[];
    final description = story.description;
    if (description != null) items.add(_Item.note(description));
    for (final s in story.sections) {
      if (s.title != null) items.add(_Item.title(s.title!));
      String? previous;
      for (final l in s.lines) {
        items.add(_Item.line(l, showSpeaker: l.speaker != previous));
        previous = l.speaker;
      }
    }
    return SliverAdaptivePadding(
      sliver: SliverList.builder(
        itemCount: items.length,
        itemBuilder: (context, i) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _ItemView(items[i]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Item {
  const _Item.note(this.text) : line = null, title = null, showSpeaker = false;
  const _Item.title(this.title) : line = null, text = null, showSpeaker = false;
  const _Item.line(this.line, {required this.showSpeaker})
    : text = null,
      title = null;

  final String? text;
  final String? title;
  final StoryLine? line;
  final bool showSpeaker;
}

class _ItemView extends StatelessWidget {
  const _ItemView(this.item);

  final _Item item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final body = theme.textTheme.bodyLarge;

    final note = item.text;
    if (note != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: MarkupText(
          note,
          style: body?.copyWith(
            color: scheme.onSurfaceVariant,
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }
    final title = item.title;
    if (title != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 8),
        child: Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    final line = item.line!;
    final speaker = line.speaker;
    return Padding(
      padding: EdgeInsets.only(top: item.showSpeaker ? 12 : 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.showSpeaker && speaker != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                speaker,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          MarkupText(
            line.text,
            style: line.outline
                ? body?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  )
                : body,
          ),
          for (final option in line.options)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3, right: 8),
                    child: AdaptiveIcon(
                      Icons.subdirectory_arrow_right,
                      size: 16,
                      color: scheme.primary,
                    ),
                  ),
                  Expanded(
                    child: MarkupText(
                      option,
                      style: body?.copyWith(color: scheme.primary),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
