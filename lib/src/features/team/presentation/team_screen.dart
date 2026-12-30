import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/app_image_cache.dart';
import '../../../data/providers.dart';
import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/layout/app_dialog_route.dart';
import '../../../shared/layout/content_dialog.dart';
import '../../../shared/layout/window_size.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_motion.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/theme/mornye_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_choice_chip.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_loading_indicator.dart';
import '../../../shared/widgets/app_sliver_header.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/emphasized_text.dart';
import '../../../shared/widgets/error_card.dart';
import '../../../shared/widgets/glass_menu.dart';
import '../../guide/domain/guide_entry.dart';
import '../../guide/guide_providers.dart';
import '../../guide/presentation/echo_labels.dart';
import '../../guide/presentation/guide_card.dart';
import '../../guide/presentation/guide_filter_sheet.dart';
import '../../info/domain/item_info.dart';
import '../../settings/settings_providers.dart';
import '../domain/team_models.dart';
import '../team_providers.dart';

/// Skill types whose text tells what a resonator gives the next one in.
const _handoverTypes = ['Outro Skill', 'Intro Skill'];

/// Opens [builder] in an adaptive sheet (a dialog on wide windows) and returns
/// what it handed to its `pick` callback (null when it was dismissed).
Future<T?> _choose<T>(
  BuildContext context,
  Widget Function(void Function(T value) pick) builder,
) async {
  T? result;
  await showAdaptiveSheet(
    context,
    (sheet) => builder((value) {
      result = value;
      Navigator.of(sheet).pop();
    }),
  );
  return result;
}

enum _TeamAction { rename, duplicate, earlier, later, clear, delete }

/// Runs a menu action on the open team.
Future<void> _run(
  BuildContext context,
  WidgetRef ref,
  _TeamAction action,
  TeamBook book,
  String name,
) async {
  final t = context.t;
  final notifier = ref.read(teamBookControllerProvider.notifier);
  switch (action) {
    case _TeamAction.rename:
      final next = await showAppDialog<String>(
        context: context,
        builder: (context) => _NameDialog(initial: book.current.name),
      );
      if (next != null) await notifier.rename(next);
    case _TeamAction.duplicate:
      await notifier.duplicate(
        book.current.name == null
            ? null
            : t.team.copyOf(name: book.current.name!),
      );
    case _TeamAction.earlier:
      await notifier.move(-1);
    case _TeamAction.later:
      await notifier.move(1);
    case _TeamAction.clear:
      final ok = await showConfirmDialog(
        context,
        title: t.team.clear,
        body: t.team.clearConfirm,
        confirmLabel: t.team.clear,
        cancelLabel: t.team.cancel,
      );
      if (ok) await notifier.clearAll();
    case _TeamAction.delete:
      final ok = await showConfirmDialog(
        context,
        title: t.team.deleteTeam,
        body: t.team.deleteConfirm(name: name),
        confirmLabel: t.team.deleteTeam,
        cancelLabel: t.team.cancel,
      );
      if (ok) await notifier.removeTeam();
  }
}

/// Owns its controller so it is disposed with the dialog's own lifecycle.
class _NameDialog extends StatefulWidget {
  const _NameDialog({this.initial});

  final String? initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AppAlertDialog(
      title: Text(t.team.rename),
      content: AppTextField(
        controller: _controller,
        autofocus: true,
        label: t.team.name,
        textInputAction: TextInputAction.done,
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.team.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(t.team.save),
        ),
      ],
    );
  }
}

/// Plans a team of three: pick the resonators with their weapon, main echo and
/// sonata sets, and read the outro and intro buffs, the weapon passive, the
/// echo skill and the set effects. The text comes straight from encore.moe;
/// nothing is calculated.
class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    final lang =
        ref.watch(dataLanguageProvider) ??
        LocaleSettings.currentLocale.languageTag;
    final book = ref.watch(teamBookControllerProvider);
    final plan = book.current.plan;
    String nameOf(int i) =>
        book.presets[i].name ?? t.team.defaultName(n: i + 1);
    final entries = ref.watch(guideEntriesProvider(GuideKind.resonator, lang));
    final hasMembers = plan.slots.any((m) => m != null);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          AppSliverHeader(
            title: t.team.title,
            showBack: context.windowSize == WindowSize.compact,
            actions: [
              PopupMenuButton<String>(
                tooltip: t.team.menu,
                icon: const AdaptiveIcon(Icons.more_vert),
                popUpAnimationStyle: AppMotion.surfaceEntrance(context),
                onSelected: (name) => _run(
                  context,
                  ref,
                  _TeamAction.values.byName(name),
                  book,
                  nameOf(book.active),
                ),
                itemBuilder: (context) {
                  final actions = [
                    (_TeamAction.rename, t.team.rename, true),
                    (_TeamAction.duplicate, t.team.duplicate, book.canAdd),
                    (_TeamAction.earlier, t.team.moveEarlier, book.active > 0),
                    (
                      _TeamAction.later,
                      t.team.moveLater,
                      book.active < book.presets.length - 1,
                    ),
                    (_TeamAction.clear, t.team.clear, hasMembers),
                    (_TeamAction.delete, t.team.deleteTeam, true),
                  ];
                  // Mornye draws the whole menu as one glass panel, and its
                  // popup surface is transparent, so rows that cannot apply
                  // are left out rather than greyed.
                  if (context.isMornye) {
                    return [
                      GlassMenu(
                        children: [
                          for (final (action, label, enabled) in actions)
                            if (enabled)
                              GlassMenuItem(
                                value: action.name,
                                child: Text(label),
                              ),
                        ],
                      ),
                    ];
                  }
                  return [
                    for (final (action, label, enabled) in actions)
                      PopupMenuItem<String>(
                        value: action.name,
                        enabled: enabled,
                        child: Text(label),
                      ),
                  ];
                },
              ),
            ],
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
                      for (final i in List.generate(
                        book.presets.length,
                        (i) => i,
                      )) ...[
                        if (i > 0) const SizedBox(width: 8),
                        // Holding a chip renames that team.
                        GestureDetector(
                          onLongPress: () async {
                            final notifier = ref.read(
                              teamBookControllerProvider.notifier,
                            );
                            await notifier.openTeam(i);
                            if (!context.mounted) return;
                            await _run(
                              context,
                              ref,
                              _TeamAction.rename,
                              ref.read(teamBookControllerProvider),
                              nameOf(i),
                            );
                          },
                          child: AppChoiceChip(
                            glass: true,
                            label: nameOf(i),
                            selected: i == book.active,
                            onSelected: () => ref
                                .read(teamBookControllerProvider.notifier)
                                .openTeam(i),
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      if (book.canAdd)
                        AppChoiceChip(
                          glass: true,
                          icon: Icons.add,
                          label: t.team.add,
                          selected: false,
                          onSelected: () => ref
                              .read(teamBookControllerProvider.notifier)
                              .addTeam(),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ...entries.when(
            loading: () => [
              const SliverFillBody(child: Center(child: AppLoadingIndicator())),
            ],
            error: (_, _) => [
              SliverAdaptivePadding(
                sliver: SliverToBoxAdapter(
                  child: ErrorCard(
                    message: t.team.error,
                    retryLabel: t.import.retry,
                    onRetry: () => ref.invalidate(
                      guideEntriesProvider(GuideKind.resonator, lang),
                    ),
                  ),
                ),
              ),
            ],
            data: (roster) => [
              SliverAdaptivePadding(
                bottom: 8,
                sliver: SliverToBoxAdapter(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < teamSize; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: _SlotColumn(
                            index: i,
                            lang: lang,
                            member: plan.slots[i],
                            roster: roster,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SliverAdaptivePadding(
                sliver: SliverList.separated(
                  itemCount: teamSize + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    if (i == teamSize) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          t.team.note,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      );
                    }
                    final m = plan.slots[i];
                    if (m == null) return const SizedBox.shrink();
                    return _DetailCard(
                      slot: i,
                      member: m,
                      lang: lang,
                      entry: roster
                          .where((e) => e.id == m.resonatorId)
                          .firstOrNull,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One slot: the resonator's portrait card over small tiles for its weapon,
/// main echo and sonata sets.
class _SlotColumn extends ConsumerWidget {
  const _SlotColumn({
    required this.index,
    required this.lang,
    required this.member,
    required this.roster,
  });

  final int index;
  final String lang;
  final TeamMember? member;
  final List<GuideEntry> roster;

  Future<void> _pickResonator(BuildContext context, WidgetRef ref) async {
    final plan = ref.read(activeTeamPlanProvider);
    final picked = await _choose<int>(
      context,
      (pick) => _EntryPicker(
        kind: GuideKind.resonator,
        title: context.t.team.pickResonator,
        entries: roster,
        taken: {
          for (final m in plan.slots)
            if (m != null && m.resonatorId != member?.resonatorId)
              m.resonatorId,
        },
        onPick: pick,
      ),
    );
    if (picked != null) {
      await ref
          .read(teamBookControllerProvider.notifier)
          .setResonator(index, picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    final m = member;
    final entry = m == null
        ? null
        : roster.where((e) => e.id == m.resonatorId).firstOrNull;
    final notifier = ref.read(teamBookControllerProvider.notifier);
    final weapons = ref.watch(guideEntriesProvider(GuideKind.weapon, lang));
    final echoes = ref.watch(guideEntriesProvider(GuideKind.echo, lang));
    final options = ref.watch(teamSetOptionsProvider(lang));

    Widget portrait() {
      if (m == null) {
        return Material(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(context.tokens.radiusCard),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _pickResonator(context, ref),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AdaptiveIcon(Icons.add, size: 32, color: scheme.primary),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    t.team.addResonator,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          if (entry != null)
            GuideCard(entry: entry, onTap: () => _pickResonator(context, ref))
          else
            Material(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(context.tokens.radiusCard),
              child: InkWell(
                onTap: () => _pickResonator(context, ref),
                child: Center(child: Text('#${m.resonatorId}')),
              ),
            ),
          Positioned(
            top: 2,
            left: 2,
            child: IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: t.team.remove,
              style: IconButton.styleFrom(backgroundColor: Colors.black54),
              icon: const AdaptiveIcon(
                Icons.close,
                size: 16,
                color: Colors.white,
              ),
              onPressed: () => notifier.clearSlot(index),
            ),
          ),
        ],
      );
    }

    Future<void> pickWeapon() async {
      final all = weapons.value;
      if (all == null || m == null) return;
      final type = entry?.weapon;
      final picked = await _choose<int>(
        context,
        (pick) => _EntryPicker(
          kind: GuideKind.weapon,
          title: t.team.pickWeapon,
          entries: [
            for (final w in all)
              if (type == null || w.weapon == type) w,
          ],
          onPick: pick,
        ),
      );
      if (picked != null) await notifier.setWeapon(index, picked);
    }

    Future<void> pickEcho() async {
      final all = echoes.value;
      if (all == null || m == null) return;
      final picked = await _choose<int>(
        context,
        (pick) => _EntryPicker(
          kind: GuideKind.echo,
          title: t.team.pickEcho,
          entries: all,
          onPick: pick,
        ),
      );
      if (picked != null) await notifier.setMainEcho(index, picked);
    }

    final weapon = m?.weaponId == null
        ? null
        : weapons.value?.where((e) => e.id == m!.weaponId).firstOrNull;
    final echo = m?.mainEchoId == null
        ? null
        : echoes.value?.where((e) => e.id == m!.mainEchoId).firstOrNull;
    final byId = {
      for (final o in options.value ?? const <TeamSetOption>[])
        o.sonata.id!: o.sonata,
    };

    return Column(
      children: [
        AspectRatio(aspectRatio: 0.72, child: portrait()),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _IconTile(
                label: t.team.weapon,
                entry: weapon,
                filled: m?.weaponId != null,
                enabled: m != null,
                onTap: pickWeapon,
                onClear: m?.weaponId == null
                    ? null
                    : () => notifier.setWeapon(index, null),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _IconTile(
                label: t.team.mainEcho,
                entry: echo,
                echoTile: true,
                filled: m?.mainEchoId != null,
                enabled: m != null,
                onTap: pickEcho,
                onClear: m?.mainEchoId == null
                    ? null
                    : () => notifier.setMainEcho(index, null),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _SetsTile(
          label: t.team.sets,
          picks: m?.sets ?? const [],
          facets: byId,
          enabled: m != null,
          onTap: () => showAdaptiveSheet(
            context,
            (_) => _SetsSheet(index: index, lang: lang),
          ),
        ),
      ],
    );
  }
}

/// A small square tile showing a weapon or an echo icon, or a plus when empty.
class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.label,
    required this.entry,
    required this.filled,
    required this.enabled,
    required this.onTap,
    required this.onClear,
    this.echoTile = false,
  });

  final String label;
  final GuideEntry? entry;
  final bool filled;
  final bool enabled;
  final bool echoTile;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = entry == null
        ? scheme.outline
        : echoTile
        ? echoClassColor(scheme, entry!.rarity)
        : rarityColor(scheme, entry!.rarity);
    final url = entry?.iconUrl;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: AspectRatio(
        aspectRatio: 1,
        child: Tooltip(
          message: entry?.name ?? label,
          child: Material(
            color: filled
                ? color.withValues(alpha: 0.2)
                : scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onTap : null,
              onLongPress: onClear,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (filled && url != null)
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: CachedNetworkImage(
                        imageUrl: url,
                        cacheManager: AppImageCache.instance,
                        imageRenderMethodForWeb: .HttpGet,
                        fit: BoxFit.contain,
                        memCacheWidth: 160,
                        placeholder: (_, _) => const SizedBox.shrink(),
                        errorWidget: (_, _, _) => AdaptiveIcon(
                          Icons.image_not_supported_outlined,
                          color: color,
                        ),
                      ),
                    )
                  else if (filled)
                    Center(child: AdaptiveIcon(Icons.star, color: color))
                  else
                    Center(
                      child: AdaptiveIcon(Icons.add, color: scheme.primary),
                    ),
                  if (filled)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(height: 3, color: color),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bar under a slot that opens the sonata set editor: the set icons and
/// how the five pieces are split, or a plus when none is chosen.
class _SetsTile extends StatelessWidget {
  const _SetsTile({
    required this.label,
    required this.picks,
    required this.facets,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final List<TeamSetPick> picks;
  final Map<int, GuideFacet> facets;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: SizedBox(
            height: 40,
            child: picks.isEmpty
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AdaptiveIcon(Icons.add, size: 18, color: scheme.primary),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final p in picks)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _SetIcon(url: facets[p.setId]?.iconUrl),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _SetIcon extends StatelessWidget {
  const _SetIcon({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 20,
    height: 20,
    child: url == null
        ? const AdaptiveIcon(Icons.star, size: 16)
        : CachedNetworkImage(
            imageUrl: url!,
            cacheManager: AppImageCache.instance,
            imageRenderMethodForWeb: .HttpGet,
            memCacheWidth: 64,
            placeholder: (_, _) => const SizedBox.shrink(),
            errorWidget: (_, _, _) => const AdaptiveIcon(Icons.star, size: 16),
          ),
  );
}

/// Everything a member brings to the team as text: outro and intro buffs, the
/// weapon passive, the main echo's skill and the effects of the sets.
class _DetailCard extends ConsumerWidget {
  const _DetailCard({
    required this.slot,
    required this.member,
    required this.lang,
    required this.entry,
  });

  final int slot;
  final TeamMember member;
  final String lang;
  final GuideEntry? entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    final notifier = ref.read(teamBookControllerProvider.notifier);
    final info = ref.watch(
      itemInfoProvider(member.resonatorId, 'resonator', lang),
    );
    final skills = <ItemSkill>[
      for (final type in _handoverTypes)
        ...?info.value?.skills.where((s) => s.type == type),
    ];
    final weaponId = member.weaponId;
    final weapon = weaponId == null
        ? null
        : ref.watch(itemInfoProvider(weaponId, 'weapon', lang));
    final echoId = member.mainEchoId;
    final echo = echoId == null
        ? null
        : ref.watch(echoInfoProvider(echoId, lang));
    final options = ref.watch(teamSetOptionsProvider(lang));
    final byId = {
      for (final o in options.value ?? const <TeamSetOption>[]) o.sonata.id!: o,
    };

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entry?.name ?? '#${member.resonatorId}',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: scheme.primary),
          ),
          const SizedBox(height: 8),
          _Levels(
            labels: [for (var n = 0; n <= teamMaxSequence; n++) 'S$n'],
            selected: member.sequence,
            first: 0,
            onSelected: (n) => notifier.setSequence(slot, n),
          ),
          if (info.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: AppLoadingIndicator()),
            )
          else if (skills.isEmpty)
            _Note(t.team.noSkills)
          else
            for (final s in skills)
              _TextBlock(
                heading:
                    '${s.type == _handoverTypes.first ? t.team.outro : t.team.intro} · ${s.name}',
                body: s.description,
              ),
          // The chain nodes up to the chosen sequence.
          for (final (i, node) in [
            ...?info.value?.chain,
          ].take(member.sequence).indexed)
            _TextBlock(
              heading: 'S${i + 1} · ${node.name}',
              body: node.description,
            ),
          if (weapon?.value case final w?)
            if (w.effectName != null || w.effectDescription != null) ...[
              _TextBlock(
                heading: '${t.team.weapon} · ${w.name}',
                subheading: w.effectName,
                body: w.effectDescription == null
                    ? null
                    : weaponTextAtRank(w.effectDescription!, member.weaponRank),
              ),
              if (hasWeaponRanks(w.effectDescription))
                _Levels(
                  labels: [for (var n = 1; n <= teamMaxWeaponRank; n++) 'R$n'],
                  selected: member.weaponRank,
                  first: 1,
                  onSelected: (n) => notifier.setWeaponRank(slot, n),
                ),
            ],
          if (echo?.value case final e?)
            if (e.skill != null) ...[
              _TextBlock(
                heading: '${t.team.mainEcho} · ${e.name}',
                body: e.skillTextAt(member.echoLevel),
              ),
              if (e.skillLevels.length >= 2)
                _Levels(
                  labels: [
                    for (var n = 1; n <= e.skillLevels.length; n++) 'Lv.$n',
                  ],
                  selected: member.echoLevel,
                  first: 1,
                  onSelected: (n) => notifier.setEchoLevel(slot, n),
                ),
            ],
          for (final pick in member.sets)
            if (byId[pick.setId] case final option?)
              _SetEffects(option: option, pick: pick, lang: lang),
        ],
      ),
    );
  }
}

/// A row of small chips to pick a number (sequence, rank, skill level) that
/// starts at [first].
class _Levels extends StatelessWidget {
  const _Levels({
    required this.labels,
    required this.selected,
    required this.first,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final int first;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, label) in labels.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            AppChoiceChip(
              label: label,
              selected: first + i == selected,
              onSelected: () => onSelected(first + i),
            ),
          ],
        ],
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class _TextBlock extends StatelessWidget {
  const _TextBlock({required this.heading, this.subheading, this.body});

  final String heading;
  final String? subheading;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (subheading != null)
            Text(
              subheading!,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: scheme.primary),
            ),
          if (body != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: EmphasizedText(
                body!,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

/// The tiers of one chosen set; the ones the pieces do not reach are dimmed.
class _SetEffects extends ConsumerWidget {
  const _SetEffects({
    required this.option,
    required this.pick,
    required this.lang,
    this.header,
  });

  final TeamSetOption option;
  final TeamSetPick pick;
  final String lang;

  /// Shown beside the set name, for the editor's steppers.
  final Widget? header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    final name = option.sonata.name;
    final set = ref.watch(teamEchoSetProvider(option.echoId, lang, name)).value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$name · ${t.team.piece(n: pick.pieces)}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: header == null
                        ? scheme.onSurfaceVariant
                        : scheme.onSurface,
                  ),
                ),
              ),
              ?header,
            ],
          ),
          if (set != null)
            for (final (pieces, text) in set.effects)
              Opacity(
                opacity: pieces <= pick.pieces ? 1 : 0.4,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${t.team.piece(n: pieces)}  ',
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        ...emphasizeNumbers(text, color: scheme.onSurface),
                      ],
                    ),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// The sonata set editor of one slot: add sets and split the five pieces.
class _SetsSheet extends ConsumerWidget {
  const _SetsSheet({required this.index, required this.lang});

  final int index;
  final String lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final member = ref.watch(activeTeamPlanProvider).slots[index];
    if (member == null) return const SizedBox.shrink();
    final options = ref.watch(teamSetOptionsProvider(lang));
    final byId = {
      for (final o in options.value ?? const <TeamSetOption>[]) o.sonata.id!: o,
    };
    final notifier = ref.read(teamBookControllerProvider.notifier);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.team.sets,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Text(
                t.team.piecesLeft(n: member.freePieces),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final pick in member.sets)
            if (byId[pick.setId] case final option?)
              _SetEffects(
                option: option,
                pick: pick,
                lang: lang,
                header: _Stepper(
                  value: pick.pieces,
                  canLess: pick.pieces > 1,
                  canMore:
                      member.freePieces > 0 &&
                      pick.pieces <
                          _topTier(
                            ref
                                .watch(
                                  teamEchoSetProvider(
                                    option.echoId,
                                    lang,
                                    option.sonata.name,
                                  ),
                                )
                                .value,
                          ),
                  onLess: () =>
                      notifier.setSetPieces(index, pick.setId, pick.pieces - 1),
                  onMore: () =>
                      notifier.setSetPieces(index, pick.setId, pick.pieces + 1),
                  onRemove: () => notifier.removeSet(index, pick.setId),
                ),
              ),
          if (options.hasError)
            _Note(t.team.error)
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: member.freePieces < 1 || options.isLoading
                    ? null
                    : () async {
                        final picked = await _choose<int>(
                          context,
                          (pick) => _SetPicker(
                            onPick: pick,
                            options: options.value ?? const [],
                            taken: {for (final s in member.sets) s.setId},
                          ),
                        );
                        if (picked != null) {
                          // A new set starts at its first tier (a set with a
                          // single piece effect starts at 1), within what
                          // is left.
                          final option = byId[picked];
                          final set = option == null
                              ? null
                              : await ref.read(
                                  teamEchoSetProvider(
                                    option.echoId,
                                    lang,
                                    option.sonata.name,
                                  ).future,
                                );
                          final first = set == null || set.effects.isEmpty
                              ? 2
                              : set.effects.first.$1;
                          await notifier.setSetPieces(
                            index,
                            picked,
                            first < member.freePieces
                                ? first
                                : member.freePieces,
                          );
                        }
                      },
                icon: const AdaptiveIcon(Icons.add),
                label: Text(t.team.addSet),
              ),
            ),
        ],
      ),
    );
  }
}

/// The most pieces a set's effects ask for; a loaded-less set allows five.
int _topTier(EchoSet? set) {
  if (set == null || set.effects.isEmpty) return teamEchoPieces;
  return set.effects.map((e) => e.$1).reduce((a, b) => a > b ? a : b);
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.canLess,
    required this.canMore,
    required this.onLess,
    required this.onMore,
    required this.onRemove,
  });

  final int value;
  final bool canLess;
  final bool canMore;
  final VoidCallback onLess;
  final VoidCallback onMore;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: t.team.fewer,
          icon: const AdaptiveIcon(Icons.remove),
          onPressed: canLess ? onLess : null,
        ),
        SizedBox(
          width: 24,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: t.team.more,
          icon: const AdaptiveIcon(Icons.add),
          onPressed: canMore ? onMore : null,
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: t.team.remove,
          icon: const AdaptiveIcon(Icons.delete_outline),
          onPressed: onRemove,
        ),
      ],
    );
  }
}

/// A searchable grid of portrait cards: the picker for resonators, weapons
/// and echoes. [taken] entries are dimmed and cannot be chosen.
class _EntryPicker extends StatefulWidget {
  const _EntryPicker({
    required this.kind,
    required this.title,
    required this.entries,
    required this.onPick,
    this.taken = const {},
  });

  final GuideKind kind;
  final String title;
  final List<GuideEntry> entries;
  final Set<int> taken;
  final ValueChanged<int> onPick;

  @override
  State<_EntryPicker> createState() => _EntryPickerState();
}

class _EntryPickerState extends State<_EntryPicker> {
  String _query = '';
  final _filter = GuideFilter();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final q = _query.trim().toLowerCase();
    // Highest rarity first (5★ resonators and weapons, calamity echoes), and
    // A to Z within each rarity.
    final ordered =
        [
          for (final e in widget.entries)
            if (_filter.matches(e)) e,
        ]..sort((a, b) {
          final byRarity = b.rarity.compareTo(a.rarity);
          return byRarity != 0
              ? byRarity
              : a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
    final shown = [
      for (final e in ordered)
        if (q.isEmpty ||
            e.name.toLowerCase().contains(q) ||
            (e.element?.name.toLowerCase().contains(q) ?? false) ||
            e.sets.any((s) => s.name.toLowerCase().contains(q)))
          e,
    ];
    final height = (MediaQuery.sizeOf(context).height * 0.75).clamp(
      360.0,
      680.0,
    );
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Text(
              widget.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: AppTextField(
                    hint: t.team.search,
                    prefix: const AdaptiveIcon(Icons.search),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                IconButton(
                  tooltip: t.team.filter,
                  icon: Badge(
                    label: Text('${_filter.count}'),
                    isLabelVisible: _filter.count > 0,
                    child: const AdaptiveIcon(Icons.filter_list),
                  ),
                  onPressed: () => showGuideFilterSheet(
                    context,
                    kind: widget.kind,
                    entries: widget.entries,
                    filter: _filter,
                    onChanged: () => setState(() {}),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(child: Text(t.team.noResults))
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 130,
                          childAspectRatio: 0.72,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final e = shown[i];
                      final taken = widget.taken.contains(e.id);
                      return Opacity(
                        opacity: taken ? 0.35 : 1,
                        child: GuideCard(
                          entry: e,
                          onTap: taken ? () {} : () => widget.onPick(e.id),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SetPicker extends StatefulWidget {
  const _SetPicker({
    required this.onPick,
    required this.options,
    required this.taken,
  });

  final ValueChanged<int> onPick;
  final List<TeamSetOption> options;
  final Set<int> taken;

  @override
  State<_SetPicker> createState() => _SetPickerState();
}

class _SetPickerState extends State<_SetPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final o in widget.options)
        if (!widget.taken.contains(o.sonata.id) &&
            (q.isEmpty || o.sonata.name.toLowerCase().contains(q)))
          o,
    ];
    final height = (MediaQuery.sizeOf(context).height * 0.7).clamp(
      320.0,
      620.0,
    );
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Text(
              t.team.pickSet,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: AppTextField(
              hint: t.team.search,
              prefix: const AdaptiveIcon(Icons.search),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(child: Text(t.team.noResults))
                : ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final o = shown[i];
                      return ListTile(
                        leading: _SetIcon(url: o.sonata.iconUrl),
                        title: Text(o.sonata.name),
                        onTap: () => widget.onPick(o.sonata.id!),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
