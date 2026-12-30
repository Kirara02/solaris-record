import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/app_image_cache.dart';
import '../../../data/providers.dart';
import '../../../shared/i18n/gen/strings.g.dart';
import '../../../shared/i18n/number_format.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/theme/mornye_icons.dart';
import '../../../shared/widgets/emphasized_text.dart';
import '../../../shared/widgets/settings_group.dart';
import '../domain/item_info.dart';

/// Game icon on a dark disc: the art is drawn light, so the backing keeps it
/// readable in both themes.
class GameIcon extends StatelessWidget {
  const GameIcon(this.url, {super.key, this.size = 40});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.14),
    decoration: const BoxDecoration(
      color: Colors.black87,
      shape: BoxShape.circle,
    ),
    child: url == null
        ? null
        : CachedNetworkImage(
            cacheManager: AppImageCache.instance,
            imageRenderMethodForWeb: .HttpGet,
            imageUrl: url!,
            memCacheWidth: 128,
            fadeInDuration: Duration.zero,
            placeholder: (_, _) => const SizedBox.shrink(),
            errorWidget: (_, _, _) => const SizedBox.shrink(),
          ),
  );
}

/// A row with a game icon, a title and a description that folds to a few
/// lines until it is tapped.
class _DetailRow extends StatefulWidget {
  const _DetailRow({
    required this.title,
    this.overline,
    this.description,
    this.iconUrl,
    this.showDivider = true,
  });

  final String title;
  final String? overline;
  final String? description;
  final String? iconUrl;
  final bool showDivider;

  @override
  State<_DetailRow> createState() => _DetailRowState();
}

class _DetailRowState extends State<_DetailRow> {
  static const _foldedLines = 3;
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final description = widget.description;
    final long =
        description != null &&
        (description.length > 110 || description.contains('\n'));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          expanded: long ? _open : null,
          child: InkWell(
            onTap: long ? () => setState(() => _open = !_open) : null,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tokens.rowPaddingH,
                vertical: tokens.rowPaddingV,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GameIcon(widget.iconUrl),
                  SizedBox(width: tokens.rowIconGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.overline != null)
                          Text(
                            widget.overline!,
                            style: text.labelSmall?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                        Text(widget.title, style: text.bodyLarge),
                        if (description != null) ...[
                          const SizedBox(height: 2),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 180),
                            alignment: Alignment.topCenter,
                            child: EmphasizedText(
                              description,
                              maxLines: long && !_open ? _foldedLines : null,
                              overflow: long && !_open
                                  ? TextOverflow.ellipsis
                                  : null,
                              style: text.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (long) ...[
                    const SizedBox(width: 8),
                    AdaptiveIcon(
                      _open ? Icons.expand_less : Icons.expand_more,
                      size: tokens.rowChevronSize,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (widget.showDivider && !settingsRowsConnected(context))
          Divider(
            height: 1,
            indent: tokens.rowIconDividerIndent,
            endIndent: tokens.rowPaddingH,
            color: rowDividerColor(context),
          ),
      ],
    );
  }
}

/// Every skill with its icon, type and full description.
class ItemSkillsGroup extends StatelessWidget {
  const ItemSkillsGroup({super.key, required this.skills});

  final List<ItemSkill> skills;

  @override
  Widget build(BuildContext context) => SettingsGroup(
    connected: true,
    children: [
      for (final (i, s) in skills.indexed)
        _DetailRow(
          title: s.name,
          overline: s.type,
          description: s.description,
          iconUrl: s.iconUrl,
          showDivider: i != skills.length - 1,
        ),
    ],
  );
}

/// The resonance chain, S1 first; long descriptions fold until tapped.
class ItemChainGroup extends StatelessWidget {
  const ItemChainGroup({super.key, required this.chain});

  final List<ItemChainNode> chain;

  @override
  Widget build(BuildContext context) => SettingsGroup(
    connected: true,
    children: [
      for (final (i, n) in chain.indexed)
        _DetailRow(
          title: n.name,
          overline: 'S${i + 1}',
          description: n.description,
          iconUrl: n.iconUrl,
          showDivider: i != chain.length - 1,
        ),
    ],
  );
}

/// Material totals as titled groups of cards. Names come from the item list,
/// so they show once it loads.
class ItemMaterialsGroup extends ConsumerWidget {
  const ItemMaterialsGroup({
    super.key,
    required this.groups,
    required this.lang,
  });

  final List<(String, List<ItemMaterial>)> groups;
  final String lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(itemNamesProvider(lang)).value ?? const {};
    return SettingsGroup(
      connected: true,
      children: [
        for (final (title, materials) in groups)
          if (materials.isNotEmpty)
            _MaterialsRow(title: title, materials: materials, names: names),
      ],
    );
  }
}

class _MaterialsRow extends StatelessWidget {
  const _MaterialsRow({
    required this.title,
    required this.materials,
    required this.names,
  });

  final String title;
  final List<ItemMaterial> materials;
  final Map<int, String> names;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in materials)
                  _MaterialTile(material: m, name: names[m.id]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One material as a card: its icon on a dark tile, the count and the name
/// below, and the quality colour on the border and underline.
class _MaterialTile extends StatelessWidget {
  const _MaterialTile({required this.material, this.name});

  final ItemMaterial material;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = rarityColor(scheme, material.quality.clamp(1, 5));
    return Container(
      width: 92,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Colors.black.withValues(alpha: 0.35),
              border: Border(bottom: BorderSide(color: color, width: 2.5)),
            ),
            child: material.iconUrl == null
                ? null
                : CachedNetworkImage(
                    cacheManager: AppImageCache.instance,
                    imageRenderMethodForWeb: .HttpGet,
                    imageUrl: material.iconUrl!,
                    memCacheWidth: 160,
                    fadeInDuration: Duration.zero,
                    placeholder: (_, _) => const SizedBox.shrink(),
                    errorWidget: (_, _, _) => const SizedBox.shrink(),
                  ),
          ),
          const SizedBox(height: 6),
          Text(
            '${formatNumber(material.count)}×',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          if (name != null)
            Text(
              name!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.2,
              ),
            ),
        ],
      ),
    );
  }
}

/// Birthday, region, affiliation and the voice actor for [lang].
class ItemProfileGroup extends StatelessWidget {
  const ItemProfileGroup({
    super.key,
    required this.profile,
    required this.lang,
  });

  final ItemProfile profile;

  /// Data language tag; picks which voice actor leads.
  final String lang;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final voice =
        profile.voiceActors[_voiceKey(lang)] ??
        profile.voiceActors['en'] ??
        profile.voiceActors.values.firstOrNull;
    final rows = [
      (Icons.cake_outlined, t.info.birthday, profile.birthday),
      (Icons.public, t.info.region, profile.country),
      (Icons.groups_outlined, t.info.affiliation, profile.influence),
      (Icons.mic_none, t.info.voiceActor, voice),
    ].where((r) => r.$3 != null).toList();
    return SettingsGroup(
      children: [
        for (final (i, r) in rows.indexed)
          SettingsItem(
            icon: r.$1,
            title: r.$3!,
            subtitle: r.$2,
            showDivider: i != rows.length - 1,
          ),
      ],
    );
  }

  static String _voiceKey(String lang) => lang.startsWith('zh')
      ? 'zh'
      : lang.startsWith('ja')
      ? 'ja'
      : lang.startsWith('ko')
      ? 'ko'
      : 'en';
}
